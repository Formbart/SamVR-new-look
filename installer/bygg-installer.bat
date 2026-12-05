@echo off
cd /d "%~dp0"
title Bygger SamVR-Setup.exe
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bygg-installer.ps1"
if errorlevel 1 (echo. & echo Bygget misslyckades. Se felet ovan.)
pause
