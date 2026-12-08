@echo off
chcp 65001 >nul
REM ==== Chay app Scan Studio tren emulator (webcam laptop = camera sau) ====
REM Duong dan co dau tieng Viet lam Gradle loi -> map thu muc sang o S:
if not exist S:\scan_studio subst S: "%~dp0."
echo [1/2] Khoi dong emulator HUTECH_Pixel_API36 (neu chua chay)...
adb devices | findstr /R "emulator-[0-9]*.*device" >nul || start "" "%ANDROID_HOME%\emulator\emulator.exe" -avd HUTECH_Pixel_API36
adb wait-for-device
:waitboot
for /f %%i in ('adb shell getprop sys.boot_completed') do set BOOT=%%i
if not "%BOOT%"=="1" (timeout /t 2 >nul & goto waitboot)
echo [2/2] Build va chay app...
cd /d S:\scan_studio
flutter run
