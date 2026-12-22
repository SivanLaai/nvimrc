@echo off
setlocal
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0install.ps1" %*
set "code=%errorlevel%"
if not "%code%"=="0" echo Installation failed. See the message above.
pause
exit /b %code%
