# BUG-002: HTTP polling не отключается при активном WebSocket

| Поле | Значение |
|------|----------|
| **Severity** | Medium |
| **Priority** | Medium |
| **Компонент** | Frontend / useProcess.js |
| **Статус** | Fixed |

## Описание

Frontend-хук `useProcess.js` использует два канала получения данных:
- **WebSocket** (основной) — данные приходят в реальном времени
- **HTTP polling** (fallback) — запрос каждые N секунд, если WS отключен

Баг: HTTP polling был активен **всегда**, независимо от состояния WebSocket.

## Шаги воспроизведения

1. Открыть страницу варки (Mashing/Boiling)
2. Убедиться, что WebSocket подключен (зеленый индикатор)
3. Открыть DevTools -> Network
4. Наблюдать запросы к `GET /api/process/status`

## Ожидаемый результат

При активном WebSocket запросы к `/api/process/status` отсутствуют — данные приходят через WS.

## Фактический результат

Каждые 2 секунды отправляется `GET /api/process/status`, даже при активном WebSocket. Каждый запрос дублирует данные, которые уже получены через WS.

## Влияние

- Нагрузка на сервер x2 (каждый открытый клиент генерирует лишние запросы)
- Аномально высокий трафик к `/api/process/status` на дашборде Betterstack
- Потенциальные проблемы при масштабировании (N пользователей * 30 req/min каждый)

## Как обнаружен

На дашборде Betterstack "HTTP requests by status code" обнаружен аномально высокий объем запросов к `/api/process/status` — в 10 раз больше ожидаемого.

## Решение

Добавлена проверка состояния WebSocket перед запуском polling:

```javascript
// БЫЛО: polling всегда активен
useEffect(() => {
    const interval = setInterval(fetchStatus, 2000);
    return () => clearInterval(interval);
}, []);

// СТАЛО: polling только при отключенном WS
useEffect(() => {
    if (wsConnected) return; // WS активен — polling не нужен
    const interval = setInterval(fetchStatus, 2000);
    return () => clearInterval(interval);
}, [wsConnected]);
```

## Урок

Мониторинг (Betterstack дашборды) помог обнаружить баг, который не проявлялся визуально — система работала корректно, но с лишней нагрузкой. Без метрик баг мог оставаться незамеченным месяцами.
