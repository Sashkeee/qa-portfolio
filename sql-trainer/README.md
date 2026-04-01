# SQL Trainer — тренажёр SQL-запросов

Встроенная в OrangeBrew интерактивная среда для практики SQL прямо в браузере.

## Что это

SQL Trainer — это фича платформы, которая позволяет пользователям решать SQL-задачи в браузере. Каждое выполнение происходит в изолированном **in-memory SQLite** — пользователь не может ни случайно, ни намеренно затронуть production-данные.

## Как устроено технически

```
Браузер (React + CodeMirror)
    │
    │  POST /api/trainer/execute  { task_id, query }
    ▼
Node.js Backend
    │
    ├── Валидация: только SELECT (DML заблокирован для read-only задач)
    ├── Создаёт новый in-memory SQLite: new Database(':memory:')
    ├── Применяет seed-схему и тестовые данные для задачи
    └── Выполняет запрос пользователя
    │
    ▼
Ответ: { columns, rows, executionTime, isCorrect, hint? }
```

**CodeMirror** — редактор с подсветкой синтаксиса SQL, автодополнением и историей запросов.

## 43 задачи — категории

| Категория | Задач | SQL-возможности |
|-----------|-------|----------------|
| **SELECT + WHERE** | 8 | Фильтрация, сортировка, LIKE, NULL |
| **JOIN** | 10 | INNER JOIN, LEFT JOIN, многотабличные запросы |
| **Агрегация** | 8 | COUNT, SUM, AVG, GROUP BY, HAVING |
| **DML** | 7 | INSERT, UPDATE, DELETE с условиями |
| **Window Functions** | 10 | RANK(), ROW_NUMBER(), SUM() OVER(), LAG() |

## Примеры задач

**Задача: найти топ-5 рецептов по количеству лайков**
```sql
-- Ожидаемый ответ
SELECT r.name, COUNT(l.id) AS likes_count
FROM recipes r
LEFT JOIN recipe_likes l ON r.id = l.recipe_id
GROUP BY r.id
ORDER BY likes_count DESC
LIMIT 5;
```

**Задача: найти пользователей без ни одной сессии варки**
```sql
-- Ожидаемый ответ
SELECT u.email, u.created_at
FROM users u
LEFT JOIN brewing_sessions s ON u.id = s.user_id
WHERE s.id IS NULL;
```

**Задача: RANK() — рейтинг пользователей по количеству рецептов**
```sql
-- Ожидаемый ответ
SELECT
    u.email,
    COUNT(r.id) AS recipe_count,
    RANK() OVER (ORDER BY COUNT(r.id) DESC) AS rank
FROM users u
LEFT JOIN recipes r ON u.id = r.user_id
GROUP BY u.id;
```

## Схема тестовых данных

Каждая задача получает seed-набор данных, специфичный для неё. Основные таблицы:

```sql
users (id, email, created_at, is_banned)
recipes (id, user_id, name, style, target_abv, is_public, created_at)
recipe_likes (id, recipe_id, user_id, created_at)
recipe_comments (id, recipe_id, user_id, content, created_at)
brewing_sessions (id, user_id, recipe_id, status, started_at, completed_at)
devices (id, user_id, name, last_seen_at)
```

## Связанный баг

[BUG-005](../bug-reports/BUG-005-docker-volume-overwrites-data.md) — при первом Docker-запуске volume монтировался поверх директории с seed-файлами тренажёра, затирая их. Задачи загружались без тестовых данных, и любой запрос возвращал пустой результат. Обнаружен при smoke-тесте в Docker.

## Зачем тренажёр в проекте

С точки зрения QA это демонстрирует:
- **Тестирование изоляции**: каждое выполнение — чистый in-memory инстанс, нет состояния между запросами
- **Тестирование безопасности**: проверка что DML-запросы (`DROP TABLE`, `DELETE FROM users`) корректно блокируются для read-only задач
- **Граничные значения**: пустой запрос, синтаксическая ошибка SQL, запрос без результатов
- **Производительность**: таймаут выполнения для бесконечных запросов (например, декартово произведение больших таблиц)

SQL-запросы для аналитики и мониторинга production-данных — в [sql-queries/](../sql-queries/).
