-- ============================================================
-- ВАЛИДАЦИЯ ДАННЫХ — SQL-ЗАПРОСЫ
-- Проверка целостности данных и поиск аномалий
-- ============================================================

-- 1. Рецепты без владельца (сломанный FK после удаления пользователя)
-- Ожидание: 0 строк (FK CASCADE должен удалять)

SELECT r.id, r.name, r.user_id
FROM recipes r
LEFT JOIN users u ON r.user_id = u.id
WHERE u.id IS NULL;


-- 2. Сессии без привязанного рецепта

SELECT bs.id, bs.type, bs.status, bs.recipe_id, bs.created_at
FROM brew_sessions bs
LEFT JOIN recipes r ON bs.recipe_id = r.id
WHERE bs.recipe_id IS NOT NULL
  AND r.id IS NULL;


-- 3. Устройства без владельца

SELECT d.id, d.name, d.user_id, d.status, d.last_seen
FROM devices d
LEFT JOIN users u ON d.user_id = u.id
WHERE d.user_id IS NOT NULL
  AND u.id IS NULL;


-- 4. Дубликаты api_key в устройствах (должны быть уникальны)
-- Ожидание: 0 строк

SELECT api_key, COUNT(*) AS cnt
FROM devices
WHERE api_key IS NOT NULL
GROUP BY api_key
HAVING cnt > 1;


-- 5. Паринг-коды, которые не были очищены (старше 24 часов)
-- cleanup job должен их удалять

SELECT id, pairing_code, user_id, expires_at, used_at
FROM device_pairings
WHERE expires_at < datetime('now', '-1 day');


-- 6. Лайки от несуществующих пользователей

SELECT rl.recipe_id, rl.user_id
FROM recipe_likes rl
LEFT JOIN users u ON rl.user_id = u.id
WHERE u.id IS NULL;


-- 7. Комментарии с нулевым текстом (не должно быть)

SELECT id, recipe_id, user_id, text, created_at
FROM recipe_comments
WHERE text IS NULL OR TRIM(text) = '';


-- 8. Рецепты с невалидным JSON в полях
-- SQLite хранит ingredients/mash_steps как TEXT (JSON string)

SELECT id, name, 'ingredients' AS field
FROM recipes
WHERE ingredients IS NOT NULL
  AND json_valid(ingredients) = 0

UNION ALL

SELECT id, name, 'mash_steps' AS field
FROM recipes
WHERE mash_steps IS NOT NULL
  AND json_valid(mash_steps) = 0

UNION ALL

SELECT id, name, 'hop_additions' AS field
FROM recipes
WHERE hop_additions IS NOT NULL
  AND json_valid(hop_additions) = 0;


-- 9. Пользователи с одинаковым email (уникальность)
-- Ожидание: 0 строк

SELECT email, COUNT(*) AS cnt
FROM users
WHERE email IS NOT NULL
GROUP BY LOWER(email)
HAVING cnt > 1;


-- 10. Сессии в статусе 'active' старше 24 часов (забытые/зависшие)

SELECT
    bs.id,
    bs.type,
    bs.status,
    bs.created_at,
    ROUND(
        (julianday('now') - julianday(bs.created_at)) * 24,
        1
    ) AS hours_active,
    u.username
FROM brew_sessions bs
JOIN users u ON bs.user_id = u.id
WHERE bs.status = 'active'
  AND bs.created_at < datetime('now', '-24 hours')
ORDER BY bs.created_at;


-- 11. Проверка целостности settings_v2 (парсинг JSON value)

SELECT key, value, user_id
FROM settings_v2
WHERE value IS NOT NULL
  AND json_valid(value) = 0
  AND value NOT LIKE '"%'   -- простые строковые значения не обязаны быть JSON
  AND value NOT GLOB '[0-9]*'; -- числа тоже ОК
