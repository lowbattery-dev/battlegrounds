@echo off
rem Starts Battlegrounds with the copy of Godot in the tools folder.
set GODOT="%~dp0tools\godot\Godot_v4.8-stable_win64.exe"
rem The first start on a new copy has to prepare the files once.
if not exist "%~dp0game\.godot\global_script_class_cache.cfg" %GODOT% --headless --path "%~dp0game" --import
start "" %GODOT% --path "%~dp0game"
