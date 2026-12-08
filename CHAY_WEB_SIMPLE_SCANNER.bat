@echo off
chcp 65001 >nul
REM ==== Ban Web cua De tai 2 (Simple Barcode Scanner) - dung webcam laptop ====
if not exist S:\simple_scanner_web subst S: "%~dp0."
cd /d S:\simple_scanner_web
flutter run -d chrome --web-port 8765
