# Unit & Integration Tests (Vitest)

Автоматические тесты OrangeBrew на базе Vitest. Запускаются в CI при каждом push.

## Статистика

| Метрика | Значение |
|---------|----------|
| Тестовых файлов | 24 |
| CI запуск | GitHub Actions, каждый push в `main` |
| Тест-фреймворк | Vitest |
| БД в тестах | In-memory SQLite (`:memory:`) |

## Что покрыто

### Unit-тесты — изолированная логика

**PID-регулятор** (`pid.test.js`)
- Корректный расчёт управляющего сигнала при отклонении от целевой температуры
- Ограничение выхода: мощность нагревателя не выходит за [0, 100]%
- Сброс интегральной составляющей при смене режима
- Поведение при нулевом коэффициенте

**ProcessManager — конечный автомат** (`process-manager.test.js`)
- Все валидные переходы: `IDLE → HEATING → HOLDING → COMPLETED`
- Пауза и возобновление из любого активного состояния
- Игнорирование невалидных переходов (не бросает исключение — просто no-op)
- `EMERGENCY_STOP` переводит в `IDLE` из любого состояния

**Валидация рецептов** (`recipe-validator.test.js`)
- Обязательные поля: `name`, `style`
- Диапазоны: `target_abv` [0, 20], мощность нагревателя [0, 100]%
- Корректная структура шагов (mash steps: температура + время)
- Граничные значения: мощность 0%, 100%, -1%, 101%

**Утилиты работы с датами** (`time-utils.test.js`)
- Форматирование длительности варки
- Расчёт оставшегося времени шага
- Обработка `null` / `undefined` дат

### Integration-тесты — API + БД

Каждый integration-тест поднимает чистую in-memory SQLite с примёнёнными миграциями, выполняет HTTP-запросы и проверяет ответ + состояние БД.

**Аутентификация** (`auth.integration.test.js`)
- Успешная регистрация → запись в `users` + `audit_log`
- Логин возвращает валидный JWT с корректным `userId` в payload
- Заблокированный пользователь получает `403` даже с корректным паролем
- Истёкший токен: `401 Token expired`
- Чужой токен (подпись другого секрета): `401 Invalid token`

**Рецепты** (`recipes.integration.test.js`)
- CRUD: создание, чтение, обновление, удаление — коды ответов + данные в БД
- Multi-tenant: пользователь видит только свои рецепты (фильтрация по `user_id`)
- Публичные рецепты доступны всем аутентифицированным пользователям
- `DELETE /recipes/:id` чужого рецепта → `404` (не `403`, не раскрывает существование)
- Полнотекстовый поиск возвращает результаты по `name` и `style`

**Изоляция данных** (`isolation.integration.test.js`)
- Alice не получает сессии Bob при `GET /sessions`
- Emergency stop одного пользователя не затрагивает активные сессии другого
- Импортированный рецепт виден только импортировавшему пользователю

**Rate limiting** (`rate-limit.integration.test.js`)
- 20 запросов к `/api/auth/login` проходят успешно
- 21-й запрос → `429 Too Many Requests` с заголовком `Retry-After`
- После истечения окна (15 мин) лимит сбрасывается

**Devices & WebSocket handshake** (`devices.integration.test.js`)
- Устройство с корректным API-ключом успешно аутентифицируется через WS
- Неверный API-ключ → соединение закрывается с кодом `4401`
- После `regenerate-key` старый ключ более не принимается

### Пример теста

```js
// isolation.integration.test.js
describe('Multi-tenant data isolation', () => {
  it('user cannot access another user sessions', async () => {
    const { token: aliceToken } = await loginAs('alice@test.com')
    const { sessionId } = await createSession(bobToken)

    const res = await request(app)
      .get(`/api/sessions/${sessionId}`)
      .set('Authorization', `Bearer ${aliceToken}`)

    expect(res.status).toBe(404)  // не 403 — не раскрываем существование
  })
})
```

## CI — GitHub Actions

```yaml
# .github/workflows/test.yml
- name: Run tests
  run: npx vitest run --reporter=verbose

- name: Upload coverage
  uses: actions/upload-artifact@v4
  with:
    name: coverage
    path: coverage/
```

Тесты запускаются параллельно в 4 воркера. Среднее время прогона — ~25 секунд.

## Связь с тест-кейсами

Автотесты покрывают те же сценарии, что описаны в [test-cases/](../test-cases/):

| Тест-кейс | Автотест |
|-----------|----------|
| [TC-AUTH](../test-cases/TC-AUTH-authentication.md) — Decision Table | `auth.integration.test.js` |
| [TC-ISO](../test-cases/TC-ISO-data-isolation.md) — Access Matrix | `isolation.integration.test.js` |
| [TC-PROC](../test-cases/TC-PROC-process-state-machine.md) — State Transition | `process-manager.test.js` |
| [TC-API](../test-cases/TC-API-crud-validation.md) — Boundary Values | `recipes.integration.test.js`, `rate-limit.integration.test.js` |
| [TC-SEC](../test-cases/TC-SEC-security.md) — OWASP | `isolation.integration.test.js`, `auth.integration.test.js` |
