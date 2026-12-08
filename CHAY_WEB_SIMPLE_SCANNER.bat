@echo off
chcp 65001 >nul
setlocal
title Scan Studio - Simple Barcode Scanner (Web)
REM ===========================================================================
REM  Bản Web của chủ đề 2 (simple_barcode_scanner) - dùng webcam của laptop.
REM  Mở trên Chrome tại http://localhost:8765
REM ===========================================================================
set "RC=0"
call "%~dp0tools\_env.bat" || (set "RC=1" & goto end)
where flutter >nul 2>&1 || (
  echo [LỖI] Không tìm thấy lệnh "flutter". Hãy cài Flutter SDK và thêm
  echo        thư mục flutter\bin vào biến PATH, sau đó mở lại cửa sổ này.
  set "RC=1" & goto end
)
if not exist "%WORK%\simple_scanner_web\pubspec.yaml" (
  echo [LỖI] Không thấy thư mục simple_scanner_web trong repo.
  set "RC=1" & goto end
)
pushd "%WORK%\simple_scanner_web"
call flutter devices | findstr /i "chrome" >nul || (
  echo [LỖI] Flutter không thấy Google Chrome. Hãy cài Chrome hoặc đặt biến
  echo        CHROME_EXECUTABLE trỏ tới chrome.exe.
  set "RC=1" & popd & goto end
)
call flutter pub get || (echo [LỖI] Tải thư viện thất bại - kiểm tra mạng. & set "RC=1" & popd & goto end)
echo Đang chạy trên Chrome: http://localhost:8765  ^(nhấn q để thoát^)
echo Lưu ý: khi trình duyệt hỏi quyền Camera, hãy chọn Cho phép.
call flutter run -d chrome --web-port 8765
set "RC=%ERRORLEVEL%"
popd
goto end

:end
if "%MAPPED_BY_US%"=="1" subst %WORK% /d >nul 2>&1
echo.
pause
exit /b %RC%
