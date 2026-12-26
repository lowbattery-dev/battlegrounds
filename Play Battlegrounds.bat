@echo off
rem Starts Battlegrounds with the copy of Godot in the tools folder.
start "" "%~dp0tools\godot\Godot_v4.8-stable_win64.exe" --path "%~dp0game"
