@echo off
rem Startet den Spielserver. Fenster offen lassen, solange gespielt wird.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0server\run_server.ps1" %*
pause
