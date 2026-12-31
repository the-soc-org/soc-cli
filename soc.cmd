@echo off
rem SoC CLI launcher for cmd.exe and PowerShell.
rem Runs the bash script "soc" (next to this file) with Git Bash.
setlocal

rem 1) Path remembered by the installer (or set by you: bash.exe or the Git folder)
if defined SOC_BASH if exist "%SOC_BASH%\bin\bash.exe" set "SOC_BASH=%SOC_BASH%\bin\bash.exe"
if defined SOC_BASH if not exist "%SOC_BASH%" set "SOC_BASH="

rem 2) Quick guess: Git Bash next to git.exe found in PATH
for /f "delims=" %%G in ('where git.exe 2^>nul') do if not defined SOC_BASH if exist "%%~dpG..\bin\bash.exe" set "SOC_BASH=%%~dpG..\bin\bash.exe"

rem 3) Full search: registry, file associations, common and unusual folders
if not defined SOC_BASH for /f "delims=" %%B in ('powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0installer\find-bash.ps1" 2^>nul') do if not defined SOC_BASH set "SOC_BASH=%%B"

if not defined SOC_BASH (
    echo [soc] Git Bash not found. Install Git for Windows: https://gitforwindows.org/ 1>&2
    echo [soc] If it is installed in an unusual place, run installer\install.bat again. 1>&2
    exit /b 1
)

rem Bash needs forward slashes to resolve the script's own directory.
set "SOC_SCRIPT=%~dp0soc"
set "SOC_SCRIPT=%SOC_SCRIPT:\=/%"

"%SOC_BASH%" "%SOC_SCRIPT%" %*
exit /b %ERRORLEVEL%
