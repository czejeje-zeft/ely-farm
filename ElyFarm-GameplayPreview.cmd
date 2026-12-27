@echo off
set "ENGINE=%USERPROFILE%\ely-farm-tools\godot-4.8\engine\Godot_v4.8-stable_win64.exe"
if not exist "%ENGINE%" (
  echo Godot portable engine is not in the project tools folder.
  pause
  exit /b 1
)
echo Developer preview: candidate assets, not release approved. Separate save.
"%ENGINE%" --path "%~dp0native" -- --inventory-play --avatar-play --gate-play --water-play
