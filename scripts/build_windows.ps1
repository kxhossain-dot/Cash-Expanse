$ErrorActionPreference = "Stop"

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  $candidates = @(
    "C:\src\flutter\bin",
    "$env:USERPROFILE\flutter\bin",
    "$env:LOCALAPPDATA\flutter\bin"
  )
  foreach ($dir in $candidates) {
    if (Test-Path (Join-Path $dir "flutter.bat")) {
      $env:Path = "$dir;$env:Path"
      break
    }
  }
}

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw "Flutter SDK not found in PATH. Add flutter\bin to PATH and retry."
}

if (-not (Test-Path "windows\CMakeLists.txt")) {
  flutter create --platforms=windows .
}
if (Test-Path "test\widget_test.dart") {
  Remove-Item "test\widget_test.dart" -Force
}

New-Item -ItemType Directory -Force -Path "windows\runner\resources" | Out-Null
Copy-Item "assets\icons\app_icon.ico" -Destination "windows\runner\resources\app_icon.ico" -Force

flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build windows --release

$releaseDir = if (Test-Path "build\windows\x64\runner\Release") {
  (Resolve-Path "build\windows\x64\runner\Release").Path
} else {
  (Resolve-Path "build\windows\runner\Release").Path
}

foreach ($dll in @("msvcp140.dll", "vcruntime140.dll", "vcruntime140_1.dll")) {
  $src = Join-Path "C:\Windows\System32" $dll
  if (Test-Path $src) {
    Copy-Item $src -Destination $releaseDir -Force
  }
}

New-Item -ItemType Directory -Force -Path "dist" | Out-Null
Compress-Archive -Path "$releaseDir\*" -DestinationPath "dist\CashExpense-Windows-v1.5-Portable.zip" -Force

$iscc = "C:\Program Files (x86)\Inno Setup 6\ISCC.exe"
if (Test-Path $iscc) {
  & $iscc "/DBuildDir=$releaseDir" "installer\setup.iss"
}

Write-Host "Build completed. Output saved in .\dist\"
