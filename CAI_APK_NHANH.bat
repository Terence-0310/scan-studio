@echo off
chcp 65001 >nul
setlocal
title Scan Studio - Cài nhanh APK
REM ===========================================================================
REM  Cài file ScanStudio.apk (đã build sẵn) lên thiết bị rồi mở app.
REM  Không cần Flutter, chỉ cần adb. Quyền camera/micro KHÔNG được cấp sẵn:
REM  app sẽ tự hỏi khi cần, đúng như trải nghiệm người dùng thật.
REM ===========================================================================
set "RC=0"
call "%~dp0tools\_env.bat" || (set "RC=1" & goto end)
if not exist "%WORK%\ScanStudio.apk" (
  echo [LỖI] Không thấy file ScanStudio.apk trong thư mục:
  echo        "%ROOT%"
  echo        Hãy chạy BUILD_RELEASE.bat để build, hoặc tải APK ở mục Releases.
  set "RC=1" & goto end
)
call "%~dp0tools\_pick_device.bat" || (set "RC=1" & goto end)
echo Đang cài ScanStudio.apk lên %DEVICE% ...
"%ADB%" -s %DEVICE% install -r "%WORK%\ScanStudio.apk"
if errorlevel 1 (
  echo [LỖI] Cài đặt thất bại. Nếu báo INSTALL_FAILED_UPDATE_INCOMPATIBLE,
  echo        hãy gỡ bản cũ ^(khác chữ ký^) trên máy rồi chạy lại.
  set "RC=1" & goto end
)
"%ADB%" -s %DEVICE% shell am start -n com.hutech.scan_studio/.MainActivity >nul
echo [OK] Đã cài và mở Scan Studio.
goto end

:end
if "%MAPPED_BY_US%"=="1" subst %WORK% /d >nul 2>&1
echo.
pause
exit /b %RC%
