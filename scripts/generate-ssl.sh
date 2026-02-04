#!/bin/bash
#
# Test Mail Service - Génération SSL Let's Encrypt (Cloudflare DNS)
# Version "propre" : nettoie les anciens certificats et ne garde que ./certs/
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SERVICE_DIR="$(dirname "$SCRIPT_DIR")"

DOMAIN="mail.xguat.com"
EMAIL="admin@xguat.com"
CERT_DIR="$SERVICE_DIR/certs"
CLOUDFLARE_CREDS="$SERVICE_DIR/.secrets.ini"

GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║   Test Mail Service - Génération SSL Let's Encrypt              ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

echo -e "${BLUE}Configuration:${NC}"
echo "  Domaine: $DOMAIN"
echo "  Email: $EMAIL"
echo "  Dossier certificats finaux: $CERT_DIR"
echo ""

# Vérification token Cloudflare
if [ ! -f "$CLOUDFLARE_CREDS" ]; then
    echo -e "${RED}❌ Fichier Cloudflare API Token introuvable : $CLOUDFLARE_CREDS${NC}"
    echo "Crée-le avec :"
    echo "  dns_cloudflare_api_token = <ton_token_cloudflare>"
    exit 1
fi

chmod 600 "$CLOUDFLARE_CREDS"

echo -e "${BLUE}Nettoyage des anciens certificats Let's Encrypt...${NC}"
sudo rm -rf /etc/letsencrypt/archive/$DOMAIN*
sudo rm -rf /etc/letsencrypt/live/$DOMAIN*
sudo rm -rf /etc/letsencrypt/renewal/$DOMAIN*.conf

echo -e "${BLUE}Installation (ou mise à jour) du plugin Certbot Cloudflare...${NC}"
sudo apt update -qq
sudo apt install -y certbot python3-certbot-dns-cloudflare > /dev/null

mkdir -p "$CERT_DIR"

echo ""
echo -e "${BLUE}Obtention d'un nouveau certificat Let's Encrypt via Cloudflare DNS...${NC}"
sudo certbot certonly \
  --dns-cloudflare \
  --dns-cloudflare-credentials "$CLOUDFLARE_CREDS" \
  --dns-cloudflare-propagation-seconds 30 \
  -d "$DOMAIN" \
  --non-interactive --agree-tos -m "$EMAIL"

echo ""
echo -e "${BLUE}Recherche du dossier Let's Encrypt généré...${NC}"
LE_PATH=$(sudo find /etc/letsencrypt/live -maxdepth 1 -type d -name "${DOMAIN}*" | sort | tail -n 1)

if [ -z "$LE_PATH" ]; then
  echo -e "${RED}❌ Aucun certificat trouvé après génération.${NC}"
  exit 1
fi

echo "→ Dossier trouvé: $LE_PATH"

echo ""
echo -e "${BLUE}Déplacé vers le dossier final...${NC}"
sudo cp "$LE_PATH/fullchain.pem" "$CERT_DIR/fullchain.pem"
sudo cp "$LE_PATH/privkey.pem" "$CERT_DIR/privkey.pem"
sudo chown $(id -u):$(id -g) "$CERT_DIR/fullchain.pem" "$CERT_DIR/privkey.pem"
sudo chmod 600 "$CERT_DIR/privkey.pem"
sudo chmod 644 "$CERT_DIR/fullchain.pem"


echo ""
echo "Localisation finale :"
echo "  $CERT_DIR/fullchain.pem"
echo "  $CERT_DIR/privkey.pem"
echo ""

