# Swagger / OpenAPI Documentation

Интерактивная документация REST API OrangeBrew, сгенерированная через swagger-jsdoc и доступная через Swagger UI.

## Доступ

```
GET /api-docs
```

Swagger UI доступен в браузере и позволяет выполнять запросы напрямую из документации — без Postman или curl.

## Аутентификация в Swagger UI

1. Выполнить `POST /api/auth/login` — получить JWT-токен
2. Нажать кнопку **Authorize** (замок в правом верхнем углу)
3. Ввести `Bearer <токен>`
4. Все последующие запросы отправляются с заголовком `Authorization`

## Покрытие API

50+ эндпоинтов, сгруппированных по разделам:

| Группа | Эндпоинты | Описание |
|--------|-----------|----------|
| **auth** | `POST /register`, `POST /login`, `POST /logout`, `GET /me` | Регистрация, аутентификация, текущий пользователь |
| **recipes** | `GET/POST /recipes`, `GET/PUT/DELETE /recipes/:id` | CRUD рецептов |
| **recipes (social)** | `POST /recipes/:id/like`, `POST /recipes/:id/comments` | Лайки, комментарии |
| **recipes (tools)** | `POST /recipes/:id/scale`, `GET/POST /recipes/import` | Масштабирование, BeerXML импорт/экспорт |
| **recipes (search)** | `GET /recipes/search` | Полнотекстовый поиск (FTS5) |
| **sessions** | `GET/POST /sessions`, `GET/PATCH/DELETE /sessions/:id` | Управление сессиями варки |
| **sessions (control)** | `POST /sessions/:id/start`, `/pause`, `/resume`, `/stop` | Управление процессом |
| **devices** | `GET/POST /devices`, `PUT/DELETE /devices/:id` | CRUD устройств ESP32 |
| **devices (pairing)** | `POST /devices/pair`, `POST /devices/:id/regenerate-key` | Привязка, ротация API-ключей |
| **users** | `GET /users/profile`, `PUT /users/profile` | Профиль пользователя |
| **admin** | `GET /admin/users`, `POST /admin/users/:id/ban` | Управление пользователями |
| **sql-trainer** | `GET /trainer/tasks`, `POST /trainer/execute` | SQL-тренажёр |

## Что описано для каждого эндпоинта

- HTTP-метод и путь
- Краткое описание и тег группы
- Параметры пути и query-параметры (с типами)
- Схема тела запроса (JSON Schema) — обязательные поля, типы, диапазоны
- Схемы ответов для всех статус-кодов: `200`, `201`, `400`, `401`, `403`, `404`, `429`, `500`
- Пример запроса и ответа

## Пример описания эндпоинта

```yaml
POST /api/recipes:
  summary: Создать рецепт
  security:
    - bearerAuth: []
  requestBody:
    required: true
    content:
      application/json:
        schema:
          type: object
          required: [name, style]
          properties:
            name:
              type: string
              minLength: 1
              maxLength: 100
            style:
              type: string
            target_abv:
              type: number
              minimum: 0
              maximum: 20
  responses:
    201:
      description: Рецепт создан
    400:
      description: Ошибка валидации
    401:
      description: Не аутентифицирован
```

## Зачем Swagger в проекте

- **Живая документация** — всегда актуальна, генерируется из JSDoc-аннотаций в коде
- **Ручное тестирование** — быстрая проверка эндпоинтов без внешних инструментов
- **Onboarding** — новый разработчик сразу видит весь API с примерами
- **Контракт** — схемы запросов/ответов служат основой для написания тест-кейсов
