@echo off
REM Cai nhanh file APK da build san len emulator/dien thoai dang ket noi
adb install -r -g "%~dp0ScanStudio.apk" && adb shell am start -n com.hutech.scan_studio/.MainActivity
