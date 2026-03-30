# BUG-001: Race condition при graceful shutdown

| Поле | Значение |
|------|----------|
| **Severity** | Critical |
| **Priority** | High |
| **Компонент** | Backend / WebSocket / Database |
| **Версия** | 1.x (до коммита fix: graceful shutdown order) |
| **Статус** | Fixed |

## Окружение

- Backend: Node.js + Express + ws 8.18.0 + better-sqlite3
- Deploy: Docker Compose на VPS
- Reverse proxy: Caddy

## Описание

При получении SIGTERM (Docker restart / deploy) сервер крашится с ошибкой `TypeError: Cannot read properties of null (reading 'prepare')`.

## Шаги воспроизведения

1. Запустить backend в Docker с подключенным ESP32 (или MockSerial)
2. Убедиться, что ESP32 регулярно отправляет данные (каждые ~1.5 сек)
3. Выполнить `docker compose restart backend`
4. Проверить логи контейнера

## Ожидаемый результат

Сервер корректно завершает работу:
- WebSocket-соединения закрываются
- База данных закрывается
- Процесс завершается с кодом 0

## Фактический результат

```
TypeError: Cannot read properties of null (reading 'prepare')
    at runSql (database.js:XX)
    at mapSensors (sensorMapper.js:XX)
    at handleSensorData (liveServer.js:XX)
```

Сервер крашится с кодом 1. При следующем запуске возможны проблемы с WAL-файлом SQLite.

## Анализ причины (Root Cause)

Порядок shutdown был неправильным:

```
БЫЛО (неправильно):
1. closeDatabase()     -- БД = null
2. closeWebSocket()    -- ESP32 отключается
3. server.close()

Между шагами 1 и 2 ESP32 успевает отправить последний пакет данных.
WebSocket handler вызывает mapSensors() -> db.prepare() -> CRASH (db = null)
```

## Решение

Изменен порядок shutdown:

```
СТАЛО (правильно):
1. closeWebSocket()    -- ESP32 отключается, новых данных не будет
2. closeDatabase()     -- БД закрывается безопасно
3. server.close()      -- HTTP сервер закрывается последним
```

Дополнительно: добавлен null-check в `runSql()` — если БД закрыта, запрос игнорируется (defensive coding).

## Как обнаружен

В Betterstack логах после каждого деплоя (CI/CD push) появлялась ошибка. Локально не воспроизводилось — без Docker процесс убивается мгновенно (SIGKILL), а SIGTERM отправляется только в Docker (graceful shutdown).

## Воспроизводимость

- Docker: 100% (при наличии активного ESP32/Mock)
- Локально (Ctrl+C): ~30% (зависит от тайминга)

## Урок

Race condition при shutdown — типичная проблема в системах с несколькими I/O-подсистемами. Порядок закрытия ресурсов должен быть обратным порядку их зависимостей: сначала закрываем источники данных (WebSocket), потом хранилища (БД).
