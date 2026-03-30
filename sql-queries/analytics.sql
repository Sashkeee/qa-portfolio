-- ============================================================
-- АНАЛИТИЧЕСКИЕ SQL-ЗАПРОСЫ
-- База: SQLite (OrangeBrew — IoT пивоварня)
-- ============================================================

-- 1. Топ-5 самых популярных рецептов (лайки + комментарии)
-- Используется: подсчет "trending score" для главной страницы

SELECT
    r.id,
    r.name,
    r.style,
    u.username AS author,
    COUNT(DISTINCT rl.user_id) AS likes,
    COUNT(DISTINCT rc.id) AS comments,
    COUNT(DISTINCT rl.user_id) * 2 + COUNT(DISTINCT rc.id) AS score
FROM recipes r
JOIN users u ON r.user_id = u.id
LEFT JOIN recipe_likes rl ON rl.recipe_id = r.id
LEFT JOIN recipe_comments rc ON rc.recipe_id = r.id AND rc.deleted_at IS NULL
WHERE r.is_public = 1
GROUP BY r.id
ORDER BY score DESC
LIMIT 5;


-- 2. Статистика варок по месяцам (за последний год)
-- Используется: дашборд активности

SELECT
    strftime('%Y-%m', created_at) AS month,
    COUNT(*) AS total_sessions,
    SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END) AS completed,
    SUM(CASE WHEN status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled,
    ROUND(
        100.0 * SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END) / COUNT(*),
        1
    ) AS completion_rate_pct
FROM brew_sessions
WHERE created_at >= datetime('now', '-1 year')
GROUP BY month
ORDER BY month DESC;


-- 3. Среднее число шагов затирания по стилю пива
-- Используется: аналитика рецептов

SELECT
    style,
    COUNT(*) AS recipe_count,
    ROUND(AVG(json_array_length(mash_steps)), 1) AS avg_mash_steps,
    ROUND(AVG(abv), 1) AS avg_abv,
    ROUND(AVG(ibu), 0) AS avg_ibu
FROM recipes
WHERE style IS NOT NULL AND style != ''
GROUP BY style
HAVING recipe_count >= 2
ORDER BY recipe_count DESC;


-- 4. Пользователи с наибольшим количеством рецептов и варок
-- Используется: лидерборд

SELECT
    u.username,
    COUNT(DISTINCT r.id) AS recipes,
    COUNT(DISTINCT bs.id) AS brew_sessions,
    COUNT(DISTINCT d.id) AS devices,
    u.subscription_tier,
    u.created_at AS registered
FROM users u
LEFT JOIN recipes r ON r.user_id = u.id
LEFT JOIN brew_sessions bs ON bs.user_id = u.id
LEFT JOIN devices d ON d.user_id = u.id
GROUP BY u.id
ORDER BY recipes DESC, brew_sessions DESC;


-- 5. Распределение рецептов по крепости (ABV) — гистограмма
-- Классы эквивалентности для ABV

SELECT
    CASE
        WHEN abv < 3 THEN 'Session (<3%)'
        WHEN abv < 5 THEN 'Light (3-5%)'
        WHEN abv < 7 THEN 'Standard (5-7%)'
        WHEN abv < 9 THEN 'Strong (7-9%)'
        ELSE 'Very Strong (9%+)'
    END AS abv_range,
    COUNT(*) AS count
FROM recipes
GROUP BY abv_range
ORDER BY MIN(abv);


-- 6. Похожие рецепты (по стилю, исключая текущий)
-- Используется: "Похожие рецепты" на странице рецепта

SELECT
    r.id,
    r.name,
    r.style,
    r.abv,
    r.ibu,
    u.username AS author,
    COUNT(rl.user_id) AS likes
FROM recipes r
JOIN users u ON r.user_id = u.id
LEFT JOIN recipe_likes rl ON rl.recipe_id = r.id
WHERE r.is_public = 1
  AND r.style = (SELECT style FROM recipes WHERE id = :current_recipe_id)
  AND r.id != :current_recipe_id
GROUP BY r.id
ORDER BY likes DESC
LIMIT 5;


-- 7. Window function: ранг пользователя по количеству рецептов

SELECT
    u.username,
    COUNT(r.id) AS recipe_count,
    RANK() OVER (ORDER BY COUNT(r.id) DESC) AS rank,
    ROUND(
        100.0 * COUNT(r.id) / SUM(COUNT(r.id)) OVER (),
        1
    ) AS pct_of_total
FROM users u
LEFT JOIN recipes r ON r.user_id = u.id
GROUP BY u.id
ORDER BY rank;
