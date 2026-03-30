# BUG-006: WebSocket-соединение ESP32 обрывается через Caddy proxy

| Поле | Значение |
|------|----------|
| **Severity** | Major |
| **Priority** | High |
| **Компонент** | Backend / WebSocket / Infrastructure |
| **Статус** | Fixed |

## Описание

ESP32 устройства периодически теряют WebSocket-соединение с сервером при работе через Caddy reverse proxy. Соединение обрывается каждые ~30-60 секунд. При прямом подключении к backend (без Caddy) проблема не проявляется.

## Шаги воспроизведения

1. Подключить ESP32 к production серверу (через Caddy)
2. Наблюдать за статусом устройства в админ-панели
3. Через 30-60 секунд устройство становится "offline"
4. Через несколько секунд переподключается и снова "online"

## Ожидаемый результат

ESP32 поддерживает постоянное WebSocket-соединение без разрывов.

## Фактический результат

Устройство переключается online/offline каждые 30-60 секунд. Во время разрыва данные с датчиков не передаются, PID-регулятор не получает температуру.

## Анализ причины

Caddy закрывает idle WebSocket-соединения через configurable timeout (по умолчанию ~30 сек). ESP32 отправляет данные каждые ~1.5 сек, но между пакетами TCP-соединение выглядит idle для Caddy.

Проблема: ни сервер, ни ESP32 не реализовывали WebSocket ping/pong keepalive.

## Решение

Добавлен серверный ping/pong механизм в `liveServer.js`:

```javascript
// Сервер пингует всех клиентов каждые 10 секунд
const PING_INTERVAL = 10_000; // INTERVALS.WS_PING_MS

setInterval(() => {
    wss.clients.forEach(ws => {
        if (!ws.isAlive) {
            ws.terminate(); // Не ответил на предыдущий ping
            return;
        }
        ws.isAlive = false;
        ws.ping();
    });
}, PING_INTERVAL);

// Клиент отвечает pong -> помечаем как alive
ws.on('pong', () => { ws.isAlive = true; });
```

Ping/pong каждые 10 сек не дает Caddy считать соединение idle.

Бонус: если клиент не ответил pong до следующего ping — соединение терминируется, устройство помечается offline. Это дает точное определение отключенных устройств.

## Как обнаружен

Тестирование на реальном ESP32 через production: устройство постоянно переходило в offline. В логах Betterstack видны серии disconnect/reconnect.

## Урок

WebSocket через reverse proxy требует keepalive. Без ping/pong proxy считает idle-соединение мертвым и закрывает его. Это стандартная проблема при использовании Nginx, Caddy, HAProxy с WebSocket.
