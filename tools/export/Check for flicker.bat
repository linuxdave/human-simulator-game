@echo off
rem Looks for white flicker on this computer and compares how 0.15.0 drew the picture with how this version draws it.
cd /d "%~dp0"
echo.
echo   THE HUMAN SIMULATOR: CHECK FOR FLICKER
echo.
echo   The game opens by itself, shows the title picture and five other scenes, and measures every single frame
echo   on the graphics card. It takes about five minutes. Please leave mouse and keyboard alone. Esc stops it.
echo.
echo   Parts of it are drawn the way 0.15.0 did, for comparison, and FLASH WHITE on purpose.
echo   Not for children, or for anybody who does not take flashing light well.
echo.
pause
start "" /wait "Human Simulator.exe" -- --flicker-check --test-save %*
if "%errorlevel%"=="0" (echo   This version is calm on this computer.) else (echo   Something flickered in this version too, or the check did not get to its end. Please send the report.)
echo   The report is in the folder that has just opened:
echo   %APPDATA%\HumanSimulatorNative\flicker check
echo.
pause
