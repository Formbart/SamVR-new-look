#!/usr/bin/env bash
# SamVR - serverinstallation pa en ny Ubuntu 24.04-server. Kor som root.
# Anvandning: sudo bash installera-server.sh vr.dindoman.se
set -euo pipefail

REPO_URL="${SAMVR_REPO:-https://github.com/Formbart/SamVR-new-look.git}"
BRANCH="${SAMVR_BRANCH:-main}"
DIR="/opt/samvr"

if [ "$(id -u)" -ne 0 ]; then
  echo "Kor som root: sudo bash installera-server.sh dindoman.se"; exit 1
fi

DOMAIN="${1:-}"
if [ -z "$DOMAIN" ]; then read -rp "Din doman (t.ex. vr.dindoman.se): " DOMAIN; fi
DOMAIN="${DOMAIN#https://}"; DOMAIN="${DOMAIN#http://}"; DOMAIN="${DOMAIN%%/*}"
if [ -z "$DOMAIN" ]; then echo "Ingen doman angiven."; exit 1; fi

echo "[1/6] Installerar grundprogram och Docker ..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y git curl ca-certificates openssl ufw
if ! command -v docker >/dev/null 2>&1; then curl -fsSL https://get.docker.com | sh; fi
systemctl enable --now docker

echo "[2/6] Kontrollerar att domanen pekar hit ..."
SERVER_IP="$(curl -4 -fsS https://api.ipify.org || true)"
DNS_IP="$(getent ahostsv4 "$DOMAIN" | awk '{print $1; exit}' || true)"
echo "  Serverns IP-adress: ${SERVER_IP:-okand}"
echo "  $DOMAIN pekar pa:   ${DNS_IP:-ingenting an}"
if [ -z "$SERVER_IP" ]; then echo "Kunde inte ta reda pa serverns IP-adress."; exit 1; fi
if [ "$DNS_IP" != "$SERVER_IP" ]; then
  echo "VARNING: Domanen pekar inte pa den har servern. Utan det far du inget https-certifikat."
  echo "Skapa en A-post hos din domanleverantor och vanta nagra minuter."
  read -rp "Fortsatta anda? (j/N) " ANS
  [ "$ANS" = "j" ] || exit 1
fi

echo "[3/6] Oppnar portar i brandvaggen ..."
ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp
ufw allow 443/udp
ufw allow 40000:49999/udp
ufw allow 40000:49999/tcp
ufw --force enable

echo "[4/6] Hamtar SamVR ..."
if [ -d "$DIR/.git" ]; then
  echo "  $DIR finns redan - anvander den."
else
  git clone --recurse-submodules --branch "$BRANCH" "$REPO_URL" "$DIR"
fi
cd "$DIR"

echo "[5/6] Skapar installningar (.env) ..."
if [ -f .env ]; then
  echo "  .env finns redan - behaller den."
else
  rand() { openssl rand -hex "$1"; }
  cp example.env .env
  setvar() {
    if grep -qE "^[#[:space:]]*$1=" .env; then
      sed -i -E "s|^[#[:space:]]*$1=.*|$1=\"$2\"|" .env
    else
      echo "$1=\"$2\"" >> .env
    fi
  }
  setvar EXPOSED_LOCAL "false"
  setvar EXPOSED_SERVER_URL "$DOMAIN"
  setvar LISTEN_IP "$SERVER_IP"
  sed -i -E 's|^INTERNAL_IP=|# INTERNAL_IP=|' .env
  setvar DATABASE_PASSWORD "$(rand 16)"
  setvar SESSION_KEY "$(rand 32)"
  setvar JWT_SECRET "$(rand 32)"
  setvar ADMIN_PASSWORD "$(rand 8)"
  chmod 600 .env
fi
ADMIN_PW="$(grep -E '^ADMIN_PASSWORD=' .env | cut -d'"' -f2)"

echo "[6/6] Bygger och startar SamVR (tar 5-15 minuter forsta gangen) ..."
docker compose up -d --build

echo "Vantar tills sidan svarar ..."
for i in $(seq 1 60); do
  if curl -fsS -o /dev/null "https://$DOMAIN/" 2>/dev/null; then OK=1; break; fi
  sleep 5
done

INFO=/root/samvr-inloggning.txt
{
  echo "SamVR - inloggning"
  echo "Adress:   https://$DOMAIN"
  echo "Admin:    överchefen"
  echo "Losenord: $ADMIN_PW"
  echo "Uppdatera: sudo bash $DIR/server/uppdatera-server.sh"
} > "$INFO"
chmod 600 "$INFO"

echo
if [ "${OK:-0}" = "1" ]; then
  echo "KLART! SamVR svarar pa https://$DOMAIN"
else
  echo "Installationen ar klar men sidan svarar inte an (certifikatet kan ta en stund)."
  echo "Kontrollera med: cd $DIR && docker compose ps"
fi
cat "$INFO"
echo "(Uppgifterna finns sparade i $INFO)"
