@echo off
setlocal DisableDelayedExpansion
rem Optional standalone modes: install.cmd -WezTermOnly or install.cmd -Msys2Only
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0install.ps1" %*
set "code=%errorlevel%"
if not "%code%"=="0" echo Installation failed. See the message above.
if "%~1"=="" pause
exit /b %code%
