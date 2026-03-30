# API Testing: Authentication Flow

Полный цикл аутентификации с примерами curl-запросов.

---

## 1. Регистрация нового пользователя

```bash
curl -X POST http://localhost:3001/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "username": "brewer1",
    "email": "brewer1@example.com",
    "password": "SecurePass123",
    "consent": true
  }'
```

**Ожидаемый ответ (200):**

```json
{
    "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "user": {
        "id": 2,
        "username": "brewer1",
        "email": "brewer1@example.com",
        "role": "user",
        "subscription_tier": "trial"
    },
    "message": "Registration successful. Trial period: 14 days."
}
```

**Негативные сценарии:**

```bash
# Дубликат username
curl -X POST http://localhost:3001/auth/register \
  -H "Content-Type: application/json" \
  -d '{"username": "brewer1", "email": "other@test.com", "password": "Pass123", "consent": true}'
# -> 400/409 "Username already exists"

# Без согласия на обработку данных
curl -X POST http://localhost:3001/auth/register \
  -H "Content-Type: application/json" \
  -d '{"username": "new", "email": "new@test.com", "password": "Pass123", "consent": false}'
# -> 400 "Consent required"
```

---

## 2. Вход (Login)

```bash
curl -X POST http://localhost:3001/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username": "brewer1", "password": "SecurePass123"}'
```

**Ожидаемый ответ (200):**

```json
{
    "token": "eyJhbGciOi...",
    "user": {
        "id": 2,
        "username": "brewer1",
        "role": "user"
    }
}
```

**Негативные сценарии:**

```bash
# Неверный пароль
curl -X POST http://localhost:3001/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username": "brewer1", "password": "wrong"}'
# -> 401 {"error": "Invalid credentials"}
# Лог: warn "Failed login attempt" {username, ip}

# Несуществующий пользователь
curl -X POST http://localhost:3001/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username": "nobody", "password": "test"}'
# -> 401 {"error": "Invalid credentials"}
# Та же ошибка — не раскрываем, есть ли такой username
```

---

## 3. Проверка токена (GET /auth/me)

```bash
# Сохраняем токен из ответа login
TOKEN="eyJhbGciOi..."

# Проверяем токен
curl http://localhost:3001/auth/me \
  -H "Authorization: Bearer $TOKEN"
```

**Ожидаемый ответ (200):**

```json
{
    "id": 2,
    "username": "brewer1",
    "email": "brewer1@example.com",
    "role": "user",
    "subscription_tier": "trial"
}
```

**Невалидные токены:**

```bash
# Без токена
curl http://localhost:3001/auth/me
# -> 401 {"error": "No token provided"}

# Невалидный формат
curl http://localhost:3001/auth/me \
  -H "Authorization: InvalidFormat"
# -> 401 {"error": "Invalid token"}

# Поддельный токен
curl http://localhost:3001/auth/me \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.eyJpZCI6MX0.fake"
# -> 401 {"error": "Invalid token"}
```

---

## 4. Забаненный пользователь

```bash
# Админ банит пользователя
curl -X POST http://localhost:3001/api/admin/users/2/ban \
  -H "Authorization: Bearer $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"reason": "Spam comments"}'
# -> 200

# Забаненный пытается использовать свой (валидный!) токен
curl http://localhost:3001/api/recipes \
  -H "Authorization: Bearer $BANNED_USER_TOKEN"
# -> 403 {"banned": true, "reason": "Spam comments"}

# Забаненный пытается войти заново
curl -X POST http://localhost:3001/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username": "brewer1", "password": "SecurePass123"}'
# -> 403 {"banned": true, "reason": "Spam comments"}
```

---

## 5. Выход (Logout)

```bash
curl -X POST http://localhost:3001/auth/logout \
  -H "Authorization: Bearer $TOKEN"
# -> 200
```

---

## Чеклист проверок аутентификации

- [x] Успешная регистрация с валидными данными
- [x] Регистрация с дубликатом username/email -> ошибка
- [x] Регистрация без consent -> ошибка
- [x] Вход с верными credentials -> JWT
- [x] Вход с неверным паролем -> 401 (generic message)
- [x] Вход с несуществующим username -> 401 (та же ошибка)
- [x] Запрос без токена -> 401
- [x] Запрос с невалидным токеном -> 401
- [x] Запрос с истекшим токеном -> 401
- [x] Запрос от забаненного пользователя -> 403
- [x] Забаненный не может войти -> 403
- [x] Rate limiting: 21-й запрос за 15 мин -> 429
