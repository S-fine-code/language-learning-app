# Приложение на iPhone через свой MacBook (Xcode)

С Mac приложение можно поставить на свой iPhone **бесплатно**, с обычным Apple ID.
Ограничение бесплатного способа: приложение работает 7 дней, потом его нужно снова запустить из Xcode (2 минуты).
Чтобы раздавать приложение другим (TestFlight, App Store), нужен Apple Developer Program за 99 $ в год, см. [ios-build.md](ios-build.md).

## 1. Подготовить Mac (один раз, около часа, в основном загрузка)

1. **Xcode:** App Store → Xcode → «Загрузить». Откройте его один раз, согласитесь с лицензией и дождитесь установки компонентов.
   Если Xcode спросит про платформы, отметьте **iOS**.
2. **Терминал** (Программы → Утилиты → Терминал). Установите Homebrew (менеджер программ):
   ```
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```
   В конце установщик напишет две команды `echo ... >> ~/.zprofile` и `eval ...` — выполните их.
3. Установите Flutter и CocoaPods:
   ```
   brew install --cask flutter
   brew install cocoapods
   ```
4. Проверьте: `flutter doctor`. Строки **Flutter** и **Xcode** должны быть с зелёной галочкой.
   Строки про Android и Chrome на Mac не нужны.

## 2. Перенести проект на Mac

Возьмите с Windows-компьютера файл `release\english-app-source.zip` (исходный код без лишних файлов),
перенесите на Mac (Telegram, флешка, AirDrop) и распакуйте, например, в папку «Документы».

## 3. Подключить iPhone

1. Подключите iPhone к Mac кабелем, на телефоне нажмите «Доверять этому компьютеру».
2. На iPhone включите **Режим разработчика**: Настройки → Конфиденциальность и безопасность → Режим разработчика → вкл.
   Телефон перезагрузится. Если пункта нет, он появится после шага 4.
3. В Xcode: Xcode → Settings → Accounts → «+» → Apple ID → войдите своим Apple ID.

## 4. Подписать приложение (один раз)

1. В Терминале:
   ```
   cd ~/Documents/english-app/mobile
   flutter pub get
   open ios/Runner.xcworkspace
   ```
2. В открывшемся Xcode слева нажмите **Runner** (синяя иконка) → вкладка **Signing & Capabilities**.
3. **Team:** выберите свой Apple ID (Personal Team).
4. **Bundle Identifier:** если Xcode пишет, что он занят, допишите что-нибудь своё в конец,
   например `com.example.languageapp.myname`.

## 5. Запустить на iPhone

В Терминале, в той же папке `mobile`:
```
flutter run --release
```
Flutter соберёт приложение (первый раз 5–10 минут) и установит его на телефон.

Если на iPhone появится «Ненадёжный разработчик»: Настройки → Основные → VPN и управление устройством →
ваш Apple ID → «Доверять». Затем откройте приложение снова.

## Как обновить

Получили новую версию проекта: замените папку, затем `flutter pub get` и `flutter run --release`.
