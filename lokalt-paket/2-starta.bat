@echo off
setlocal
cd /d "%~dp0.."
set "ROOT=%CD%"
title SamVR - starta

if not exist ".env" (echo Kor 1-installera.bat forst. & pause & exit /b 1)
docker info >nul 2>&1 || (echo Docker Desktop ar inte igang. Starta det och kor igen. & pause & exit /b 1)

echo Startar databasen ...
docker compose -f docker-compose.dev.yml up -d

echo Startar SamVR ...
netstat -ano | findstr /R /C:":3333 .*LISTENING" >nul && (echo auth kors redan) || start "SamVR auth" /min /d "%ROOT%\backend\auth" cmd /k "npx -y pnpm@9.15.5 run dev"
netstat -ano | findstr /R /C:":9002 .*LISTENING" >nul && (echo fileserver kors redan) || start "SamVR fileserver" /min /d "%ROOT%\backend\fileserver" cmd /k "npx -y pnpm@9.15.5 run dev"
netstat -ano | findstr /R /C:":9001 .*LISTENING" >nul && (echo mediaserver kors redan) || start "SamVR mediaserver" /min /d "%ROOT%\backend\mediaserver" cmd /k "npx -y pnpm@9.15.5 run dev"
netstat -ano | findstr /R /C:":5173 .*LISTENING" >nul && (echo appen kors redan) || start "SamVR app" /min /d "%ROOT%\app" cmd /k "npx -y pnpm@9.15.5 run dev"

echo Vantar medan servrarna startar (ca 40 sekunder) ...
timeout /t 40 /nobreak >nul
start "" http://localhost:5173/
echo Klart. Stang allt med 3-stoppa.bat.
timeout /t 5 >nul
