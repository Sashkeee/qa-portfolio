# BUG-004: Caddyfile route order — /auth/* перехватывается frontend catch-all

| Поле | Значение |
|------|----------|
| **Severity** | Critical |
| **Priority** | Critical |
| **Компонент** | Infrastructure / Caddy reverse proxy |
| **Статус** | Fixed |

## Описание

После деплоя на VPS пользователи не могут войти в систему. Запросы `POST /auth/login` возвращают HTML-страницу React вместо JSON-ответа от backend.

## Шаги воспроизведения

1. Открыть production URL
2. Ввести логин/пароль на странице входа
3. Нажать "Войти"

## Ожидаемый результат

```
POST /auth/login -> backend:3000 -> {"token": "...", "user": {...}}
```

## Фактический результат

```
POST /auth/login -> frontend:8080 -> index.html (React SPA)
```

Браузер получает HTML вместо JSON. Парсинг JSON падает, пользователь видит ошибку.

## Анализ причины

Caddy использует **first-match** логику для `handle` блоков. Конфигурация:

```
# БЫЛО (неправильно):
handle /api/* {
    reverse_proxy backend:3000
}
handle {
    reverse_proxy frontend:8080   # catch-all — перехватывает ВСЁ, включая /auth/*
}
```

Маршрут `/auth/login` **не** начинается с `/api/`, поэтому пропускает первый `handle` и попадает в catch-all, который проксирует на frontend.

## Решение

Добавить отдельный `handle` для `/auth/*` **перед** catch-all:

```
# СТАЛО (правильно):
handle /auth/* {               # <-- ПЕРВЫМ! Иначе перехватит catch-all
    reverse_proxy backend:3000
}
handle /api/* {
    reverse_proxy backend:3000
}
handle /ws {
    reverse_proxy backend:3000
}
handle {                        # catch-all ПОСЛЕДНИМ
    reverse_proxy frontend:8080
}
```

## Как обнаружен

Сразу после деплоя: 100% пользователей не могут войти. В логах backend полное отсутствие запросов к `/auth/*` — они просто не доходили.

## Урок

Порядок маршрутов в reverse proxy критичен. Catch-all правила должны всегда стоять последними. При добавлении новых route-префиксов (как `/auth`) нужно проверять, что они не перехватываются более общими правилами.
