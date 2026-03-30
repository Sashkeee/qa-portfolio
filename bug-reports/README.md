# Bug Reports

Баг-репорты из реального IoT-проекта OrangeBrew.
Все баги обнаружены в процессе ручного и автоматизированного тестирования.

## Severity vs Priority

| Severity | Описание |
|----------|----------|
| Critical | Потеря данных, краш сервера, утечка данных между пользователями |
| Major | Функциональность не работает, но workaround есть |
| Medium | Работает неправильно, но система стабильна |
| Low | Косметический дефект, неудобство UX |

## Список

| ID | Название | Severity | Priority | Статус |
|----|----------|----------|----------|--------|
| BUG-001 | Race condition при graceful shutdown | Critical | High | Fixed |
| BUG-002 | HTTP polling не отключается при активном WebSocket | Medium | Medium | Fixed |
| BUG-003 | Dropdown закрывается при обновлении данных с датчика | Low | Medium | Fixed |
| BUG-004 | Caddyfile route order: /auth/* перехватывается catch-all | Critical | Critical | Fixed |
| BUG-005 | Docker volume перезаписывает файлы данных тренажера | Major | High | Fixed |
| BUG-006 | WS-соединение ESP32 обрывается через Caddy proxy | Major | High | Fixed |
| BUG-007 | Мертвые конфиги Tailwind блокируют Docker build | Medium | Medium | Fixed |
