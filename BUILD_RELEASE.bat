@echo off
chcp 65001 >nul
setlocal
title Scan Studio - Build bản Release
REM ===========================================================================
REM  Kiểm tra chất lượng rồi build APK release:
REM    1) flutter pub get   2) flutter analyze   3) flutter test
REM    4) flutter build apk --release
REM  Bước nào lỗi thì dừng ngay, KHÔNG tạo APK từ mã đang lỗi.
REM  APK được chép ra thư mục gốc repo với tên ScanStudio.apk.
REM ===========================================================================
set "RC=0"
call "%~dp0tools\_env.bat" || (set "RC=1" & goto end)
where flutter >nul 2>&1 || (
  echo [LỖI] Không tìm thấy lệnh "flutter". Hãy cài Flutter SDK và thêm
  echo        thư mục flutter\bin vào biến PATH, sau đó mở lại cửa sổ này.
  set "RC=1" & goto end
)
pushd "%WORK%\scan_studio"
echo [1/4] flutter pub get
call flutter pub get || (echo [LỖI] Tải thư viện thất bại. & set "RC=1" & popd & goto end)
echo [2/4] flutter analyze
call flutter analyze || (echo [LỖI] Phân tích mã còn lỗi - sửa trước khi build. & set "RC=1" & popd & goto end)
echo [3/4] flutter test
call flutter test || (echo [LỖI] Có test thất bại - không build release. & set "RC=1" & popd & goto end)
echo [4/4] flutter build apk --release
call flutter build apk --release || (echo [LỖI] Build APK thất bại. & set "RC=1" & popd & goto end)
popd
set "OUT=%WORK%\scan_studio\build\app\outputs\flutter-apk\app-release.apk"
if not exist "%OUT%" (echo [LỖI] Không thấy file APK sau khi build. & set "RC=1" & goto end)
if exist "%WORK%\ScanStudio.apk" echo Ghi đè ScanStudio.apk cũ bằng bản vừa build.
copy /y "%OUT%" "%WORK%\ScanStudio.apk" >nul || (echo [LỖI] Không chép được APK ^(file đang mở?^). & set "RC=1" & goto end)
for %%F in ("%WORK%\ScanStudio.apk") do echo [OK] ScanStudio.apk - %%~zF byte
echo SHA-256:
certutil -hashfile "%WORK%\ScanStudio.apk" SHA256 | findstr /v ":"
echo Lưu ý: APK ký bằng khoá debug - dùng để demo/cài thử, không đưa lên Google Play.
goto end

:end
if "%MAPPED_BY_US%"=="1" subst %WORK% /d >nul 2>&1
echo.
pause
exit /b %RC%
