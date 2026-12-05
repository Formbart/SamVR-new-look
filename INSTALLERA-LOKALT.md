# Installera SamVR lokalt på Windows

Den här guiden hjälper dig att köra SamVR på din egen dator, utan server och utan domän. Du behöver internet (avatardata och paket hämtas därifrån), men inga uppgifter lämnar din dator.

## Det här behöver du installera först

1. **Node.js 24** – https://nodejs.org/en/download (det måste vara just version 24)
2. **Docker Desktop** – https://www.docker.com/products/docker-desktop (startar databasen)
3. Starta om datorn om Docker ber om det, och **starta Docker Desktop** tills den visar att den är redo.

Packa upp projektet i en mapp **utan mellanslag och å/ä/ö** i sökvägen, till exempel `C:\SamVR`.

## Installera (en gång)

Dubbelklicka på **`lokalt-paket\1-installera.bat`**. Den:

1. skapar inställningsfilen `.env` med slumpade lösenord,
2. installerar programpaketen (kan ta flera minuter),
3. startar databasen,
4. skapar tabeller och ett admin-konto.

Lösenordet till admin-kontot skrivs ut i fönstret och finns också i `.env` på raden `ADMIN_PASSWORD`. Användarnamnet är `överchefen`.

## Starta

Dubbelklicka på **`lokalt-paket\2-starta.bat`**. Efter ungefär 40 sekunder öppnas SamVR i webbläsaren på `http://localhost:5173`.

- Välj **Besök som gäst** för att prova utan inloggning, eller logga in som admin.
- Avatarbyggaren ligger under **Min avatar**.

## Stoppa

Dubbelklicka på **`lokalt-paket\3-stoppa.bat`**.

## Kontroller i 3D-rummet

| Tangent | Funktion |
|---|---|
| W A S D | Gå |
| Musen | Titta runt (klicka i rummet för att låsa muspekaren) |
| V | Växla mellan förstaperson och tredjeperson |
| Mellanslag | Hoppa |

## Rum, behörigheter och gäster

- Ägaren av ett rum (och användare med skrivrätt) kan under **Personer i rummet** tillåta en gäst att dela skärm och stänga av en gästs mikrofon.
- Gäster kan inte dela skärm utan ägarens tillstånd.

## Använda Meta Quest (valfritt)

VR i webbläsaren kräver `https`. Det finns ett särskilt Quest-läge i `app\vite.config.quest.ts`. Det kräver att du själv skapar ett certifikat och sätter din dators IP-adress i filen. Se projektets README eller fråga den som satt upp paketet.

## Problem och lösningar

| Problem | Gör så här |
|---|---|
| "Node saknas" eller fel version | Installera Node 24 och kör `1-installera.bat` igen |
| "Docker är inte igång" | Starta Docker Desktop och vänta tills den är redo |
| Sidan är tom eller visar fel | Vänta en minut till och ladda om. Titta i de minimerade fönstren "SamVR ..." i aktivitetsfältet efter felmeddelanden |
| Porten används redan | Kör `3-stoppa.bat` och sedan `2-starta.bat` |
| Vill börja om från noll | Kör `3-stoppa.bat`, ta bort filen `.env`, kör `docker compose -f docker-compose.dev.yml down -v` i projektmappen och kör sedan `1-installera.bat` |

## För den som delar paketet

Dubbelklicka på **`lokalt-paket\skapa-zip.bat`**. Den skapar `SamVR-lokalt.zip` bredvid projektmappen, utan `.env`, `node_modules`, `.git` och loggar. Ta inte med din egen `.env`, eftersom den innehåller dina lösenord.
