@echo off
setlocal EnableExtensions
chcp 65001 >nul
title GraphicArts intro - render
cd /d "%~dp0"
if not exist "src\render.js" goto notextracted
set "RARGS=%*"
if "%RARGS%"=="" set "RARGS=all"

echo.
echo   === GraphicArts intro ===
echo.
echo   [1/3] Node.js
node -e "process.exit(+process.versions.node.split('.')[0]>=18&&process.arch==='x64'?0:1)" >nul 2>nul
if not errorlevel 1 goto deps

set "NV=node-v22.12.0-win-x64"
set "PATH=%CD%\.node\%NV%;%PATH%"
if exist ".node\%NV%\node.exe" goto deps
echo         Not found - downloading a portable copy into this folder...
if not exist ".node" mkdir ".node"
curl.exe -L --fail --retry 3 -o ".node\node.zip" "https://nodejs.org/dist/v22.12.0/%NV%.zip"
if errorlevel 1 powershell -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol='Tls12'; Invoke-WebRequest 'https://nodejs.org/dist/v22.12.0/%NV%.zip' -OutFile '.node\node.zip'"
if not exist ".node\node.zip" goto nonet
echo         Unpacking...
tar.exe -xf ".node\node.zip" -C ".node" 2>nul
if not exist ".node\%NV%\node.exe" powershell -NoProfile -ExecutionPolicy Bypass -Command "Expand-Archive -Force '.node\node.zip' '.node'"
del ".node\node.zip" >nul 2>nul
if not exist ".node\%NV%\node.exe" goto nonet

:deps
echo   [2/3] Libraries (first run only, about 40 MB)
call npm install --no-audit --no-fund --loglevel=error
if errorlevel 1 goto nonet

echo   [3/3] Render
node src\render.js %RARGS%
if errorlevel 1 goto failed
if not defined GA_NOPAUSE start "" explorer.exe "%CD%\output"
if not defined GA_NOPAUSE pause
exit /b 0

:notextracted
echo.
echo   Please EXTRACT the whole ZIP to a normal folder first, then run this file again.
goto stop
:nonet
echo.
echo   Download failed. Check the internet connection / antivirus and run this file again.
goto stop
:failed
echo.
echo   Render failed. Please copy the text above and send it to the developer.
:stop
echo.
if not defined GA_NOPAUSE pause
exit /b 1
