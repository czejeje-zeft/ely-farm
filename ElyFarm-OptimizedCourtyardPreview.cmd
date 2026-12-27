@echo off
set "ENGINE=%USERPROFILE%\ely-farm-tools\godot-4.8\engine\Godot_v4.8-stable_win64.exe"
if not exist "%ENGINE%" exit /b 1
echo A25 optimized courtyard candidate - NOT visually accepted.
"%ENGINE%" --path "%~dp0native" res://tree_a25_courtyard_lab.tscn -- --courtyard-play --a25-mobile
