@echo off
rem Opens the voice studio page for recording the game's lines. Close this window to stop it.
cd /d "%~dp0.."
python -I tools\voice_studio.py
pause
