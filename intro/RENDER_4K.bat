@echo off
setlocal EnableExtensions
cd /d "%~dp0"
title GraphicArts Intro - Render
echo.
echo   ==========================================
echo      GraphicArts Intro  -  one click render
echo   ==========================================
echo.
if not exist "render.mjs" (
  echo   Please UNZIP the whole folder first, then run this file again.
  pause
  exit /b 1
)
set "NV=v22.16.0"
set "ND=.tools\node-%NV%-win-x64"
if exist "%ND%\node.exe" goto deps
echo   [1/3] Downloading Node.js portable, about 30 MB...
if not exist ".tools" mkdir ".tools"
set "ZIP=.tools\node.zip"
curl.exe -L --fail --retry 3 -o "%ZIP%" "https://nodejs.org/dist/%NV%/node-%NV%-win-x64.zip"
if errorlevel 1 curl.exe -L --fail --retry 3 -o "%ZIP%" "https://registry.npmmirror.com/-/binary/node/%NV%/node-%NV%-win-x64.zip"
if errorlevel 1 powershell -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol='Tls12'; $ProgressPreference='SilentlyContinue'; Invoke-WebRequest 'https://nodejs.org/dist/%NV%/node-%NV%-win-x64.zip' -OutFile '%ZIP%'"
if not exist "%ZIP%" goto neterr
echo         Unpacking...
tar.exe -xf "%ZIP%" -C ".tools" 2>nul
if not exist "%ND%\node.exe" powershell -NoProfile -ExecutionPolicy Bypass -Command "$ProgressPreference='SilentlyContinue'; Expand-Archive -Force '%ZIP%' '.tools'"
del "%ZIP%" 2>nul
if not exist "%ND%\node.exe" goto neterr
:deps
set "PATH=%~dp0%ND%;%PATH%"
if exist "node_modules\.ready" goto render
echo   [2/3] Downloading libraries: three.js, ffmpeg...
call "%ND%\npm.cmd" ci --no-audit --no-fund --loglevel=error
if errorlevel 1 call "%ND%\npm.cmd" ci --no-audit --no-fund --loglevel=error --registry=https://registry.npmmirror.com
if errorlevel 1 goto neterr
echo ok>"node_modules\.ready"
:render
echo   [3/3] Rendering 3840x2160, 60 fps...
"%ND%\node.exe" render.mjs --4k %*
if errorlevel 1 goto fail
start "" "OUTPUT"
pause
exit /b 0
:neterr
echo.
echo   DOWNLOAD ERROR. Check the internet connection or VPN and run this file again.
pause
exit /b 1
:fail
echo.
echo   RENDER ERROR. Send a screenshot of this window.
pause
exit /b 1
