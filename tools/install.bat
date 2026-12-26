@echo off
rem Puts the Gemcow mods from this repo into the game. Double-click it, then restart the game.
rem
rem Scripts, words and pictures are made to match the repo, so old files are removed. Your presets,
rem reservations and other saved things stay. Your settings stay too, unless you say yes to
rem resetting them. Only mods with an enabled.txt are installed.
setlocal

rem Change this if the game moves.
set "MODS=D:\Steam\steamapps\common\Abyssal Lapidary\GCMC\Binaries\Win64\ue4ss\Mods"
set "REPO=%~dp0.."
set "FAILED="
set "RESET="

if not exist "%MODS%\" goto :NoGame

echo Answer yes after a mod's settings have changed, or if you want the normal settings back.
choice /c YN /t 15 /d N /m "Reset the mods' settings"
if errorlevel 1 if not errorlevel 2 set "RESET=1"
echo.

for /d %%M in ("%REPO%\src\Gemcow*") do if exist "%%M\enabled.txt" call :Install "%%M"
call :Install "%REPO%\tools\GemcowDebug"

echo.
if defined FAILED goto :Failed
echo Done. Restart the game to use them.
pause
exit /b 0

:NoGame
echo The game's Mods folder wasn't found here:
echo %MODS%
echo If the game has moved, change MODS near the top of install.bat.
pause
exit /b 1

:Failed
echo Something didn't copy. Close the game and try again.
pause
exit /b 1

:Install
set "NAME=%~nx1"
set "FROM=%~1"
set "TO=%MODS%\%~nx1"
call :Match Scripts
call :Match Localization
call :Match Assets
rem Presets are only added to, so yours stay.
if exist "%FROM%\Presets\" robocopy "%FROM%\Presets" "%TO%\Presets" /R:2 /W:1 >nul
if errorlevel 8 set "FAILED=1"
robocopy "%FROM%" "%TO%" /XF config.lua /R:2 /W:1 >nul
if errorlevel 8 set "FAILED=1"
if not exist "%FROM%\config.lua" goto :Installed
if not defined RESET if exist "%TO%\config.lua" goto :Installed
copy /y "%FROM%\config.lua" "%TO%\config.lua" >nul
if errorlevel 1 set "FAILED=1"
:Installed
echo   %NAME%
exit /b 0

rem Makes one of the mod's folders the same as the repo's.
:Match
if not exist "%FROM%\%~1\" exit /b 0
robocopy "%FROM%\%~1" "%TO%\%~1" /MIR /R:2 /W:1 >nul
if errorlevel 8 set "FAILED=1"
exit /b 0
