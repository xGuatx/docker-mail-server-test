#!/bin/bash
#
# Test Mail Service - Déploiement
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SERVICE_DIR="$(dirname "$SCRIPT_DIR")"

GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║   Test Mail Service - Déploiement                               ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

cd "$SERVICE_DIR"

if [ ! -f .env ]; then
    echo "Erreur: .env non trouvé. Exécuter ./scripts/init.sh"
    exit 1
fi

# Vérifier si les certificats SSL existent
if [ ! -f "$SERVICE_DIR/certs/fullchain.pem" ] || [ ! -f "$SERVICE_DIR/certs/privkey.pem" ]; then
    echo -e "${BLUE}━━━ Génération des certificats SSL ━━━${NC}"
    echo ""
    ./scripts/generate-ssl.sh
    echo ""
fi

echo -e "${BLUE}Démarrage mailserver...${NC}"
docker compose up -d

echo ""
echo -e "${BLUE}Vérification...${NC}"
sleep 10

echo -n "Ports mail... "
if docker exec test-mailserver ss -tlnp | grep -qE ':(25|587|993) '; then
    echo -e "${GREEN}✓${NC}"
else
    echo "⚠ En cours..."
fi

echo ""
echo -e "${GREEN}✓ Test Mail Service déployé !${NC}"
echo ""
echo "Ports ouverts:"
echo "  • 25   (SMTP réception)"
echo "  • 587  (SMTP envoi TLS)"
echo "  • 993  (IMAP SSL)"
echo ""
echo "Récupérer clé DKIM:"
echo "  ./scripts/get-dkim.sh"
echo ""
echo "Activer Webmail (optionnel):"
echo "  docker compose --profile webmail up -d"
echo ""
echo "Activer Monitoring (optionnel):"
echo "  docker compose --profile monitoring up -d"
echo ""
