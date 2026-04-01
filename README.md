# QA Portfolio

QA-артефакты из реального IoT-проекта **OrangeBrew** — системы автоматизации пивоварения и дистилляции.

Все примеры основаны на реальных багах, тестах и запросах из production-проекта.

---

## О проекте

**OrangeBrew** — multi-tenant SaaS-платформа для управления пивоварением.

Микроконтроллер ESP32 с датчиком температуры DS18B20 подключается к серверу по WiFi через WebSocket. Сервер запускает PID-регулятор, который автоматически управляет нагревателем по рецепту. React-фронтенд отображает процесс варки в реальном времени. Telegram-бот уведомляет о ключевых событиях.

Система трансформирована в multi-tenant: данные изолированы по пользователям, каждое ESP32-устройство аутентифицируется по уникальному API-ключу через WebSocket handshake.

### Стек

| Слой | Технологии |
|------|-----------|
| **Backend** | Node.js, Express, SQLite (better-sqlite3), WebSocket (ws), JWT |
| **Frontend** | React 19, Vite, Recharts, Framer Motion, CodeMirror |
| **Hardware** | ESP32 / ESP8266 (Arduino/C++), датчики DS18B20 |
| **Тестирование** | Vitest (unit + integration), Playwright (e2e) |
| **CI/CD** | GitHub Actions, Docker, Docker Compose |
| **Инфраструктура** | VPS, Caddy (reverse proxy), structured logging |
| **Мониторинг** | Pino (JSON) -> Vector -> Betterstack (ClickHouse) |

### Архитектура

```
┌─────────────┐    WiFi/WebSocket     ┌──────────────────┐    HTTP/WS     ┌──────────────┐
│   ESP32 +   │ ──────────────────>   │   Node.js        │  <──────────>  │  React SPA   │
│   DS18B20   │   температура 1.5с    │   Backend        │    REST API    │  Frontend    │
│   датчик    │ <──────────────────   │                  │    WebSocket   │              │
└─────────────┘   команды (вкл/выкл)  │  ┌────────────┐  │                └──────────────┘
                                      │  │ PID-       │  │
                                      │  │ регулятор  │  │
                                      │  └────────────┘  │
                                      │  ┌────────────┐  │
                                      │  │ Process    │  │
                                      │  │ Manager    │  │    ┌──────────┐
                                      │  │ (автомат)  │  │──> │ Telegram │
                                      │  └────────────┘  │    │ бот      │
                                      │  ┌────────────┐  │    └──────────┘
                                      │  │ SQLite     │  │
                                      │  │ (17 табл.) │  │
                                      │  └────────────┘  │
                                      └──────────────────┘
```

### Метрики проекта

| Метрика | Значение |
|---------|----------|
| Таблицы в БД | 17 (SQLite, WAL mode) |
| SQL-миграции | 5 |
| Тестовые файлы | 24 (Vitest), запуск в CI при каждом push |
| Точки аудита | 26 действий в audit_log |
| Дашборды мониторинга | 8 (Betterstack) |
| REST API endpoints | 50+ (документировано в Swagger UI) |
| SQL-задачи в тренажёре | 43 (SELECT, JOIN, DML, Window) |

---

## Содержание портфолио

### 1. [Bug Reports](bug-reports/) — 7 баг-репортов

Баги разной severity, обнаруженные при ручном тестировании, code review и мониторинге production.

