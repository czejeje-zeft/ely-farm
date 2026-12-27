@echo off
set "ENGINE=%USERPROFILE%\ely-farm-tools\godot-4.8\engine\Godot_v4.8-stable_win64.exe"
if not exist "%ENGINE%" exit /b 1
echo A24 grass courtyard candidate - NOT visually accepted.
"%ENGINE%" --path "%~dp0native" res://grass_a24_courtyard_lab.tscn -- --courtyard-play
