@echo off
REM ===========================================================================
REM  tools\_env.bat - phần dùng chung cho các script .bat của Scan Studio.
REM  Được gọi bằng: call "%~dp0tools\_env.bat"
REM  Kết quả (biến môi trường):
REM    ROOT      thư mục repo (tự dò theo vị trí file, không cố định ổ đĩa)
REM    WORK      ổ ảo trỏ tới ROOT (vd. S:) - Gradle/CMake lỗi với đường dẫn
REM              có dấu tiếng Việt hoặc khoảng trắng nên phải build qua ổ ảo
REM    MAPPED_BY_US=1 nếu script này tự tạo ổ ảo (để gỡ khi kết thúc)
REM    SDK, ADB, EMULATOR  đường dẫn Android SDK
REM ===========================================================================
for %%I in ("%~dp0..") do set "ROOT=%%~fI"
set "WORK="
set "MAPPED_BY_US=0"

REM ---- 1. Tìm ổ ảo đã trỏ sẵn tới repo này (lần chạy trước) -----------------
for %%L in (S R Q P W X Y Z) do (
  if not defined WORK if exist "%%L:\CHECK_ENVIRONMENT.bat" if exist "%%L:\scan_studio\pubspec.yaml" set "WORK=%%L:"
)
REM ---- 2. Chưa có thì tạo ổ ảo mới bằng chữ cái còn trống ---------------------
if not defined WORK (
  for %%L in (S R Q P W X Y Z) do (
    if not defined WORK if not exist "%%L:\" (
      subst %%L: "%ROOT%" >nul 2>&1 && (set "WORK=%%L:" & set "MAPPED_BY_US=1")
    )
  )
)
if not defined WORK (
  echo [LỖI] Không tạo được ổ ảo ^(S:, R:, Q:...^) cho thư mục:
  echo        "%ROOT%"
  echo        Hãy gỡ bớt ổ ảo cũ bằng lệnh: subst X: /d
  exit /b 1
)

REM ---- 3. Tìm Android SDK ----------------------------------------------------
set "SDK="
if defined ANDROID_HOME if exist "%ANDROID_HOME%\platform-tools\adb.exe" set "SDK=%ANDROID_HOME%"
if not defined SDK if defined ANDROID_SDK_ROOT if exist "%ANDROID_SDK_ROOT%\platform-tools\adb.exe" set "SDK=%ANDROID_SDK_ROOT%"
if not defined SDK if exist "%ROOT%\scan_studio\android\local.properties" (
  for /f "usebackq tokens=1,* delims==" %%A in ("%ROOT%\scan_studio\android\local.properties") do (
    if "%%A"=="sdk.dir" set "SDK=%%B"
  )
)
if defined SDK set "SDK=%SDK:\\=\%"
if not defined SDK if exist "%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" set "SDK=%LOCALAPPDATA%\Android\Sdk"
set "ADB="
set "EMULATOR="
if defined SDK (
  if exist "%SDK%\platform-tools\adb.exe" set "ADB=%SDK%\platform-tools\adb.exe"
  if exist "%SDK%\emulator\emulator.exe" set "EMULATOR=%SDK%\emulator\emulator.exe"
)
exit /b 0
