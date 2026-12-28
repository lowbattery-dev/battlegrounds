@echo off
rem Starts the real Windows program if it has been made (sh art/exe/make.sh): it runs faster.
rem Without it, the game starts with the copy of Godot in the tools folder.
if exist "%~dp0build\exe\Battlegrounds.exe" (
	start "" "%~dp0build\exe\Battlegrounds.exe"
	exit /b
)
set GODOT="%~dp0tools\godot\Godot_v4.8-stable_win64.exe"
rem The first start on a new copy has to prepare the files once.
if not exist "%~dp0game\.godot\global_script_class_cache.cfg" %GODOT% --headless --path "%~dp0game" --import
start "" %GODOT% --path "%~dp0game"
