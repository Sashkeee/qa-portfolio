# Test Cases

Тест-кейсы из проекта OrangeBrew, сгруппированные по категориям.

## Категории

| Файл | Категория | Кол-во | Описание |
|------|-----------|--------|----------|
| [TC-AUTH](TC-AUTH-authentication.md) | Аутентификация | 5 | JWT, login, register, ban |
| [TC-ISO](TC-ISO-data-isolation.md) | Изоляция данных | 4 | Multi-tenant, IDOR prevention |
| [TC-PROC](TC-PROC-process-state-machine.md) | Конечный автомат | 4 | ProcessManager state transitions |
| [TC-API](TC-API-crud-validation.md) | API валидация | 4 | CRUD, граничные значения, rate limiting |
| [TC-SEC](TC-SEC-security.md) | Безопасность | 3 | SQL injection, XSS, brute force |

## Формат тест-кейсов

Каждый тест-кейс содержит:
- **ID** + **Название**
- **Тип**: Positive / Negative / Security / Boundary
- **Приоритет**: Critical / High / Medium / Low
- **Предусловия**
- **Шаги** с ожидаемыми результатами
- **Автоматизирован**: Да/Нет (ссылка на тест-файл)

## Техники тест-дизайна

| Техника | Где применена |
|---------|--------------|
| Таблица решений (Decision Table) | TC-AUTH: JWT проверка (6 условий -> 6 кейсов) |
| Диаграмма состояний (State Transition) | TC-PROC: конечный автомат варки |
| Классы эквивалентности | TC-API: мощность нагревателя (0-100%) |
| Граничные значения | TC-API: rate limiting (на границе лимита) |
| Матрица доступа | TC-ISO: кто к чему имеет доступ |
| Pairwise | TC-SEC: комбинации невалидных токенов |
