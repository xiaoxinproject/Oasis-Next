@echo off
chcp 65001 >nul
echo ====================================
echo Oasis-Next v2.2.0 (arm64-v8a) 构建脚本
echo ====================================
echo.

echo [1/3] 获取依赖包...
call flutter pub get
if %errorlevel% neq 0 goto :error

echo.
echo [2/3] 静态检查...
call flutter analyze --no-fatal-infos
if %errorlevel% neq 0 goto :error

echo.
echo [3/3] 构建 arm64-v8a Release APK...
call flutter build apk --release --target-platform android-arm64
if %errorlevel% neq 0 goto :error

echo.
echo 构建完成: build\app\outputs\flutter-apk\app-release.apk
pause
exit /b 0

:error
echo.
echo 构建失败，请查看上方日志。
pause
exit /b 1
