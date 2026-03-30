# API Testing: Recipe CRUD + Social Features

---

## 1. Создание рецепта

```bash
TOKEN="eyJhbGciOi..."

curl -X POST http://localhost:3001/api/recipes \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "West Coast IPA",
    "style": "American IPA",
    "og": 1.065, "fg": 1.012,
    "ibu": 65, "abv": 7.0,
    "batch_size": 20, "boil_time": 60,
    "ingredients": [
        {"name": "Pale Malt 2-Row", "amount": 5.5, "unit": "kg"},
        {"name": "Crystal 40L", "amount": 0.3, "unit": "kg"}
    ],
    "mash_steps": [
        {"name": "Protein Rest", "temp": 52, "duration": 15},
        {"name": "Saccharification", "temp": 67, "duration": 60},
        {"name": "Mash Out", "temp": 78, "duration": 10}
    ],
    "hop_additions": [
        {"name": "Centennial", "amount": 25, "time": 60},
        {"name": "Cascade", "amount": 30, "time": 15},
        {"name": "Citra", "amount": 40, "time": 0}
    ]
  }'
```

**Ожидаемый ответ (201):**

```json
{
    "id": 1,
    "name": "West Coast IPA",
    "style": "American IPA",
    "og": 1.065,
    "fg": 1.012,
    "ibu": 65,
    "abv": 7.0,
    "batch_size": 20,
    "boil_time": 60,
    "ingredients": "[{\"name\":\"Pale Malt 2-Row\",...}]",
    "mash_steps": "[{\"name\":\"Protein Rest\",...}]",
    "hop_additions": "[{\"name\":\"Centennial\",...}]",
    "created_at": "2026-03-31T12:00:00.000Z"
}
```

---

## 2. Получение списка и деталей

```bash
# Список всех рецептов пользователя
curl http://localhost:3001/api/recipes \
  -H "Authorization: Bearer $TOKEN"
# -> [{id: 1, name: "West Coast IPA", ...}]

# Детали одного рецепта
curl http://localhost:3001/api/recipes/1 \
  -H "Authorization: Bearer $TOKEN"
# -> {id: 1, name: "West Coast IPA", ingredients: [...], ...}

# Несуществующий рецепт
curl http://localhost:3001/api/recipes/999 \
  -H "Authorization: Bearer $TOKEN"
# -> 404 {"error": "Recipe not found"}
```

---

## 3. Обновление и удаление

```bash
# Обновить рецепт
curl -X PUT http://localhost:3001/api/recipes/1 \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"name": "West Coast IPA v2", "ibu": 70}'
# -> 200

# Удалить рецепт
curl -X DELETE http://localhost:3001/api/recipes/1 \
  -H "Authorization: Bearer $TOKEN"
# -> 200

# Проверка удаления
curl http://localhost:3001/api/recipes/1 \
  -H "Authorization: Bearer $TOKEN"
# -> 404
```

---

## 4. Масштабирование рецепта

```bash
# Предпросмотр масштабирования (20л -> 50л)
curl -X POST http://localhost:3001/api/recipes/1/scale \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"target_batch_size": 50}'
# -> 200 {scaled_recipe с пересчитанными ингредиентами}
# Pale Malt: 5.5 kg -> 13.75 kg (x2.5)
# Centennial: 25g -> 62.5g (x2.5)
```

---

## 5. Экспорт / Импорт

```bash
# Экспорт всех рецептов в JSON
curl http://localhost:3001/api/recipes/export \
  -H "Authorization: Bearer $TOKEN" \
  -o recipes_backup.json
# -> файл с массивом рецептов

# Импорт рецептов из JSON
curl -X POST http://localhost:3001/api/recipes/import \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d @recipes_backup.json
# -> 200 {"imported": 3}

# Экспорт в BeerXML
curl http://localhost:3001/api/beerxml/export/1 \
  -H "Authorization: Bearer $TOKEN" \
  -o recipe.xml
# -> BeerXML файл (стандартный формат для пивоваренного ПО)
```

---

## 6. Социальные функции

```bash
# Публикация рецепта (toggle)
curl -X POST http://localhost:3001/api/recipes/1/publish \
  -H "Authorization: Bearer $TOKEN"
# -> 200 {"is_public": true}

# Публичная библиотека (без авторизации — доступно всем)
curl http://localhost:3001/api/recipes/public
# -> [{id: 1, name: "West Coast IPA", author: "brewer1", likes_count: 0}]

# Лайк (toggle: лайк/анлайк)
curl -X POST http://localhost:3001/api/recipes/1/like \
  -H "Authorization: Bearer $TOKEN"
# -> 200 {"liked": true, "count": 1}

# Повторный вызов — анлайк
curl -X POST http://localhost:3001/api/recipes/1/like \
  -H "Authorization: Bearer $TOKEN"
# -> 200 {"liked": false, "count": 0}

# Комментарий
curl -X POST http://localhost:3001/api/recipes/1/comments \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"text": "Great recipe! Tried it last weekend."}'
# -> 201 {"id": 1, "text": "...", "username": "brewer1", "created_at": "..."}

# Получить комментарии (пагинация)
curl "http://localhost:3001/api/recipes/1/comments?limit=10&offset=0" \
  -H "Authorization: Bearer $TOKEN"
# -> [{"id": 1, "text": "Great recipe!", "username": "brewer1", ...}]

# Поиск рецептов (FTS5)
curl "http://localhost:3001/api/recipes/search?q=IPA" \
  -H "Authorization: Bearer $TOKEN"
# -> публичные рецепты, matching "IPA"

# Трендовые рецепты (score = likes*2 + comments)
curl http://localhost:3001/api/recipes/trending \
  -H "Authorization: Bearer $TOKEN"
# -> [{name: "West Coast IPA", score: 5, ...}]
```

---

## Чеклист

- [x] CREATE: рецепт с полными данными -> 201
- [x] READ: список, детали, несуществующий -> 404
- [x] UPDATE: изменение полей -> 200
- [x] DELETE: удаление + проверка -> 404
- [x] Масштабирование: пропорциональный пересчет
- [x] Экспорт/импорт: JSON + BeerXML
- [x] Публикация: toggle is_public
- [x] Лайки: toggle, корректный счетчик
- [x] Комментарии: создание, пагинация
- [x] Поиск: FTS5 полнотекстовый
- [x] Trending: сортировка по score
