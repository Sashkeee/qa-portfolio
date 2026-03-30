# BUG-005: Docker volume перезаписывает файлы данных тренажера

| Поле | Значение |
|------|----------|
| **Severity** | Major |
| **Priority** | High |
| **Компонент** | Infrastructure / Docker |
| **Статус** | Fixed |

## Описание

SQL Trainer перестал работать после деплоя в Docker. Задачи не загружаются, схема пустая. При этом локально все работает.

## Шаги воспроизведения

1. Разместить `sql-tasks.json` и `trainer-seed.sql` в `backend/data/`
2. Собрать Docker-образ
3. Запустить `docker compose up`
4. Открыть SQL Trainer -> вкладка "Tasks"

## Ожидаемый результат

Загружается 43 SQL-задачи, доступна схема учебной БД.

## Фактический результат

```json
{"tasks": []}
```

Задачи пустые, схема не доступна.

## Анализ причины

Docker Compose конфигурация монтирует volume для данных:

```yaml
volumes:
  - ./data:/app/data    # Персистентное хранилище для SQLite
```

При первом запуске volume **пуст**. Docker монтирует пустую директорию поверх `/app/data`, перезаписывая файлы `sql-tasks.json` и `trainer-seed.sql`, которые были скопированы в образ при build.

**Схема проблемы:**
```
Build time:  COPY . /app  -> /app/data/sql-tasks.json EXISTS
Run time:    mount volume -> /app/data/ = EMPTY (volume wins)
```

## Решение

Переместить файлы тренажера из `data/` в `db/`:

```
backend/
  db/
    trainer-seed.sql    # <-- сюда (не затирается volume)
    sql-tasks.json      # <-- сюда
  data/
    orangebrew.db       # <-- только БД (volume нужен только для нее)
```

В коде обновить пути:
```javascript
// БЫЛО
const tasks = JSON.parse(readFileSync('./data/sql-tasks.json'));
// СТАЛО
const tasks = JSON.parse(readFileSync('./db/sql-tasks.json'));
```

## Как обнаружен

Smoke-тест после деплоя: SQL Trainer показывал пустой список задач. Локально (без Docker) все работало.

## Урок

Docker volumes перезаписывают содержимое образа при монтировании. Статические файлы (конфиги, seed-данные) не должны лежать в директориях, которые монтируются как volumes. Только runtime-данные (БД, uploads) должны быть в volume-директориях.
