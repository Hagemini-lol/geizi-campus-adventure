@echo off
chcp 65001 >nul
setlocal
set "ENGINE=D:\Godot\归档_2026-10-20\Godot_v4.7.2-stable_win64.exe"
if not exist "%ENGINE%" set "ENGINE=godot"
"%ENGINE%" --path "%~dp0source"
if errorlevel 1 pause