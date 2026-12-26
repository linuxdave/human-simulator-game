@echo off
rem Looks for Godot 4.8 and puts where it is into GODOT_FOUND, and the one that prints into a window into GODOT_TALKS. Used by Play.bat and Export.bat.
set "GODOT_FOUND="
set "GODOT_TALKS="
if defined GODOT if exist "%GODOT%" set "GODOT_FOUND=%GODOT%"
if not defined GODOT_FOUND for /f "delims=" %%F in ('dir /b /a-d "Godot_v4.8*_win64.exe" 2^>nul') do set "GODOT_FOUND=%CD%\%%F"
if not defined GODOT_FOUND for /f "delims=" %%F in ('dir /b /a-d "..\Godot_v4.8*_win64.exe" 2^>nul') do set "GODOT_FOUND=%CD%\..\%%F"
if not defined GODOT_FOUND for /f "delims=" %%F in ('dir /b /s /a-d "%USERPROFILE%\Downloads\Godot_v4.8*_win64.exe" 2^>nul') do set "GODOT_FOUND=%%F"
if not defined GODOT_FOUND for /f "delims=" %%F in ('dir /b /s /a-d "%USERPROFILE%\Desktop\Godot_v4.8*_win64.exe" 2^>nul') do set "GODOT_FOUND=%%F"
if not defined GODOT_FOUND for /f "delims=" %%F in ('dir /b /s /a-d "%LOCALAPPDATA%\Programs\Godot_v4.8*_win64.exe" 2^>nul') do set "GODOT_FOUND=%%F"
if not defined GODOT_FOUND for /f "delims=" %%F in ('dir /b /s /a-d "%LOCALAPPDATA%\Microsoft\WinGet\Packages\Godot_v4.8*_win64.exe" 2^>nul') do set "GODOT_FOUND=%%F"
if not defined GODOT_FOUND for /f "delims=" %%F in ('dir /b /s /a-d "%ProgramFiles%\Godot\Godot_v4.8*_win64.exe" 2^>nul') do set "GODOT_FOUND=%%F"
if not defined GODOT_FOUND for /f "delims=" %%F in ('dir /b /s /a-d "C:\Godot\Godot_v4.8*_win64.exe" 2^>nul') do set "GODOT_FOUND=%%F"
if not defined GODOT_FOUND goto end
set "GODOT_TALKS=%GODOT_FOUND%"
for %%F in ("%GODOT_FOUND%") do if exist "%%~dpnF_console.exe" set "GODOT_TALKS=%%~dpnF_console.exe"
:end
