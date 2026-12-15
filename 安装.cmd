@echo off
setlocal
set "HERE=%~dp0"
if not exist "%HERE%WorkBuddy-Setup-v1.0.4.exe" (
  echo Setup file not found in this folder.
  pause
  exit /b 1
)
echo Installing WorkBuddy, please wait...
start /wait "" "%HERE%WorkBuddy-Setup-v1.0.4.exe" /S
timeout /t 3 >nul
if exist "%LocalAppData%\工作搭子\启动工作搭子.vbs" (
  start "" "%LocalAppData%\工作搭子\启动工作搭子.vbs"
  echo Installed and started.
) else (
  echo Installation finished. Check the desktop shortcut.
)
timeout /t 2 >nul