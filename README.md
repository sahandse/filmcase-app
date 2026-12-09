# Filmcase

Flutter application for Android and Android TV. Both use the same APK; TV mode is detected at runtime.

```sh
cd flutter
flutter pub get
flutter analyze
flutter build apk --debug
```

The legacy standalone Kotlin/Compose application has been removed from the current source tree. Android platform bridge code under `flutter/android` remains necessary for Flutter.
