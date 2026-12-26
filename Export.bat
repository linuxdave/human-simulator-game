@echo off
rem Makes the game for 64-bit Windows, which needs no Godot, out of this folder. It ends up in the folder "build". Nothing is sent anywhere.
rem It needs Godot 4.8 and its export templates (in Godot: Editor > Manage Export Templates > Download and Install).
setlocal
cd /d "%~dp0"
call tools\find_godot.bat
if not defined GODOT_FOUND goto missing
set "version="
for /f "tokens=2 delims==" %%V in ('findstr /b "config/version" project.godot') do set "version=%%~V"
set "name=The Human Simulator %version% for Windows"
if not exist build mkdir build
type nul> build\.gdignore
echo Making %name%. This takes a few minutes.
if exist "build\%name%" rmdir /s /q "build\%name%"
mkdir "build\%name%"
if not exist ".godot\ready-%version%" "%GODOT_TALKS%" --headless --path . --import
echo ready> ".godot\ready-%version%"
"%GODOT_TALKS%" --headless --path . --export-release "Windows (64-bit)" "%CD%\build\%name%\Human Simulator.exe"
if not exist "build\%name%\Human Simulator.exe" goto failed
if not exist "build\%name%\Human Simulator.pck" goto failed
copy /y ATTRIBUTION.md "build\%name%\Who made what.txt" >nul
xcopy /e /i /q /y licenses "build\%name%\licenses" >nul
if exist "build\%name%\licenses\.gdignore" del "build\%name%\licenses\.gdignore"
copy /y "tools\export\Check for flicker.bat" "build\%name%\Check for flicker.bat" >nul
> "build\%name%\Read me first.txt" echo THE HUMAN SIMULATOR %version%, for Windows (64-bit)
>> "build\%name%\Read me first.txt" type "tools\export\read_me_windows.txt"
echo.
echo Done:  build\%name%
echo Start "Human Simulator.exe" in there. To pass it on, right-click the folder, Send to, Compressed folder.
echo.
pause
exit /b 0

:failed
echo.
echo That did not work. If it says above that templates are missing: in Godot, Editor, Manage Export Templates, Download and Install.
pause
exit /b 1

:missing
echo Godot 4.8 was not found. Start Play.bat, it says what to do.
pause
exit /b 1
