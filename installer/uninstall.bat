@echo off
rem Double-click to uninstall SoC CLI: removes the "soc" command from PATH.
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0windows.ps1" uninstall
set "SOC_RC=%ERRORLEVEL%"
echo.
if not "%SOC_RC%"=="0" echo Uninstallation failed.
pause
exit /b %SOC_RC%
