@echo off
setlocal
cd /d "%~dp0"
if not defined GODOT set "GODOT=%USERPROFILE%\OneDrive\Desktop\Godot_v4.8-dev7_win64_console.exe"
if not exist "%GODOT%" (
    echo Set GODOT to the Godot 4.8 console executable.
    exit /b 1
)
if not exist ".godot\global_script_class_cache.cfg" (
    "%GODOT%" --headless --import
    if errorlevel 1 exit /b 1
)
set failures=0
for %%T in (tests\test_*.gd) do (
    echo Running %%T
    "%GODOT%" --headless --log-file .godot/test.log -s "%%T"
    if errorlevel 1 set /a failures+=1
    findstr /C:"ERROR:" /C:"WARNING:" /C:"FAILED" .godot\test.log >nul && set /a failures+=1
)
if not "%failures%"=="0" exit /b 1
echo All tests passed.
