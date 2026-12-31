@echo off
rem Double-click to install SoC CLI: makes the "soc" command available in new terminals.
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0windows.ps1" install
set "SOC_RC=%ERRORLEVEL%"
echo.
if not "%SOC_RC%"=="0" echo Installation failed.
pause
exit /b %SOC_RC%
