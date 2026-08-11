@echo off
setlocal

REM Relaunch this installer as Administrator so double-click works from Explorer.
net session >nul 2>&1
if not "%errorlevel%"=="0" (
  powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%ComSpec%' -ArgumentList '/c cd /d ""%~dp0"" ^&^& ""%~f0""' -Verb RunAs"
  exit /b
)

cd /d "%~dp0"
echo [BandianPreviewHandler] Starting one-click install...
echo [BandianPreviewHandler] This window will stay open so you can review any build or installer errors.
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0installer\register-preview-handler.ps1" -InstallDependencies -BuildFromSource
set "exit_code=%errorlevel%"

echo.
if "%exit_code%"=="0" (
  echo [BandianPreviewHandler] Install completed.
) else (
  echo [BandianPreviewHandler] Install failed with exit code %exit_code%.
)

pause
exit /b %exit_code%
