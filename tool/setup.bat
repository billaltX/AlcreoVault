@echo off
REM First run: generates the Android / Web / Windows folders, then applies the name, icons and internet permission.
cd /d "%~dp0\.."
if not exist windows call flutter create --platforms=android,web,windows --org com.alcreoteco --project-name alcreovault .
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0patch_platforms.ps1"
call flutter pub get
call dart run flutter_launcher_icons
echo Ready. Run:  flutter run -d windows --dart-define-from-file=env.json
