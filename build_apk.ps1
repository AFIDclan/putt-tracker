# Putt Tracker - Build APK
# Run this from the project root to build a sideloadable APK

$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
$env:JAVA_HOME = "${env:ProgramFiles}\Android\Android Studio\jbr"
$flutter = "$env:USERPROFILE\.puro\envs\stable\flutter\bin\flutter.bat"

Write-Host "Building Putt Tracker APK..." -ForegroundColor Cyan
& $flutter build apk --release

if ($LASTEXITCODE -eq 0) {
    $apk = "build\app\outputs\flutter-apk\app-release.apk"
    $size = (Get-Item $apk).Length / 1MB
    Write-Host ""
    Write-Host "✓ Build successful!" -ForegroundColor Green
    Write-Host "APK: $apk ($("{0:N1}" -f $size) MB)" -ForegroundColor Green
    Write-Host ""
    Write-Host "To install on your Pixel 7:" -ForegroundColor Yellow
    Write-Host "  1. Enable 'USB debugging' on your phone (Developer Options)"
    Write-Host "  2. Connect via USB and accept the prompt on your phone"
    Write-Host "  3. Run:  $env:ANDROID_HOME\platform-tools\adb.exe install -r $apk"
    Write-Host ""
    Write-Host "Or copy the APK to your phone and open it (requires 'Install from unknown sources')."
} else {
    Write-Host "✗ Build failed. See output above." -ForegroundColor Red
}
