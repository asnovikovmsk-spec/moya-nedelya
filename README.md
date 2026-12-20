# Моя неделя

Кроссплатформенный планнер задач на Flutter для Android и iPhone PWA.

- Репозиторий: https://github.com/asnovikovmsk-spec/moya-nedelya
- PWA: https://asnovikovmsk-spec.github.io/moya-nedelya/

## Возможности

- недельный и месячный планы с drag-and-drop;
- приоритеты, лимиты переноса и ограничения дня;
- повторяющиеся задачи, чек-листы, шаблоны и направления;
- фокус-режим, серии продуктивности, уровни и достижения;
- аналитика, недельный итог и магазин пользовательских наград;
- светлая и тёмная темы;
- экспорт и импорт JSON;
- автономная работа PWA и установка на экран «Домой» iPhone.

## Android

```powershell
flutter build apk --release
```

Готовый APK находится в `build/app/outputs/flutter-apk/app-release.apk`.

## Web / PWA

```powershell
flutter build web --release
```

Статическая PWA-сборка находится в `build/web`. Для корректной работы
Service Worker и офлайн-кэша её нужно размещать через HTTPS.

Для локальной проверки:

```powershell
python -m http.server 8080 --directory build/web
```

На iPhone откройте HTTPS-адрес в Safari, нажмите «Поделиться» и выберите
«На экран Домой». Задачи и настройки сначала сохраняются локально. После
подключения бесплатного Supabase они автоматически синхронизируются между
Android, iPhone PWA и браузером; JSON остаётся ручной резервной копией.

Автоматическая публикация GitHub Pages, бесплатная Supabase-синхронизация,
RLS-схема и карта учётных записей описаны в
[`docs/DEPLOYMENT_AND_ACCOUNTS.md`](docs/DEPLOYMENT_AND_ACCOUNTS.md).

Браузерные напоминания работают, пока PWA открыто. Доставка уведомлений при
полностью закрытом приложении потребует отдельного Web Push-сервера.
