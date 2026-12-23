#!/bin/bash
#
# Test Mail Service - Renouvellement certificats Let's Encrypt
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SERVICE_DIR="$(dirname "$SCRIPT_DIR")"

GREEN='\033[0;32m'
CYAN='\033[0;36m'
NC='\033[0m'

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║   Test Mail Service - Renouvellement SSL                        ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

cd "$SERVICE_DIR"

# Charger les variables
if [ ! -f .env ]; then
    echo "✗ Erreur: .env non trouvé"
    exit 1
fi

source .env

DOMAIN=${MAIL_HOSTNAME:-mail.test.com}
CERT_DIR="$SERVICE_DIR/certs"

echo -e "${CYAN}Renouvellement du certificat pour ${DOMAIN}...${NC}"

# Renouveler le certificat
sudo certbot renew --cert-name "${DOMAIN}" --quiet

# Copier les certificats
echo -e "${CYAN}Copie des certificats...${NC}"
sudo cp /etc/letsencrypt/live/${DOMAIN}/fullchain.pem "$CERT_DIR/fullchain.pem"
sudo cp /etc/letsencrypt/live/${DOMAIN}/privkey.pem "$CERT_DIR/privkey.pem"
sudo cp /etc/letsencrypt/live/${DOMAIN}/cert.pem "$CERT_DIR/cert.pem"
sudo cp /etc/letsencrypt/live/${DOMAIN}/chain.pem "$CERT_DIR/chain.pem"

# Ajuster les permissions
sudo chown $(whoami):$(whoami) "$CERT_DIR"/*.pem
chmod 644 "$CERT_DIR"/fullchain.pem "$CERT_DIR"/cert.pem "$CERT_DIR"/chain.pem
chmod 600 "$CERT_DIR"/privkey.pem

# Redémarrer le serveur mail
if docker ps | grep -q mailserver-test; then
    echo -e "${CYAN}Redémarrage du serveur mail...${NC}"
    # Un simple restart ne recopie pas les certificats : recréer le conteneur
    docker compose up -d --force-recreate mailserver
fi

echo ""
echo -e "${GREEN}✓ Certificat renouvelé !${NC}"

# Afficher la nouvelle date d'expiration
EXPIRY_DATE=$(openssl x509 -enddate -noout -in "$CERT_DIR/fullchain.pem" | cut -d= -f2)
echo -e "${CYAN}Nouvelle expiration: ${EXPIRY_DATE}${NC}"
echo ""
