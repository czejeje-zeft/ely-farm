@echo off
set "ENGINE=%USERPROFILE%\ely-farm-tools\godot-4.8\engine\Godot_v4.8-stable_win64.exe"
if not exist "%ENGINE%" exit /b 1
echo A23 measured courtyard candidate - NOT visually accepted.
"%ENGINE%" --path "%~dp0native" res://courtyard_a23_lab.tscn -- --courtyard-play
