#!/usr/bin/env bash
# SamVR - uppdatera servern till senaste versionen fran GitHub. Kor som root.
# Anvandning: sudo bash /opt/samvr/server/uppdatera-server.sh        (uppdaterar om det finns nytt)
#             sudo bash /opt/samvr/server/uppdatera-server.sh --tvinga (bygger om aven om inget nytt finns)
set -euo pipefail

DIR="/opt/samvr"
BACKUP_DIR="/opt/samvr-backups"
cd "$DIR"

if [ ! -f .env ]; then echo "Hittar ingen .env i $DIR. Ar SamVR installerat?"; exit 1; fi

echo "[1/4] Tar sakerhetskopia av databasen ..."
mkdir -p "$BACKUP_DIR"
DB_NAME="$(grep -E '^DATABASE_NAME=' .env | cut -d'"' -f2)"
if docker compose exec -T db pg_dump -U postgres "$DB_NAME" 2>/dev/null | gzip > "$BACKUP_DIR/db-$(date +%F-%H%M).sql.gz"; then
  echo "  Sparad i $BACKUP_DIR"
else
  echo "  Varning: kunde inte ta backup (databasen kanske inte kor). Fortsatter."
fi
ls -1t "$BACKUP_DIR"/db-*.sql.gz 2>/dev/null | tail -n +15 | xargs -r rm --

echo "[2/4] Hamtar senaste versionen ..."
OLD="$(git rev-parse HEAD)"
git fetch --all --prune
git submodule sync --recursive
if ! git pull --ff-only; then
  echo "Kunde inte uppdatera automatiskt (lokala andringar pa servern?)."
  echo "Kontakta den som driftar servern, eller kor: cd $DIR && git status"
  exit 1
fi
git submodule update --init --recursive
NEW="$(git rev-parse HEAD)"

if [ "$OLD" = "$NEW" ] && [ "${1:-}" != "--tvinga" ]; then
  echo "Du har redan den senaste versionen. Inget att uppdatera."
  exit 0
fi

echo "[3/4] Bygger och startar om (nagra minuter) ..."
docker compose up -d --build

echo "[4/4] Stadar gamla filer ..."
docker image prune -f >/dev/null

echo
echo "KLART! Uppdaterad fran ${OLD:0:7} till ${NEW:0:7}."
docker compose ps
