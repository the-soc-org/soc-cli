@echo off
rem SoC CLI launcher for cmd.exe and PowerShell.
rem Runs the bash script "soc" (next to this file) with Git Bash.
setlocal

set "SOC_BASH="

rem 1) Git Bash next to git.exe found in PATH (e.g. C:\Program Files\Git\cmd\git.exe)
for /f "delims=" %%G in ('where git.exe 2^>nul') do if not defined SOC_BASH if exist "%%~dpG..\bin\bash.exe" set "SOC_BASH=%%~dpG..\bin\bash.exe"
for /f "delims=" %%G in ('where git.exe 2^>nul') do if not defined SOC_BASH if exist "%%~dpG..\..\bin\bash.exe" set "SOC_BASH=%%~dpG..\..\bin\bash.exe"

rem 2) Common install locations
if not defined SOC_BASH if exist "%ProgramFiles%\Git\bin\bash.exe" set "SOC_BASH=%ProgramFiles%\Git\bin\bash.exe"
if not defined SOC_BASH if exist "%ProgramFiles(x86)%\Git\bin\bash.exe" set "SOC_BASH=%ProgramFiles(x86)%\Git\bin\bash.exe"
if not defined SOC_BASH if exist "%LocalAppData%\Programs\Git\bin\bash.exe" set "SOC_BASH=%LocalAppData%\Programs\Git\bin\bash.exe"

rem 3) Registry lookup (slower, last resort)
if not defined SOC_BASH for /f "delims=" %%B in ('powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0installer\find-bash.ps1" 2^>nul') do if not defined SOC_BASH set "SOC_BASH=%%B"

if not defined SOC_BASH (
    echo [soc] Git Bash not found. Install Git for Windows: https://gitforwindows.org/ 1>&2
    exit /b 1
)

rem Bash needs forward slashes to resolve the script's own directory.
set "SOC_SCRIPT=%~dp0soc"
set "SOC_SCRIPT=%SOC_SCRIPT:\=/%"

"%SOC_BASH%" "%SOC_SCRIPT%" %*
exit /b %ERRORLEVEL%
