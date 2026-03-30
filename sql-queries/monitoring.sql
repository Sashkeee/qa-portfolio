-- ============================================================
-- МОНИТОРИНГ И БЕЗОПАСНОСТЬ — SQL-ЗАПРОСЫ
-- Audit log, активность пользователей, подозрительные действия
-- ============================================================

-- 1. Последние 20 событий аудита (общий лог)

SELECT
    al.id,
    al.action,
    al.user_id,
    u.username,
    al.details,
    al.ip,
    al.created_at
FROM audit_log al
LEFT JOIN users u ON al.user_id = u.id
ORDER BY al.created_at DESC
LIMIT 20;


-- 2. Неудачные попытки входа за последние 24 часа
-- Используется: мониторинг brute force атак

SELECT
    user_id,
    details,
    ip,
    created_at
FROM audit_log
WHERE action = 'user.login_failed'
  AND created_at >= datetime('now', '-24 hours')
ORDER BY created_at DESC;


-- 3. Топ IP-адресов по неудачным логинам (подозрительная активность)

SELECT
    ip,
    COUNT(*) AS failed_attempts,
    COUNT(DISTINCT json_extract(details, '$.username')) AS unique_usernames,
    MIN(created_at) AS first_attempt,
    MAX(created_at) AS last_attempt
FROM audit_log
WHERE action = 'user.login_failed'
  AND created_at >= datetime('now', '-24 hours')
GROUP BY ip
HAVING failed_attempts >= 5
ORDER BY failed_attempts DESC;


-- 4. Действия забаненных пользователей (попытки доступа после бана)

SELECT
    al.action,
    al.user_id,
    u.username,
    u.banned_at,
    u.ban_reason,
    al.created_at AS attempt_at,
    al.ip
FROM audit_log al
JOIN users u ON al.user_id = u.id
WHERE u.banned_at IS NOT NULL
  AND al.created_at > u.banned_at
ORDER BY al.created_at DESC;


-- 5. Статистика аудита по типам действий за последнюю неделю

SELECT
    action,
    COUNT(*) AS count,
    COUNT(DISTINCT user_id) AS unique_users
FROM audit_log
WHERE created_at >= datetime('now', '-7 days')
GROUP BY action
ORDER BY count DESC;


-- 6. Устройства, которые давно не были онлайн (потенциально потерянные)

SELECT
    d.id,
    d.name,
    d.status,
    d.last_seen,
    u.username AS owner,
    ROUND(
        julianday('now') - julianday(d.last_seen),
        0
    ) AS days_offline
FROM devices d
JOIN users u ON d.user_id = u.id
WHERE d.last_seen < datetime('now', '-7 days')
ORDER BY d.last_seen;


-- 7. Активность пользователей по дням (retention/engagement)

SELECT
    DATE(al.created_at) AS day,
    COUNT(DISTINCT al.user_id) AS active_users,
    COUNT(*) AS total_actions,
    ROUND(1.0 * COUNT(*) / COUNT(DISTINCT al.user_id), 1) AS actions_per_user
FROM audit_log al
WHERE al.created_at >= datetime('now', '-30 days')
GROUP BY day
ORDER BY day DESC;


-- 8. Административные действия (требуют особого контроля)

SELECT
    al.action,
    al.user_id,
    u.username AS admin,
    al.details,
    al.ip,
    al.created_at
FROM audit_log al
JOIN users u ON al.user_id = u.id
WHERE al.action LIKE 'admin.%'
ORDER BY al.created_at DESC
LIMIT 50;


-- 9. Размер аудит-лога и retention check
-- Записи старше 30 дней должны удаляться cleanup job'ом

SELECT
    COUNT(*) AS total_records,
    MIN(created_at) AS oldest_record,
    MAX(created_at) AS newest_record,
    ROUND(julianday(MAX(created_at)) - julianday(MIN(created_at)), 0) AS span_days,
    SUM(CASE WHEN created_at < datetime('now', '-30 days') THEN 1 ELSE 0 END) AS stale_records
FROM audit_log;


-- 10. Emergency stop события (критические — требуют расследования)

SELECT
    al.user_id,
    u.username,
    al.details,
    al.ip,
    al.created_at
FROM audit_log al
JOIN users u ON al.user_id = u.id
WHERE al.action = 'control.emergency_stop'
ORDER BY al.created_at DESC;
