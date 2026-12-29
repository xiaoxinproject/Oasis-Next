# Oasis-Next 发布构建脚本（仅 arm64-v8a）
Write-Host "=== Oasis-Next arm64-v8a 发布构建 ===" -ForegroundColor Cyan

$pubspecContent = Get-Content "pubspec.yaml" -Raw
if ($pubspecContent -match 'version:\s+([0-9.]+)\+([0-9]+)') {
    $versionName = $matches[1]
    $versionCode = $matches[2]
    Write-Host "版本名称: $versionName" -ForegroundColor Green
    Write-Host "版本代码: $versionCode" -ForegroundColor Green
} else {
    Write-Host "无法解析版本号！" -ForegroundColor Red
    exit 1
}

flutter pub get
if ($LASTEXITCODE -ne 0) { exit 1 }

Write-Host "`n开始构建 arm64-v8a Release APK..." -ForegroundColor Cyan
flutter build apk --release --target-platform android-arm64

if ($LASTEXITCODE -eq 0) {
    $apk = "build\app\outputs\flutter-apk\app-release.apk"
    $dest = "build\app\outputs\flutter-apk\Oasis-Next_v${versionName}_arm64-v8a-release.apk"
    if (Test-Path $apk) {
        Copy-Item $apk $dest -Force
        $sizeMB = [math]::Round((Get-Item $dest).Length / 1MB, 2)
        Write-Host "`n=== 构建成功 ===" -ForegroundColor Green
        Write-Host "输出文件: $dest (${sizeMB} MB)" -ForegroundColor White
    }
} else {
    Write-Host "`n=== 构建失败 ===" -ForegroundColor Red
    exit 1
}
