@echo off
chcp 65001 >nul
setlocal
title Scan Studio - Kiểm tra môi trường
REM ===========================================================================
REM  Kiểm tra máy đã đủ công cụ để build/chạy Scan Studio chưa.
REM  Chỉ ĐỌC thông tin, không cài đặt hay sửa gì. Mục nào không kiểm tra
REM  được sẽ ghi rõ [THIẾU] hoặc [CẢNH BÁO], không bao giờ ghi [OK] bừa.
REM ===========================================================================
set "RC=0"
set "MISSING=0"
echo ===================== KIỂM TRA MÔI TRƯỜNG =====================
call "%~dp0tools\_env.bat" || (set "RC=1" & goto end)
echo Thư mục repo : "%ROOT%"
echo Ổ ảo dùng để build: %WORK%
echo.

where flutter >nul 2>&1 && (
  for /f "tokens=1,2" %%A in ('flutter --version 2^>nul ^| findstr /b "Flutter"') do echo [OK]       Flutter %%B
) || (echo [THIẾU]    Flutter SDK chưa có trong PATH & set "MISSING=1")

where dart >nul 2>&1 && (
  for /f "tokens=4" %%A in ('dart --version 2^>^&1') do echo [OK]       Dart %%A
) || (echo [CẢNH BÁO] Lệnh dart chưa có trong PATH ^(thường đi kèm Flutter^))

where java >nul 2>&1 && (
  for /f "tokens=3" %%A in ('java -version 2^>^&1 ^| findstr /i "version"') do echo [OK]       Java %%~A ^(cần JDK 17 trở lên^)
) || (echo [CẢNH BÁO] Không thấy java trong PATH - Gradle sẽ dùng JDK của Android Studio nếu có)

if defined SDK (echo [OK]       Android SDK: "%SDK%") else (echo [THIẾU]    Android SDK - đặt biến ANDROID_HOME & set "MISSING=1")
if defined ADB (echo [OK]       adb) else (echo [THIẾU]    adb ^(Android SDK Platform-Tools^) & set "MISSING=1")
if defined EMULATOR (echo [OK]       Android Emulator) else (echo [CẢNH BÁO] Chưa cài Android Emulator - vẫn chạy được trên điện thoại thật)

if defined EMULATOR (
  echo.
  echo Máy ảo ^(AVD^) có sẵn:
  set "HASAVD=0"
  for /f "delims=" %%A in ('call "%EMULATOR%" -list-avds 2^>nul') do (echo   - %%A & set "HASAVD=1")
  call :noavd
)
if defined ADB (
  echo.
  echo Thiết bị đang kết nối:
  set "HASDEV=0"
  for /f "skip=1 tokens=1,2" %%A in ('call "%ADB%" devices') do (echo   - %%A ^(%%B^) & set "HASDEV=1")
  call :nodev
)
echo.
if exist "%WORK%\scan_studio\pubspec.yaml" (echo [OK]       Mã nguồn app: scan_studio\) else (echo [THIẾU]    Không thấy scan_studio\pubspec.yaml & set "MISSING=1")
if exist "%WORK%\simple_scanner_web\pubspec.yaml" (echo [OK]       Bản web: simple_scanner_web\) else (echo [CẢNH BÁO] Không thấy simple_scanner_web\)
if exist "%WORK%\ScanStudio.apk" (echo [OK]       Có sẵn ScanStudio.apk ^(dùng CAI_APK_NHANH.bat^)) else (echo [CẢNH BÁO] Chưa có ScanStudio.apk - chạy BUILD_RELEASE.bat để tạo)
echo.
if "%MISSING%"=="1" (
  echo KẾT LUẬN: còn thiếu công cụ bắt buộc ^(dòng [THIẾU]^). Cài bổ sung rồi chạy lại.
  set "RC=1"
) else (
  echo KẾT LUẬN: đủ công cụ bắt buộc. Có thể chạy CHAY_APP_ANDROID.bat.
  echo Muốn kiểm tra chi tiết hơn: chạy "flutter doctor -v".
)
goto end

:noavd
if "%HASAVD%"=="0" echo   ^(chưa có - tạo trong Android Studio ^> Device Manager^)
exit /b 0
:nodev
if "%HASDEV%"=="0" echo   ^(không có^)
exit /b 0

:end
if "%MAPPED_BY_US%"=="1" subst %WORK% /d >nul 2>&1
echo.
pause
exit /b %RC%
