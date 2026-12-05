@echo off
rem Skapar SamVR-lokalt.zip (utan node_modules, .git, .env, loggar och patch-filer) bredvid projektmappen.
setlocal
cd /d "%~dp0..\.."
for %%i in ("%CD%") do set "FOLDER=%%~nxi"
cd ..
echo Skapar SamVR-lokalt.zip fran mappen %FOLDER% ...
tar -a -c -f SamVR-lokalt.zip --exclude=node_modules --exclude=.git --exclude=.env --exclude=*.log --exclude=*.patch --exclude=certs-quest --exclude=dist --exclude=docker-data --exclude=db_backups --exclude=.pnpm-store --exclude=staging --exclude=nedladdat --exclude=*.exe "%FOLDER%"
echo Klart: %CD%\SamVR-lokalt.zip
pause
