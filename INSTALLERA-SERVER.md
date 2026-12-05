# Installera SamVR på en webbserver

Den här guiden sätter upp SamVR på en egen server så att andra når det över internet med `https://din-doman.se`. Allt installeras med ett enda kommando.

## Det här behöver du

1. **En Linux-server** med Ubuntu 24.04 och minst 4 GB minne (till exempel Hetzner CPX22). Du behöver kunna logga in med SSH som `root`.
2. **En domän** (till exempel `vr.dindoman.se`) som du kan ändra DNS för.
3. Att GitHub-repot `Formbart/SamVR-new-look` är **publikt**. Är det privat fungerar inte nedladdningen i steg 3.

## Steg 1: peka domänen mot servern

Hos den som du köpt domänen av, skapa en **A-post**:

| Namn | Typ | Värde |
|---|---|---|
| `vr` (eller `@` för hela domänen) | A | serverns IP-adress |

Vänta några minuter. Utan det här får du inget https-certifikat.

## Steg 2: logga in på servern

I PowerShell på din dator:
```
ssh root@SERVERNS-IP
```

## Steg 3: kör installationen

Byt ut `vr.dindoman.se` mot din domän:
```
curl -fsSL https://raw.githubusercontent.com/Formbart/SamVR-new-look/main/server/installera-server.sh -o installera.sh
bash installera.sh vr.dindoman.se
```

Skriptet gör allt själv:
1. installerar Docker och grundprogram,
2. kontrollerar att domänen pekar på servern,
3. öppnar rätt portar i brandväggen,
4. hämtar SamVR och skapar inställningar med slumpade lösenord,
5. bygger och startar allt (5 till 15 minuter första gången).

Till slut skrivs adress och admin-lösenord ut. De sparas också i `/root/samvr-inloggning.txt`.

## Steg 4: logga in

Gå till `https://din-doman.se` och logga in som `överchefen` med lösenordet från skriptet.

## Uppdatera

Logga in på servern med SSH och kör:
```
bash /opt/samvr/server/uppdatera-server.sh
```

Skriptet:
1. tar en säkerhetskopia av databasen i `/opt/samvr-backups` (de 14 senaste sparas),
2. hämtar den senaste versionen från GitHub,
3. bygger om och startar om. Ingen ny version betyder att inget görs.

Uppdateringen tar några minuter, och sidan är nere en kort stund. Rum, användare och uppladdade filer finns kvar.

## Om något går fel

| Problem | Gör så här |
|---|---|
| Sidan visar certifikatfel eller laddar inte | Kontrollera att A-posten pekar på serverns IP och vänta några minuter. Kör sedan `cd /opt/samvr && docker compose restart caddy` |
| Se om allt kör | `cd /opt/samvr && docker compose ps` |
| Se felmeddelanden | `cd /opt/samvr && docker compose logs -f auth` (byt `auth` mot `mediaserver`, `fileserver` eller `caddy`) |
| Ljud och video fungerar inte | Öppna portarna 40000–49999 (UDP och TCP) också i leverantörens egen brandvägg, till exempel *Firewalls* i Hetzner Cloud |
| Byta lösenord eller domän | Ändra i `/opt/samvr/.env` och kör `cd /opt/samvr && docker compose up -d --build` |
| Börja om från noll | `cd /opt/samvr && docker compose down -v` och kör sedan installationen igen (raderar all data) |

## Bra att veta

- Inställningarna finns i `/opt/samvr/.env`. Dela aldrig den filen med någon.
- Servern uppdateras inte automatiskt. Det är med flit, så att en ny version inte ändrar något utan att du vet om det.
- Windows-installern (`SamVR-Setup.exe`) är bara för lokal användning och passar inte på en server.
