@echo off
rem Der Server speichert zuerst und hoert dann auf.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0server\stop_server.ps1" %*
pause
