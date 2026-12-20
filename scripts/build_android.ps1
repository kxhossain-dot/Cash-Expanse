$ErrorActionPreference = "Stop"

if (-not (Test-Path "android")) {
  flutter create --platforms=android .
}
if (Test-Path "test\widget_test.dart") {
  Remove-Item "test\widget_test.dart" -Force
}

flutter pub get
dart run flutter_launcher_icons
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release

New-Item -ItemType Directory -Force -Path "dist" | Out-Null
Copy-Item "build\app\outputs\flutter-apk\app-release.apk" -Destination "dist\CashExpense-Android-v1.5.apk" -Force
Write-Host "Android APK saved to .\dist\CashExpense-Android-v1.5.apk"
