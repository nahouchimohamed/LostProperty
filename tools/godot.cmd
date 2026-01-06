@echo off
rem Runs the pinned Godot 4.8-stable (console build, so output appears in the terminal).
rem Override the location by setting GODOT_BIN.
if "%GODOT_BIN%"=="" set GODOT_BIN=E:\tools\godot\4.8-stable\Godot_v4.8-stable_win64_console.exe
"%GODOT_BIN%" %*
