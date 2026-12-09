@echo off
chcp 65001 >nul
setlocal
title Scan Studio - Chạy app trên Android
REM ===========================================================================
REM  Build bản debug và chạy Scan Studio trên emulator/điện thoại Android.
REM  Tự dò thư mục repo, tự tạo ổ ảo (đường dẫn có dấu/khoảng trắng),
REM  tự chọn thiết bị hoặc khởi động máy ảo có sẵn.
REM ===========================================================================
set "RC=0"
call "%~dp0tools\_env.bat" || (set "RC=1" & goto end)
where flutter >nul 2>&1 || (
  echo [LỖI] Không tìm thấy lệnh "flutter". Hãy cài Flutter SDK và thêm
  echo        thư mục flutter\bin vào biến PATH, sau đó mở lại cửa sổ này.
  set "RC=1" & goto end
)
echo [1/3] Chọn thiết bị...
call "%~dp0tools\_pick_device.bat" || (set "RC=1" & goto end)
echo [2/3] Tải thư viện ^(flutter pub get^)...
pushd "%WORK%\scan_studio"
call flutter pub get || (echo [LỖI] Tải thư viện thất bại - kiểm tra mạng. & set "RC=1" & popd & goto end)
REM Máy ảo bật nhanh (Quick Boot) khôi phục cả app bản cũ đang mở dở.
REM Đóng nó lại để trong lúc build không nhầm bản cũ là bản mới.
"%ADB%" -s %DEVICE% shell am force-stop com.hutech.scan_studio >nul 2>&1
echo [3/3] Build và cài bản mới nhất ^(khoảng 1-3 phút^)...
echo       App sẽ TỰ MỞ khi build xong - đừng mở app bằng tay trước lúc đó,
echo       vì trên máy có thể vẫn còn bản cũ.
echo       Trong lúc chạy: nhấn r = hot reload, R = hot restart, q = thoát.
call flutter run -d %DEVICE%
set "RC=%ERRORLEVEL%"
popd
if not "%RC%"=="0" echo [LỖI] flutter run kết thúc với mã lỗi %RC%. Xem log phía trên.
goto end

:end
if "%MAPPED_BY_US%"=="1" subst %WORK% /d >nul 2>&1
echo.
pause
exit /b %RC%
