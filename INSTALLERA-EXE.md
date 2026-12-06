# Bygga och använda SamVR-Setup.exe

En vanlig Windows-installerare. Den innehåller egen Node 24 och egen PostgreSQL, så mottagaren behöver **varken Node eller Docker**. Den installeras i `C:\SamVR` och kräver inga adminrättigheter.

## Du som bygger (en gång per version)

1. Installera Inno Setup 6: `winget install JRSoftware.InnoSetup`
2. Dubbelklicka på `installer\bygg-installer.bat` (internet behövs, ca 500 MB hämtas första gången).
3. Färdig fil: `installer\output\SamVR-Setup.exe`

## Innan du installerar

- Windows 10 eller 11, 64-bitars, internet och minst 3 GB ledigt diskutrymme.
- Du behöver inte installera Node, Docker, Python eller databas.
- Installationen installerar själv **Microsoft Visual C++ Redistributable** om det saknas (Windows frågar om tillstånd, klicka Ja). Utan det går inte ljud och video att köra.
- Installationen tar 5 till 15 minuter. Stäng inte fönstret.
- Om den misslyckas: starta om datorn och kör `SamVR-Setup.exe` igen.

## Mottagaren

1. Kör `SamVR-Setup.exe` och följ guiden. Under installationen hämtas programpaket (internet behövs, några minuter).
2. Starta med **Starta SamVR** (skrivbordet eller Start-menyn). Webbläsaren öppnas på `http://localhost:5173`.
3. Stoppa med **Stoppa SamVR** i Start-menyn.
4. Admin: användarnamn `överchefen`, lösenord visas i slutet av installationen och finns i `C:\SamVR\.env` (`ADMIN_PASSWORD`).

## Bra att veta

- Databasen använder port 5433, så den krockar inte med Docker eller annan PostgreSQL på 5432.
- Avinstallation tar bort allt, även databasen med rum och användare.
- Windows kan visa "Okänd utgivare" (SmartScreen) eftersom exe-filen inte är kodsignerad. Välj "Mer info" och "Kör ändå".
- Windows-brandväggen kan fråga om Node får ta emot anslutningar. Välj privata nätverk.

## Uppdatera

1. Välj **Stoppa SamVR** i Start-menyn.
2. Ladda ner den nya `SamVR-Setup.exe` från Releases-sidan på GitHub.
3. Kör den och välj **samma mapp** som förut (`C:\SamVR`). Rum, användare och lösenord finns kvar, eftersom databasen och `.env` inte rörs.
4. Starta med **Starta SamVR**.
