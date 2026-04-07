@echo off
rem Opens the story editor page: read and change the story, choices and replies. Close this window to stop it.
cd /d "%~dp0.."
python -I tools\story_editor.py
pause
