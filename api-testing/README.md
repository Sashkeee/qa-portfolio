# API Testing

Примеры тестирования REST API проекта OrangeBrew.

## Содержание

| Файл | Описание |
|------|----------|
| [auth-flow.md](auth-flow.md) | Полный flow аутентификации: регистрация, логин, проверка токена, бан |
| [recipe-crud.md](recipe-crud.md) | CRUD рецептов + социальные функции (лайки, комментарии, публикация) |
| [security-checks.md](security-checks.md) | Проверки безопасности: без токена, чужие данные, rate limiting |

## Инструменты

- **curl** — примеры в формате curl для воспроизводимости
- **Vitest** — автоматизированные тесты (`backend/tests/api.test.js`)
- **Swagger UI** — интерактивная документация на `/api-docs` (dev mode)

## Базовые URL

| Окружение | URL |
|-----------|-----|
| Development | `http://localhost:3001` |
| Test (Docker) | `http://localhost:3001` (порт 3001) |
| Production | `https://your-domain.com` |
