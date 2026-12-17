# Builds the release APK of every club (or the ones named) and copies each to
# ..\pilot-apk\<club>-<version>.apk, e.g. owest-1.0.0-build11.apk.
# Run it from a normal shell (the desktop app's Terminal panel): from Claude's
# command tool Gradle can't reach its own daemon (root CLAUDE.md).
#   powershell -ExecutionPolicy Bypass -File tool\build_club_apks.ps1 [-Clubs owest,ryze] [-Install owest]
param(
  [string[]]$Clubs = @('owest', 'ryze', 'kode'),
  [string]$Install = ''   # a club whose APK goes onto the USB phone afterwards
)
$ErrorActionPreference = 'Stop'
$env:JAVA_HOME = 'C:\Users\JosephMarzouk\jdk17'
$env:Path = "C:\Users\JosephMarzouk\flutter\bin;$env:JAVA_HOME\bin;$env:Path"
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"

Set-Location (Split-Path $PSScriptRoot -Parent)
$line = (Select-String -Path pubspec.yaml -Pattern '^version:\s*(\S+)').Matches[0].Groups[1].Value
$name, $build = $line -split '\+'
$out = Join-Path (Split-Path (Get-Location) -Parent) 'pilot-apk'

foreach ($club in $Clubs) {
  $tenant = $club.ToUpper()
  Write-Host "=== $club ($line) ===" -ForegroundColor Cyan
  $started = Get-Date
  flutter build apk --release --flavor $club "--dart-define=TENANT_NAME=$tenant" --dart-define=ENVIRONMENT=prod
  if ($LASTEXITCODE -ne 0) { throw "build failed for $club" }
  $apk = "build\app\outputs\flutter-apk\app-$club-release.apk"
  # A piped build once looked fine while copying an old APK: refuse a stale file.
  if ((Get-Item $apk).LastWriteTime -lt $started) { throw "$apk is older than this build" }
  $dest = Join-Path $out "$club-$name-build$build.apk"
  Copy-Item $apk $dest -Force
  Write-Host "-> $dest" -ForegroundColor Green
}

if ($Install) {
  & $adb install -r (Join-Path $out "$Install-$name-build$build.apk")
}
Write-Host 'ALL DONE' -ForegroundColor Green
