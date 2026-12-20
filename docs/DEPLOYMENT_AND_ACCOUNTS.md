# Публикация, аккаунты и хранение доступов

Документ описывает бесплатную конфигурацию «Моей недели». Здесь намеренно нет
паролей, одноразовых кодов и закрытых ключей. Их нельзя хранить в Git, APK или
PWA. Заполняйте только адреса и логины, не являющиеся секретами.

## Карта сервисов

| Назначение | Сервис | Адрес |
| --- | --- | --- |
| Исходный код и сборка | GitHub | `https://github.com/asnovikovmsk-spec/moya-nedelya` |
| Установочная PWA | GitHub Pages | `https://asnovikovmsk-spec.github.io/moya-nedelya/` |
| База, вход, Realtime | Supabase | `https://supabase.com/dashboard/project/utfrigeoswgmnenryzct` |
| SQL-схема | Репозиторий | `supabase/migrations/202612160001_create_planner_snapshots.sql` |
| Автосборка | Репозиторий | `.github/workflows/deploy-pages.yml` |

## Учётные записи

### GitHub

- Логин: `asnovikovmsk-spec`.
- Email: задаёт и хранит пользователь в GitHub.
- Пароль: создаёт пользователь; в проекте и этом документе не хранится.
- Двухфакторная аутентификация: рекомендуется; резервные коды хранит только
  пользователь в менеджере паролей.
- Тариф: GitHub Free. Для бесплатного GitHub Pages репозиторий будет публичным.

### Supabase

Рекомендуемый вариант — `Continue with GitHub`. Тогда отдельного пароля
Supabase нет: доступ определяется аккаунтом GitHub. Если выбран вход по email и
паролю, пароль создаёт и хранит пользователь, а не приложение.

- Организация: `Moya Nedelya` (`pdstrhovywrkticsmpbe`).
- Проект: `moya-nedelya`.
- Project ref: `utfrigeoswgmnenryzct`.
- Dashboard: `https://supabase.com/dashboard/project/utfrigeoswgmnenryzct`.
- Project URL: `https://utfrigeoswgmnenryzct.supabase.co`.
- Вход владельца: через GitHub `asnovikovmsk-spec`; отдельного пароля Supabase
  нет.
- Пароль базы данных: создан и сохранён владельцем в менеджере паролей как
  `Supabase / Moya Nedelya / Database password`; в репозитории и у ассистента
  не хранится.
- Тариф: Free. Не добавляйте платные Compute, Custom Domain, PITR или Pro без
  отдельного подтверждения владельца.

### Пользователи приложения

В самом планнере пароль не используется. Пользователь вводит email и получает
одноразовую magic link. Сессия безопасно сохраняется SDK Supabase на устройстве.

## Какие значения нужны приложению

В GitHub откройте:

`Repository → Settings → Secrets and variables → Actions → Variables`

Создайте две **Variables**, не Secrets:

| Имя | Где взять | Секретность |
| --- | --- | --- |
| `SUPABASE_URL` | Supabase → Project Settings → API | Публичное значение |
| `SUPABASE_PUBLISHABLE_KEY` | Supabase → Project Settings → API Keys | Публичный publishable key |

`service_role`, JWT secret, database password и access token GitHub приложению
не нужны. Никогда не добавляйте их в Variables, исходный код или
`--dart-define`.

## Настройка Supabase

1. Создайте проект на тарифе Free.
2. Откройте SQL Editor.
3. Выполните содержимое
   `supabase/migrations/202612160001_create_planner_snapshots.sql`.
4. Откройте Authentication → URL Configuration.
5. Site URL:
   `https://asnovikovmsk-spec.github.io/moya-nedelya/`
6. Additional Redirect URLs:
   - `https://asnovikovmsk-spec.github.io/moya-nedelya/**`
   - `moyanedelya://login-callback/`
7. В Authentication → Providers оставьте Email включённым.

RLS-политики разрешают чтение и изменение строки только тому пользователю,
чей `auth.uid()` совпадает с `user_id`. Анонимному пользователю доступ к таблице
запрещён.

## Настройка GitHub Pages

1. Создайте публичный репозиторий на GitHub Free.
2. Добавьте remote и отправьте ветку `redesign/premium`.
3. Откройте Settings → Pages.
4. Source: `GitHub Actions`.
5. Добавьте две Variables из раздела выше.
6. Запустите workflow `Deploy iPhone PWA` или отправьте новый коммит.

Workflow выполняет тесты, собирает Flutter Web с правильным `base-href`,
передаёт публичную конфигурацию Supabase и публикует PWA через HTTPS.

## Установка на iPhone

1. Откройте адрес GitHub Pages в Safari.
2. Нажмите «Поделиться».
3. Выберите «На экран Домой».
4. Запустите и откройте меню → «Синхронизация».
5. Введите email и откройте одноразовую ссылку из письма.

## Бесплатные лимиты и защита от расходов

- GitHub Pages и Actions используются в рамках GitHub Free.
- Supabase используется только на Free Plan.
- В проекте нет платных add-on, собственного домена Supabase, PITR или Pro.
- Платёжная карта для описанной конфигурации не требуется.
- Если интерфейс предложит trial, Pro, платный Compute или ввод карты, действие
  нужно остановить и отдельно согласовать с владельцем.

## Восстановление

Локальная копия остаётся основной при потере сети. Дополнительно пользователь
может экспортировать JSON из левого меню. На бесплатном Supabase нет
автоматических ежедневных резервных копий, поэтому JSON-экспорт следует делать
периодически.

