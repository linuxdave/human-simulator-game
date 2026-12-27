@echo off
rem The music tests of the QA build, one after the other, on this computer. tests\qa_export.sh puts this file beside the build.
rem It takes about twenty minutes. Nothing else should be running, and nobody should touch keyboard or mouse meanwhile.
rem Reports, logs and excerpts to listen to go into the folder "results" beside this file. Nothing is installed and nothing is sent anywhere.
rem   "Run the music tests.cmd"          everything
rem   "Run the music tests.cmd" long     only one of the five that play in a window: long seam split rest fallback
setlocal
cd /d "%~dp0"
set "GAME=%~dp0Human Simulator QA.exe"
set "OUT=%~dp0results"
set "ASK=--test-save --qa adaptive_music_live --part"
if not exist "%GAME%" echo There is no "%GAME%" & pause & exit /b 2
if not exist "%OUT%" mkdir "%OUT%"
set "SCENES=long seam split rest fallback"
if not "%~1"=="" set "SCENES=%~1"

rem as players have it: in a window as large as the screen, through the loudspeakers, to be listened to
for %%S in (%SCENES%) do echo hear %%S & start "" /wait "%GAME%" --log-file "%OUT%\hear_%%S.log" -- %ASK% hear --scene %%S --aloud --out "%OUT%"
if not "%~1"=="" goto results

rem without a window, but with the real driver. These need a loudspeaker that runs at 48000 Hz (Settings, System, Sound, Properties, Format)
for %%S in (ship heli drains belly pair) do echo hear %%S & start "" /wait "%GAME%" --headless --audio-driver WASAPI --log-file "%OUT%\hear_%%S.log" -- %ASK% hear --scene %%S --out "%OUT%"

rem without a window and without a loudspeaker, faster than it sounds
for %%P in (sound play below pair) do echo %%P & start "" /wait "%GAME%" --headless --fixed-fps 60 --log-file "%OUT%\%%P.log" -- %ASK% %%P --out "%OUT%"

:results
echo.
findstr /b /c:"ADAPTIVE_MUSIC" /c:"FAIL" "%OUT%\*.log"
if "%~1"=="" pause
