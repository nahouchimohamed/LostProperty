@echo off
rem Double-click to play the current development version.
rem override.cfg (Claude's test-window settings: hidden, no focus) is set aside while the game starts,
rem otherwise the game window stays hidden (black).
cd /d "%~dp0"
if exist override.cfg ren override.cfg override.cfg.off
start "" "E:\tools\godot\4.8-stable\Godot_v4.8-stable_win64.exe" --path .
timeout /t 8 /nobreak >nul
if exist override.cfg.off ren override.cfg.off override.cfg
