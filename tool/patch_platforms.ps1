$ErrorActionPreference = 'Stop'

$manifest = 'android\app\src\main\AndroidManifest.xml'
if (Test-Path $manifest) {
  $t = [IO.File]::ReadAllText($manifest)
  $t = $t -replace 'android:label="[^"]*"', 'android:label="AlcreoVault"'
  if ($t -notmatch 'android\.permission\.INTERNET') {
    $t = $t -replace '<application', '<uses-permission android:name="android.permission.INTERNET"/>' + "`r`n    <application"
  }
  [IO.File]::WriteAllText($manifest, $t, (New-Object Text.UTF8Encoding $false))
}

$index = 'web\index.html'
if (Test-Path $index) {
  $t = [IO.File]::ReadAllText($index)
  $t = $t -replace '<title>[^<]*</title>', '<title>AlcreoVault</title>'
  $t = $t -replace '(<meta name="apple-mobile-web-app-title" content=")[^"]*(")', '${1}AlcreoVault${2}'
  [IO.File]::WriteAllText($index, $t, (New-Object Text.UTF8Encoding $false))
}
