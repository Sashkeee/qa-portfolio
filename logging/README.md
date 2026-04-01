# Логирование и мониторинг

Описание системы логирования OrangeBrew: от записи события на сервере до дашборда в Betterstack.

## Архитектура

```
Node.js (Pino)
    │
    │  JSON-логи в stdout
    ▼
Vector (агент на VPS)
    │
    │  батчевая отправка по HTTP
    ▼
Betterstack Logs (ClickHouse)
    │
    ├── Поиск и фильтрация логов
    └── 8 дашбордов с метриками
```

## Pino — структурированное логирование

Все логи — JSON-объекты. Никаких `console.log("something happened")`.

**Пример лога успешного запроса:**
```json
{
  "level": "info",
  "time": "2025-03-15T14:23:01.123Z",
  "module": "recipes",
  "userId": 42,
  "method": "POST",
  "url": "/api/recipes",
  "statusCode": 201,
  "duration": 12,
  "recipeId": 117,
  "msg": "Recipe created"
}
```

**Пример лога ошибки аутентификации:**
```json
{
  "level": "warn",
  "time": "2025-03-15T14:25:44.891Z",
  "module": "auth",
  "ip": "192.168.1.101",
  "email": "user@example.com",
  "reason": "invalid_password",
  "attemptCount": 3,
  "msg": "Failed login attempt"
}
```

**Пример лога WebSocket-события (ESP32):**
```json
{
  "level": "info",
  "time": "2025-03-15T14:30:00.001Z",
  "module": "websocket",
  "deviceId": 7,
  "userId": 42,
  "sessionId": 88,
  "temperature": 67.4,
  "heaterOn": true,
  "msg": "Temperature reading received"
}
```

### Child loggers

Для каждого модуля создаётся дочерний логгер с полем `module`:

```js
const log = logger.child({ module: 'auth' })
const log = logger.child({ module: 'recipes' })
const log = logger.child({ module: 'websocket' })
const log = logger.child({ module: 'pid' })
```

Это позволяет фильтровать логи по модулю в Betterstack одним кликом.

## Audit Log

Отдельная таблица `audit_log` в SQLite фиксирует все значимые действия пользователей.

**26 типов действий:**

| Категория | Действия |
|-----------|----------|
| Auth | `login`, `logout`, `register`, `password_change` |
| Recipes | `recipe_create`, `recipe_update`, `recipe_delete`, `recipe_publish`, `recipe_like` |
| Sessions | `session_create`, `session_start`, `session_pause`, `session_resume`, `session_stop`, `session_delete` |
| Devices | `device_create`, `device_update`, `device_delete`, `device_pair`, `device_key_regenerate` |
| Admin | `user_ban`, `user_unban`, `admin_login`, `admin_action` |
| Security | `rate_limit_exceeded`, `unauthorized_access_attempt` |

**Пример записи:**
```sql
SELECT * FROM audit_log WHERE user_id = 42 ORDER BY created_at DESC LIMIT 3;
-- action          | entity_type | entity_id | ip_address    | created_at
-- session_start   | session     | 88        | 192.168.1.5   | 2025-03-15 14:30:00
-- recipe_create   | recipe      | 117       | 192.168.1.5   | 2025-03-15 14:23:01
-- login           | user        | 42        | 192.168.1.5   | 2025-03-15 14:22:55
```

SQL-запросы для работы с audit_log — в [sql-queries/monitoring.sql](../sql-queries/monitoring.sql).

## Betterstack — 8 дашбордов

| Дашборд | Что отслеживает |
|---------|----------------|
| **HTTP Overview** | RPS, latency p50/p95/p99, error rate по эндпоинтам |
| **Auth & Security** | Неудачные логины, brute force попытки, заблокированные IP |
| **WebSocket** | Активные соединения, disconnects, частота температурных событий |
| **Brewing Sessions** | Активные варки, температурные отклонения от рецепта |
| **PID Controller** | История изменений heater_on, стабильность регулятора |
| **Errors** | 4xx/5xx по модулям, stack traces исключений |
| **Database** | Длительные запросы (> 100ms), WAL checkpoint события |
| **Audit** | Действия администраторов, подозрительная активность |

## Как логирование помогло найти реальные баги

| Баг | Как обнаружен через логи |
|-----|--------------------------|
| [BUG-001](../bug-reports/BUG-001-shutdown-race-condition.md) — race condition при shutdown | В Betterstack после деплоя появились `SQLITE_MISUSE` ошибки с module=websocket через ~2 секунды после старта shutdown |
| [BUG-002](../bug-reports/BUG-002-polling-not-disabled.md) — двойная нагрузка | Дашборд HTTP Overview показал удвоение RPS на `/api/sessions/:id` при открытом WS-соединении |
| [BUG-006](../bug-reports/BUG-006-ws-connection-drops-via-caddy.md) — обрывы WS | На дашборде WebSocket видны регулярные reconnect-события каждые ~30 секунд с deviceId реального ESP32 |

## Почему это важно для QA

Структурированные логи — это не только debugging. С точки зрения тестирования:

- **Верификация side effects** — можно проверить, что действие пользователя создало запись в audit_log
- **Негативные сценарии** — логи показывают точную причину отказа (reason, statusCode), а не просто "что-то пошло не так"
- **Производительность** — latency метрики помогают выявить деградацию после изменений
- **Безопасность** — brute force, IDOR-попытки, rate limiting фиксируются и алертируются
