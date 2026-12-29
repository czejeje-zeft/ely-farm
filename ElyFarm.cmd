@echo off
set "ENGINE=%USERPROFILE%\ely-farm-tools\godot-4.8\engine\Godot_v4.8-stable_win64.exe"
if not exist "%ENGINE%" (
  echo Godot portable engine is not in the project tools folder.
  pause
  exit /b 1
)
echo Current ELY FARM native review - not visual release approved.
"%ENGINE%" --path "%~dp0native"

