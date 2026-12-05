@echo off
setlocal
cd /d "%~dp0.."
title SamVR - installation

echo ==========================================
echo  SamVR - lokal installation (kor en gang)
echo ==========================================
echo.

where node >nul 2>&1 || (echo Node.js saknas. Installera Node 24 fran https://nodejs.org och kor igen. & pause & exit /b 1)
for /f %%v in ('node -p "process.version.slice(1,3)"') do set NODEMAJOR=%%v
if not "%NODEMAJOR%"=="24" (
  echo Du har Node %NODEMAJOR%, men SamVR behover Node 24.
  echo Installera Node 24 fran https://nodejs.org/en/download och kor igen.
  pause & exit /b 1
)
where docker >nul 2>&1 || (echo Docker saknas. Installera Docker Desktop fran https://www.docker.com/products/docker-desktop och kor igen. & pause & exit /b 1)
docker info >nul 2>&1 || (echo Docker Desktop ar inte igang. Starta Docker Desktop, vanta tills den ar redo och kor igen. & pause & exit /b 1)

echo [1/4] Skapar installningsfilen .env ...
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0skapa-env.ps1" || (pause & exit /b 1)

echo.
echo [2/4] Installerar programpaket (kan ta flera minuter) ...
set "npm_config_store_dir=%CD%\.pnpm-store"
call npx -y pnpm@9.15.5 install
if errorlevel 1 (
  echo Forsoker igen med ren installation ...
  call npx -y pnpm@9.15.5 install --force || (echo Installationen misslyckades. Kontrollera internet och kor igen. & pause & exit /b 1)
)

echo.
echo [3/4] Startar databasen ...
docker compose -f docker-compose.dev.yml up -d || (echo Kunde inte starta databasen. & pause & exit /b 1)
echo Vantar pa att databasen blir klar ...
timeout /t 15 /nobreak >nul

echo.
echo [4/4] Skapar tabeller och admin-konto i databasen ...
pushd backend\database
call npx -y pnpm@9.15.5 run migrate || (popd & echo Databasmigreringen misslyckades. & pause & exit /b 1)
call npx -y pnpm@9.15.5 run seed || (popd & echo Skapande av admin-konto misslyckades. & pause & exit /b 1)
popd

echo.
echo ==========================================
echo  Klart! Starta SamVR med 2-starta.bat
echo ==========================================
pause