| ID | Баг | Severity | Как обнаружен |
|----|-----|----------|--------------|
| [BUG-001](bug-reports/BUG-001-shutdown-race-condition.md) | Race condition при graceful shutdown — ESP32 пишет в закрытую БД | Critical | Логи Betterstack после деплоя |
| [BUG-002](bug-reports/BUG-002-polling-not-disabled.md) | HTTP polling не выключается при активном WebSocket — нагрузка x2 | Medium | Дашборд HTTP requests |
| [BUG-003](bug-reports/BUG-003-dropdown-closes-on-ws-update.md) | React dropdown закрывается каждые 1.5 сек из-за WS-обновлений | Low | Ручное тестирование UI |
| [BUG-004](bug-reports/BUG-004-caddyfile-route-order.md) | Caddy catch-all перехватывает /auth/* — логин невозможен | Critical | Smoke-тест после деплоя |
| [BUG-005](bug-reports/BUG-005-docker-volume-overwrites-data.md) | Docker volume затирает seed-файлы тренажера | Major | Smoke-тест в Docker |
| [BUG-006](bug-reports/BUG-006-ws-connection-drops-via-caddy.md) | WS ESP32 обрывается через Caddy каждые 30 сек (нет keepalive) | Major | Тест на реальном ESP32 |
| [BUG-007](bug-reports/BUG-007-dead-tailwind-configs-block-build.md) | Мертвые конфиги Tailwind ломают Docker build | Medium | Первый Docker build |

**Формат каждого репорта:** описание, шаги воспроизведения, ожидаемый/фактический результат, root cause analysis, решение, как обнаружен, урок.

---

### 2. [Test Cases](test-cases/) — 20 тест-кейсов

Тест-кейсы по 5 категориям с применением техник тест-дизайна.

| Файл | Категория | Кейсов | Техника тест-дизайна |
|------|-----------|--------|---------------------|
| [TC-AUTH](test-cases/TC-AUTH-authentication.md) | Аутентификация | 5 | Таблица решений (Decision Table) |
| [TC-ISO](test-cases/TC-ISO-data-isolation.md) | Изоляция данных | 4 | Матрица доступа (Access Matrix) |
| [TC-PROC](test-cases/TC-PROC-process-state-machine.md) | Конечный автомат | 4 | Диаграмма состояний (State Transition) |
| [TC-API](test-cases/TC-API-crud-validation.md) | API валидация | 4 | Классы эквивалентности + граничные значения |
| [TC-SEC](test-cases/TC-SEC-security.md) | Безопасность | 3 | OWASP-based |

**Примеры покрытых сценариев:**
- JWT-аутентификация: 6 условий проверки токена (таблица решений -> 6 кейсов)
- Multi-tenant изоляция: Alice не может видеть/менять/удалять данные Bob (матрица из 10 проверок)
- Конечный автомат варки: IDLE -> HEATING -> HOLDING -> COMPLETED + паузы + негативные переходы
- Граничные значения: мощность нагревателя 0-100%, rate limiting на границе лимита
- IDOR: 404 вместо 403 (не раскрывает существование чужих ресурсов)

---

### 3. [API Testing](api-testing/) — примеры curl-запросов

Воспроизводимые примеры тестирования REST API с curl.

| Файл | Что покрыто |
|------|------------|
| [auth-flow.md](api-testing/auth-flow.md) | Регистрация, логин, проверка JWT, бан, невалидные токены |
| [recipe-crud.md](api-testing/recipe-crud.md) | CRUD рецептов, масштабирование, BeerXML, лайки, комментарии, FTS5 поиск |
| [security-checks.md](api-testing/security-checks.md) | Без токена, IDOR, SQL injection, rate limiting, emergency stop isolation |

Каждый файл содержит:
- curl-команды, готовые к выполнению
- Ожидаемые ответы (status code + JSON body)
- Позитивные и негативные сценарии
- Чеклист проверок

---

### 4. [SQL Queries](sql-queries/) — 28 запросов

SQL-запросы для аналитики, валидации данных и мониторинга безопасности.

| Файл | Запросов | Описание |
|------|----------|----------|
| [analytics.sql](sql-queries/analytics.sql) | 7 | Trending рецепты, статистика варок, ABV гистограмма, window functions |
| [data-validation.sql](sql-queries/data-validation.sql) | 11 | Битые FK, дубликаты, невалидный JSON, зависшие сессии |
| [monitoring.sql](sql-queries/monitoring.sql) | 10 | Аудит, brute force detection, admin actions, retention |

**Используемые возможности SQL:**
- JOIN / LEFT JOIN — связывание таблиц (users + recipes + sessions)
- GROUP BY + HAVING — агрегация с фильтрацией
- CASE WHEN — условная логика (гистограмма ABV, классификация)
- Window functions — RANK(), SUM() OVER()
- json_valid(), json_extract(), json_array_length() — работа с JSON-полями в SQLite
- strftime() — работа с датами
- Subqueries — вложенные запросы

---

### 5. [Swagger / OpenAPI](swagger/) — документация API

Интерактивная документация 50+ эндпоинтов через Swagger UI (`/api-docs`).

- Группировка по разделам: auth, recipes, sessions, devices, admin, sql-trainer
- Схемы запросов/ответов для всех статус-кодов (200, 201, 400, 401, 403, 404, 429)
- Выполнение запросов прямо из браузера после авторизации Bearer-токеном
- Генерация из JSDoc-аннотаций — документация всегда актуальна

---

### 6. [Логирование и мониторинг](logging/) — Pino + Betterstack

Система структурированного логирования и наблюдаемости production-окружения.

- **Pino** — JSON-логи с child loggers по модулям (`auth`, `recipes`, `websocket`, `pid`)
- **Vector** — агент на VPS, батчевая отправка в Betterstack
- **Betterstack (ClickHouse)** — 8 дашбордов: HTTP overview, Auth/Security, WebSocket, PID, Errors, DB, Audit
- **Audit log** — 26 типов действий пользователей в отдельной таблице SQLite
- Логи помогли обнаружить BUG-001 (race condition), BUG-002 (двойная нагрузка), BUG-006 (обрывы WS)

---

### 7. [SQL Trainer](sql-trainer/) — тренажёр SQL-запросов

Встроенная интерактивная среда для практики SQL.

- 43 задачи: SELECT, JOIN, агрегация, DML, Window Functions
- Каждое выполнение — изолированный **in-memory SQLite** (`:memory:`), production-данные недоступны
- Редактор **CodeMirror** с подсветкой синтаксиса и автодополнением
- Блокировка опасных DML для read-only задач
- Связанный баг: [BUG-005](bug-reports/BUG-005-docker-volume-overwrites-data.md) — Docker volume затирал seed-файлы

---

### 8. [Unit & Integration Tests](unit-tests/) — Vitest

Автоматические тесты, запускаемые в CI при каждом push.

| Модуль | Тип | Что проверяется |
|--------|-----|----------------|
| PID-регулятор | Unit | Расчёт управляющего сигнала, ограничения [0, 100]% |
| ProcessManager | Unit | Все переходы конечного автомата, невалидные переходы |
| Валидация рецептов | Unit | Обязательные поля, граничные значения |
| Аутентификация | Integration | JWT, бан, истёкший токен, неверная подпись |
| Изоляция данных | Integration | Multi-tenant: Alice не видит данные Bob |
| Rate limiting | Integration | 20 req → OK, 21-й → 429 с `Retry-After` |
| Devices / WS | Integration | Handshake с API-ключом, отзыв ключа |

24 тестовых файла. Среднее время прогона — ~25 секунд.

---

## Инструменты

| Инструмент | Применение |
|------------|-----------|
| **Vitest** | Unit + integration тесты (24 файла) |
| **Playwright** | E2E тесты (браузерные сценарии) |
| **curl** | Ручное тестирование API |
| **Swagger UI** | Интерактивная документация API (`/api-docs`) |
| **Betterstack** | Мониторинг + визуализация логов (ClickHouse) |
| **Pino** | Structured logging (JSON, child loggers per module) |
| **Docker** | Контейнеризация + воспроизводимый build |
| **GitHub Actions** | CI/CD — тесты при каждом push |
| **SQLite** | Основная БД + in-memory sandbox для SQL Trainer |

---

## Техники тест-дизайна

| Техника | Описание | Где применена |
|---------|----------|--------------|
| **Таблица решений** | Все комбинации условий -> ожидаемые результаты | JWT аутентификация (6 условий) |
| **Диаграмма состояний** | Переходы конечного автомата + негативные | ProcessManager (5 состояний, 10 переходов) |
| **Классы эквивалентности** | Группировка входных данных по поведению | Мощность нагревателя (6 классов) |
| **Граничные значения** | Проверка на границах диапазонов | Rate limiting (20/21 req), power (0/100) |
| **Матрица доступа** | Кто к чему имеет доступ | Multi-tenant изоляция (10 проверок) |
| **Pairwise** | Комбинации параметров | Невалидные JWT-токены |

---

## Контакты

- GitHub: [@Sashkeee](https://github.com/Sashkeee)
