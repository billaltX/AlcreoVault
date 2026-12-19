#!/usr/bin/env bash
# First run: generates the Android / Web / Windows folders, then applies the name, icons and internet permission.
set -e
cd "$(dirname "$0")/.."
[ -d android ] && [ -d web ] && [ -d windows ] || flutter create --platforms=android,web,windows --org com.alcreoteco --project-name alcreovault .
M=android/app/src/main/AndroidManifest.xml
sed -i.bak 's/android:label="[^"]*"/android:label="AlcreoVault"/' $M
grep -q 'android.permission.INTERNET' $M || sed -i.bak 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <application#' $M
rm -f $M.bak
sed -i.bak 's#<title>[^<]*</title>#<title>AlcreoVault</title>#' web/index.html && rm -f web/index.html.bak
flutter pub get
dart run flutter_launcher_icons
echo "✅ Ready. Run:  flutter run -d chrome --dart-define-from-file=env.json"
