# ROBOSYNC — Phase 8: Testing, Signing & Release Build Guide

A futuristic racing-game inspired Android robot controller built with **Flutter** and **Dart**, communicating with an Arduino robot car over **HC-05 Classic Bluetooth SPP**.

---

## 1. Pre-Release Verification Commands

Run in `c:\Users\adity\Downloads\Robo`:

```bash
# Fetch dependencies
flutter pub get

# Static analysis (verify zero errors/warnings)
flutter analyze

# Simulated unit & widget tests (uses FakeBluetoothService)
flutter test

# Build Debug APK for phone testing
flutter build apk --debug
```

Debug APK output:
`build/app/outputs/flutter-apk/app-debug.apk`

---

## 2. Release Keystore & Signed APK (`app-release.apk`)

> Never commit `android/key.properties` or any `*.jks` / `*.keystore` file to version control (already excluded in `.gitignore`).

1. Generate a release keystore using `keytool` (included with JDK / Android Studio):

```bash
keytool -genkey -v -keystore android/app/robosync-release.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias robosync
```

2. Copy `android/key.properties.example` to `android/key.properties` and enter your keystore passwords/alias:

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=robosync
storeFile=robosync-release.jks
```

3. Build the signed release APK:

```bash
flutter build apk --release
```

Signed Release APK output:
`build/app/outputs/flutter-apk/app-release.apk`
