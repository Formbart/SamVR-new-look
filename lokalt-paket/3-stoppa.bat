@echo off
cd /d "%~dp0.."
echo Stoppar SamVR ...
taskkill /FI "WINDOWTITLE eq SamVR auth*" /T /F >nul 2>&1
taskkill /FI "WINDOWTITLE eq SamVR fileserver*" /T /F >nul 2>&1
taskkill /FI "WINDOWTITLE eq SamVR mediaserver*" /T /F >nul 2>&1
taskkill /FI "WINDOWTITLE eq SamVR app*" /T /F >nul 2>&1
docker compose -f docker-compose.dev.yml stop >nul 2>&1
echo Klart.
timeout /t 3 >nul
