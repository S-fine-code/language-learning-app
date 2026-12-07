# Как сделать своё приложение на основе этого проекта

Проект передаётся без ключей и без чужих серверов: всё ниже нужно создать своё.

## 1. Сервер (Supabase, бесплатно)

1. Зарегистрируйтесь на supabase.com и создайте проект.
2. **SQL Editor** → выполните `supabase/schema.sql`, затем (по желанию) `supabase/seed.sql` с демо-учебником.
3. **Edge Functions** → разверните четыре функции из `supabase/functions/`:
   `manage-students` и `room-token` — с проверкой JWT,
   `redeem-invite` и `livekit-webhook` — **без** проверки JWT.
4. **Project Settings → API**: скопируйте Project URL и publishable key в `mobile/lib/config.dart`.
5. Первый администратор центра: см. раздел «Подключить новый центр» в README.md.

## 2. Голосовые комнаты (LiveKit, бесплатный старт)

1. Создайте проект на cloud.livekit.io, возьмите URL (`wss://…`), API Key и API Secret.
2. В Supabase → **Edge Functions → Secrets** добавьте `LIVEKIT_URL`, `LIVEKIT_API_KEY`, `LIVEKIT_API_SECRET`.
3. В LiveKit → **Settings → Webhooks** укажите `https://<ваш-проект>.supabase.co/functions/v1/livekit-webhook`.

Без LiveKit всё остальное приложение работает, только комнаты не откроются.

## 3. Своё приложение

- ID приложения сейчас `com.example.languageapp` (iOS) и `com.example.language_app` (Android) — замените на свой
  в `mobile/ios/Runner.xcodeproj/project.pbxproj`, `mobile/android/app/build.gradle.kts`, `codemagic.yaml`.
- iOS: в Xcode выберите свою команду (Signing & Capabilities → Team).
- Название: `CFBundleDisplayName` в `mobile/ios/Runner/Info.plist`, `android:label` в `AndroidManifest.xml`.

## 4. Другой язык (например, китайский)

- Слова загружаются из Excel по шаблону `docs/words-template.xlsx` в панели центра — код менять не нужно.
- Для китайского удобно писать пиньинь в колонку транскрипции.
- Язык озвучки задан в `mobile/lib/ui/study_screen.dart`: `setLanguage('en-US')` → `setLanguage('zh-CN')`.
- Тексты интерфейса на русском лежат прямо в экранах `mobile/lib/ui/` и `mobile/lib/rooms/`.

## Запуск

```
cd mobile
flutter pub get
flutter run
```
