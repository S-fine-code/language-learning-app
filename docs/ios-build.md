# Как получить приложение на iPhone

Код приложения общий для Android и iOS (Flutter). Собрать версию для iPhone можно только на Mac.
Если Mac нет, подойдёт облачная сборка: Codemagic предоставляет Mac и бесплатно даёт 500 минут сборки в месяц.

## Что нужно

1. **Apple Developer Program** — 99 $ в год, оформляется на [developer.apple.com](https://developer.apple.com/programs/).
   Без этого Apple не разрешает ставить приложение на iPhone, кроме своего, подключённого к Mac.
2. **Репозиторий на GitHub** (бесплатно) — туда выкладывается эта папка проекта.
3. **Аккаунт на [codemagic.io](https://codemagic.io)** — вход через GitHub.

## Шаги (один раз)

1. **App Store Connect.** Откройте [appstoreconnect.apple.com](https://appstoreconnect.apple.com) → Apps → «+» → New App.
   - Bundle ID: `com.example.languageapp` (сначала зарегистрируйте его в Certificates, IDs & Profiles → Identifiers).
   - Название: например, «English App».
2. **Ключ API.** App Store Connect → Users and Access → Integrations → App Store Connect API → «+» с ролью App Manager.
   Скачайте файл `.p8` и запишите Issuer ID и Key ID.
3. **Codemagic.**
   - Team settings → Integrations → Developer Portal → Connect. Назовите ключ `AppStoreConnectKey` и загрузите `.p8`, Issuer ID и Key ID.
   - Team settings → Code signing identities: создайте сертификат типа Apple Distribution и профиль App Store для `com.example.languageapp`.
     Это делается кнопками прямо в Codemagic.
4. **Подключите проект.** Add application → GitHub → ваш репозиторий. Codemagic найдёт файл `codemagic.yaml` в корне.
5. **Запустите сборку** workflow **iOS → TestFlight**. Через 15–25 минут сборка появится в TestFlight.
6. **Установите на iPhone.** Поставьте приложение **TestFlight** из App Store и добавьте свой Apple ID в тестировщики
   (App Store Connect → TestFlight → Internal Testing). Так же можно приглашать директоров центров, до 10 000 человек по email.

## Показ без iPhone-сборки

До сборки для iPhone на любом iPhone можно открыть веб-версию в Safari (`release/english-app-web.zip`, выложенная на хостинг).
Там есть те же кнопки «Демо: студент» и «Демо: центр».
