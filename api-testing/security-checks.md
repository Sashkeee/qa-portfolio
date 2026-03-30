# API Testing: Security Checks

Проверки безопасности REST API.

---

## 1. Запросы без авторизации

Все `/api/*` эндпоинты требуют JWT-токен. Проверяем, что без токена — 401.

```bash
# Без заголовка Authorization
curl http://localhost:3001/api/recipes
# -> 401 {"error": "No token provided"}

curl http://localhost:3001/api/sessions
# -> 401 {"error": "No token provided"}

curl -X POST http://localhost:3001/api/process/start \
  -H "Content-Type: application/json" \
  -d '{"recipeId": 1}'
# -> 401 {"error": "No token provided"}

# Admin endpoint без токена
curl http://localhost:3001/api/admin/users
# -> 401 {"error": "No token provided"}

# Admin endpoint с токеном обычного пользователя
curl http://localhost:3001/api/admin/users \
  -H "Authorization: Bearer $USER_TOKEN"
# -> 403 {"error": "Admin access required"}
```

---

## 2. IDOR — доступ к чужим ресурсам

```bash
# Alice (id=1) создала рецепт id=1
# Bob (id=2) пытается получить/изменить/удалить

# Чтение чужого рецепта
curl http://localhost:3001/api/recipes/1 \
  -H "Authorization: Bearer $BOB_TOKEN"
# -> 404 (не 403 — не раскрываем существование)

# Изменение чужого рецепта
curl -X PUT http://localhost:3001/api/recipes/1 \
  -H "Authorization: Bearer $BOB_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"name": "Hacked by Bob"}'
# -> 404

# Удаление чужого рецепта
curl -X DELETE http://localhost:3001/api/recipes/1 \
  -H "Authorization: Bearer $BOB_TOKEN"
# -> 404

# Верификация: данные Alice не изменились
curl http://localhost:3001/api/recipes/1 \
  -H "Authorization: Bearer $ALICE_TOKEN"
# -> 200 {"name": "Original Name"} — всё на месте
```

---

## 3. SQL Injection

```bash
# Попытка инъекции через login
curl -X POST http://localhost:3001/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username": "'\'' OR 1=1 --", "password": "x"}'
# -> 401 (prepared statements защищают)

# Попытка инъекции через имя рецепта
curl -X POST http://localhost:3001/api/recipes \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"name": "Test'\''; DROP TABLE recipes; --", "style": "IPA",
       "mash_steps": [], "ingredients": [], "hop_additions": []}'
# -> 201 (строка сохранена как есть, SQL не выполнен)

# Проверка: таблица recipes существует
curl http://localhost:3001/api/recipes \
  -H "Authorization: Bearer $TOKEN"
# -> 200 [рецепты на месте]

# Инъекция через паринг-код
# (ESP32 отправляет: {"type": "pair", "pairing_code": "' OR 1=1 --"})
# -> Код не найден (prepared statement)
```

---

## 4. Rate Limiting

```bash
# Проверка rate limit на /auth/login (лимит: 20 req / 15 min)
for i in $(seq 1 21); do
    STATUS=$(curl -s -o /dev/null -w "%{http_code}" \
      -X POST http://localhost:3001/auth/login \
      -H "Content-Type: application/json" \
      -d '{"username": "test", "password": "wrong"}')
    echo "Request $i: $STATUS"
done

# Ожидаемый результат:
# Request 1:  401
# Request 2:  401
# ...
# Request 20: 401  (на границе лимита)
# Request 21: 429  (заблокирован!)

# Проверка заголовков rate limit
curl -v -X POST http://localhost:3001/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username": "test", "password": "wrong"}' 2>&1 | grep -i "x-ratelimit"
# X-RateLimit-Limit: 20
# X-RateLimit-Remaining: 19
# X-RateLimit-Reset: 1711882800
```

---

## 5. Emergency Stop — изоляция между пользователями

```bash
# Bob включает нагреватель на 60%
curl -X POST http://localhost:3001/api/control/heater \
  -H "Authorization: Bearer $BOB_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"value": 60}'
# -> 200

# Alice делает emergency stop
curl -X POST http://localhost:3001/api/control/emergency-stop \
  -H "Authorization: Bearer $ALICE_TOKEN"
# -> 200 (Alice heater = 0)

# Проверяем: Bob НЕ затронут
curl http://localhost:3001/api/control \
  -H "Authorization: Bearer $BOB_TOKEN"
# -> {"heater": 60, "pump": false, ...}
# Bob's heater по-прежнему 60% — emergency stop Alice не влияет на Bob
```

---

## 6. Удаление комментария — только автор

```bash
# Alice пишет комментарий
curl -X POST http://localhost:3001/api/recipes/1/comments \
  -H "Authorization: Bearer $ALICE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"text": "My comment"}'
# -> 201 {"id": 1, ...}

# Bob пытается удалить комментарий Alice
curl -X DELETE http://localhost:3001/api/recipes/1/comments/1 \
  -H "Authorization: Bearer $BOB_TOKEN"
# -> 403/404 (только автор может удалить)

# Alice удаляет свой комментарий (soft delete)
curl -X DELETE http://localhost:3001/api/recipes/1/comments/1 \
  -H "Authorization: Bearer $ALICE_TOKEN"
# -> 200
```

---

## Сводка проверок безопасности

| Категория | Проверка | Результат |
|-----------|----------|-----------|
| AuthN | Запрос без токена | 401 |
| AuthN | Невалидный токен | 401 |
| AuthN | Истекший токен | 401 |
| AuthN | Забаненный пользователь | 403 |
| AuthZ | Обычный user -> admin endpoint | 403 |
| AuthZ | Чужой ресурс (IDOR) | 404 |
| AuthZ | Emergency stop isolation | Только свой пользователь |
| Injection | SQL injection в login | Blocked (prepared statements) |
| Injection | SQL injection в данных | Сохранено как строка |
| DoS | Rate limiting /auth | 429 после 20 req/15min |
| DoS | Rate limiting /api | 429 после 200 req/min |
| Data | Изоляция рецептов | Фильтр по user_id |
| Data | Изоляция сессий | Фильтр по user_id |
| Data | Изоляция устройств | Фильтр по user_id |
