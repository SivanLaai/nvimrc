@echo off
setlocal DisableDelayedExpansion
rem Run install.cmd -Msys2Only to configure MSYS2 and Windows Git separately.
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0install.ps1" %*
set "code=%errorlevel%"
if not "%code%"=="0" echo Installation failed. See the message above.
if "%~1"=="" pause
exit /b %code%
