# BUG-007: Мертвые конфиги Tailwind блокируют Docker build

| Поле | Значение |
|------|----------|
| **Severity** | Medium |
| **Priority** | Medium |
| **Компонент** | Frontend / Build |
| **Статус** | Fixed |

## Описание

Docker build фронтенда падает с ошибкой, связанной с Tailwind CSS. При этом проект не использует Tailwind — стили написаны вручную в CSS-файлах.

## Шаги воспроизведения

1. Выполнить `docker build -t frontend .` в директории `frontend/`
2. Build падает на этапе `npm run build` (Vite)

## Ожидаемый результат

Build завершается успешно.

## Фактический результат

```
Error: Cannot find module 'tailwindcss'
```

Vite находит `postcss.config.js` и `tailwind.config.js` в корне `frontend/`, пытается загрузить Tailwind как PostCSS-плагин, но пакета `tailwindcss` нет в `package.json`.

## Анализ причины

Файлы `postcss.config.js` и `tailwind.config.js` были созданы при первоначальной настройке проекта (возможно, через `create-vite` или `npx tailwindcss init`), но Tailwind так и не был использован. Стили написаны вручную.

Локально build работал, потому что `tailwindcss` был установлен глобально на машине разработчика. В Docker — чистый `npm install` по `package.json`, где Tailwind отсутствует.

## Решение

Удалить мертвый код:

```bash
rm frontend/postcss.config.js
rm frontend/tailwind.config.js
```

Проект не использует Tailwind — файлы конфигурации не нужны.

## Как обнаружен

Первая попытка собрать Docker-образ frontend. Локально build работал — расхождение окружений (глобально установленный пакет).

## Урок

"Работает на моей машине" — классическая проблема из-за глобальных зависимостей. Docker build в CI/CD выявляет такие расхождения. Мертвый код (неиспользуемые конфиги, пакеты) следует удалять, а не оставлять "на всякий случай".
