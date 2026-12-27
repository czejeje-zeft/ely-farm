@echo off
set "ENGINE=%USERPROFILE%\ely-farm-tools\godot-4.8\engine\Godot_v4.8-stable_win64.exe"
if not exist "%ENGINE%" (
 echo Godot portable engine not found.
 pause
 exit /b 1
)
echo Independent grain-bank candidate - not visually accepted.
"%ENGINE%" --path "%~dp0native" res://feedbank_a19_lab.tscn -- --feedbank-play
