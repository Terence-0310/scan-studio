@echo off
REM ===========================================================================
REM  tools\_pick_device.bat - chọn thiết bị Android để chạy/cài app.
REM  - Có thiết bị/emulator đang chạy: dùng luôn (nhiều cái thì cho chọn).
REM  - Chưa có: liệt kê AVD có sẵn để chọn và khởi động.
REM  KHÔNG tạo mới, sửa hay xoá AVD nào.
REM  Kết quả: biến DEVICE (serial adb, vd. emulator-5554)
REM ===========================================================================
setlocal EnableDelayedExpansion
set "DEVICE="
if not defined ADB (
  echo [LỖI] Không tìm thấy adb.exe. Hãy cài Android SDK Platform-Tools
  echo        hoặc đặt biến ANDROID_HOME trỏ tới thư mục Android SDK.
  endlocal & exit /b 1
)
"%ADB%" start-server >nul 2>&1

:list
set /a N=0
for /f "skip=1 tokens=1,2" %%A in ('call "%ADB%" devices') do (
  if "%%B"=="device" (
    set /a N+=1
    set "DEV!N!=%%A"
  )
)
if !N! GEQ 1 goto choose_device

REM ---- Không có thiết bị: khởi động AVD có sẵn ------------------------------
if not defined EMULATOR (
  echo [LỖI] Không có thiết bị nào đang kết nối và không tìm thấy emulator.exe.
  echo        Cắm điện thoại ^(bật USB debugging^) hoặc cài Android Emulator.
  endlocal & exit /b 1
)
set /a M=0
for /f "delims=" %%A in ('call "%EMULATOR%" -list-avds 2^>nul') do (
  set /a M+=1
  set "AVD!M!=%%A"
)
if !M! EQU 0 (
  echo [LỖI] Chưa có máy ảo Android ^(AVD^) nào.
  echo        Mở Android Studio ^> Device Manager để tạo 1 máy ảo, rồi chạy lại.
  endlocal & exit /b 1
)
set "AVD=!AVD1!"
if !M! GTR 1 (
  echo Các máy ảo có sẵn:
  for /l %%i in (1,1,!M!) do echo   %%i. !AVD%%i!
  set /p "SEL=Chọn số máy ảo [1]: "
  if not defined SEL set "SEL=1"
  for %%s in (!SEL!) do set "AVD=!AVD%%s!"
)
if not defined AVD (
  echo [LỖI] Lựa chọn không hợp lệ.
  endlocal & exit /b 1
)
echo Đang khởi động máy ảo "!AVD!" ...
start "Android Emulator" "%EMULATOR%" -avd "!AVD!"
"%ADB%" wait-for-device
set /a T=0
:waitboot
set "BOOT="
for /f %%i in ('call "%ADB%" shell getprop sys.boot_completed 2^>nul') do set "BOOT=%%i"
if "!BOOT!"=="1" goto list
set /a T+=2
if !T! GEQ 240 (
  echo [LỖI] Máy ảo khởi động quá 4 phút. Hãy kiểm tra cửa sổ emulator.
  endlocal & exit /b 1
)
REM ping thay cho timeout: timeout lỗi khi cửa sổ không có bàn phím (bị chuyển hướng đầu vào)
ping -n 3 127.0.0.1 >nul
goto waitboot

:choose_device
set "DEVICE=!DEV1!"
if !N! GTR 1 (
  echo Có nhiều thiết bị đang kết nối:
  for /l %%i in (1,1,!N!) do echo   %%i. !DEV%%i!
  set /p "SEL=Chọn số thiết bị [1]: "
  if not defined SEL set "SEL=1"
  for %%s in (!SEL!) do set "DEVICE=!DEV%%s!"
)
if not defined DEVICE (
  echo [LỖI] Lựa chọn không hợp lệ.
  endlocal & exit /b 1
)
echo Thiết bị: !DEVICE!
endlocal & set "DEVICE=%DEVICE%"
exit /b 0
