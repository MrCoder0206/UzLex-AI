# Environment and versions

Phase 8 verification environment (2026-11-27):

- Flutter 3.50.1 / Dart 3.14.0, using the writable SDK copy at `/tmp/uzlex-flutter`; the installed SDK at `/home/shahboz/develop/flutter` was read-only.
- Android SDK `/home/shahboz/Android/Sdk`, platforms 35/36/37, Build Tools 36.0.0; Android licenses were accepted.
- Flutter selected Android Studio JBR Java 25.0.4.1. System Java is OpenJDK 17.0.21; Gradle targets Java 17.
- Python 3.14.4 / pytest 8.4.2 in `backend/.venv`.
- Flutter package cache is `/home/shahboz/.pub-cache`. `flutter pub get --offline` resolved the locked dependencies without changing their versions.

On this machine, use the following Flutter environment when needed:

```bash
export PATH=/tmp/uzlex-flutter/bin:$PATH
export HOME=/tmp/uzlex-home
export PUB_CACHE=/home/shahboz/.pub-cache
export ANDROID_HOME=/home/shahboz/Android/Sdk
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export CI=true
```

The SDK copy and temporary HOME are machine-specific. Developers should use a writable Flutter SDK and their local Android SDK. Android Gradle Plugin 9.1.1 and Gradle 9.3.1 build successfully here, though Flutter reports future compatibility warnings for these versions and the Kotlin Gradle plugin.
