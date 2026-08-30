@echo off
setlocal

set "PROJECT_PATH=D:\projectGame"
set "GODOT_EXE="

if exist "D:\Godot_v4.6.3-stable_win64_console.exe" if not exist "D:\Godot_v4.6.3-stable_win64_console.exe\" (
    set "GODOT_EXE=D:\Godot_v4.6.3-stable_win64_console.exe"
    goto :FOUND_GODOT
)

if exist "D:\Godot_v4.6.3-stable_win64.exe" if not exist "D:\Godot_v4.6.3-stable_win64.exe\" (
    set "GODOT_EXE=D:\Godot_v4.6.3-stable_win64.exe"
    goto :FOUND_GODOT
)

for %%G in (godot.exe Godot_v4.6.3-stable_win64_console.exe Godot_v4.6.3-stable_win64.exe) do (
    for /f "delims=" %%P in ('where %%G 2^>nul') do (
        set "GODOT_EXE=%%P"
        goto :FOUND_GODOT
    )
)

echo Godot executable not found. Please check D:\Godot_v4.6.3-stable_win64_console.exe
exit /b 1

:FOUND_GODOT
echo Found Godot: %GODOT_EXE%
"%GODOT_EXE%" --headless --path "%PROJECT_PATH%" --quit-after 2
if errorlevel 1 (
    echo Godot load check failed.
    exit /b 1
)

echo Godot load check passed.
exit /b 0
