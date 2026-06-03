@echo off
setlocal

REM Relaunch this uninstaller as Administrator so double-click works from Explorer.
net session >nul 2>&1
if not "%errorlevel%"=="0" (
  powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%ComSpec%' -ArgumentList '/c cd /d ""%~dp0"" ^&^& ""%~f0""' -Verb RunAs"
  exit /b
)

cd /d "%~dp0"
echo [BandianPreviewHandler] Starting uninstall...
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0installer\register-preview-handler.ps1" -Unregister
set "exit_code=%errorlevel%"

echo.
if "%exit_code%"=="0" (
  echo [BandianPreviewHandler] Uninstall completed.
) else (
  echo [BandianPreviewHandler] Uninstall failed with exit code %exit_code%.
)

pause
exit /b %exit_code%
