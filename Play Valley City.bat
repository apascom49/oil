@echo off
setlocal
set "ENGINE=E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
if not exist "%ENGINE%" (
    echo Godot 4.7.2 was not found at the configured location.
    pause
    exit /b 1
)
start "" "%ENGINE%" --path "%~dp0" --resolution 1280x720 --rendering-method mobile --rendering-driver vulkan -- --valley-city

