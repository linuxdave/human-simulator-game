@echo off
rem Starts The Human Simulator without the Godot editor. It only looks for Godot 4.8 and runs it with this folder.
rem   Play.bat            plays
rem   Play.bat check      looks for flicker, frame by frame, and compares 0.15.0 with this version (about five minutes)
rem   Play.bat speed      measures how fast it runs in twenty-four places (about two minutes)
rem If Godot is in an unusual place, say where first:   set GODOT=D:\Tools\Godot_v4.8-stable_win64.exe
setlocal
cd /d "%~dp0"
call tools\find_godot.bat
if not defined GODOT_FOUND goto missing
set "version="
for /f "tokens=2 delims==" %%V in ('findstr /b "config/version" project.godot') do set "version=%%~V"
if not exist ".godot\ready-%version%" call :prepare
if /i "%~1"=="check" goto check
if /i "%~1"=="speed" goto speed
start "" "%GODOT_FOUND%" --path . %*
exit /b 0

:prepare
echo The first time, Godot gets all pictures and models ready. That takes a few minutes. Please wait.
"%GODOT_TALKS%" --headless --path . --import
if not exist ".godot" mkdir ".godot"
echo ready> ".godot\ready-%version%"
exit /b 0

:check
echo.
echo   This looks for white flicker and takes about five minutes. Esc stops it.
echo   Parts of it are drawn the way 0.15.0 did, for comparison, and FLASH WHITE on purpose.
echo   Not for children, or for anybody who does not take flashing light well.
echo.
pause
"%GODOT_TALKS%" --fullscreen --path . -- --flicker-check --test-save %2 %3 %4 %5 %6 %7 %8 %9
echo.
pause
exit /b 0

:speed
"%GODOT_TALKS%" --path . res://tests/speed.tscn -- --test-save %2 %3 %4 %5 %6 %7 %8 %9
echo.
pause
exit /b 0

:missing
echo Godot 4.8 was not found.
echo Download "Godot Engine - Windows" 4.8 from godotengine.org, unzip it into your Downloads folder, and start this file again.
echo If you have it somewhere else, open a command prompt here and type:
echo   set GODOT=D:\where\it\is\Godot_v4.8-stable_win64.exe
echo   Play.bat
echo.
pause
exit /b 1
