#!/bin/bash
#
# Test Mail Service - Récupération clé DKIM (auto-génération si absente)
#

set -e

echo "Test Mail Service - Clé DKIM"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

CONTAINER_NAME="mailserver-test"
SERVICE_DIR="$(dirname "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)")"
DOMAIN="$(grep -s '^MAIL_DOMAIN=' "$SERVICE_DIR/.env" | cut -d= -f2 || true)"
DOMAIN="${DOMAIN:-test.com}"

# Vérifier que le conteneur tourne
if ! docker ps | grep -q "$CONTAINER_NAME"; then
    echo "✗ Mailserver non démarré"
    echo "Démarrer avec: ./scripts/deploy.sh"
    exit 1
fi

# Vérifier si la clé DKIM existe déjà
if ! docker exec "$CONTAINER_NAME" test -f /tmp/docker-mailserver/opendkim/keys/${DOMAIN}/mail.txt 2>/dev/null; then
    echo "Clé DKIM absente — génération en cours..."
    docker exec "$CONTAINER_NAME" setup config dkim
    echo "Clé DKIM générée avec succès"
    # Un simple restart ne recharge pas la configuration OpenDKIM : recréer le conteneur
    (cd "$SERVICE_DIR" && docker compose up -d --force-recreate mailserver)
    sleep 5
fi

# Vérifier à nouveau
if ! docker exec "$CONTAINER_NAME" test -f /tmp/docker-mailserver/opendkim/keys/${DOMAIN}/mail.txt 2>/dev/null; then
    echo "✗ Clé DKIM non trouvée après tentative de génération"
    echo "Vérifie les logs avec : docker logs $CONTAINER_NAME | grep DKIM"
    exit 1
fi

echo ""
echo "Clé DKIM pour ${DOMAIN}:"
echo ""

docker exec "$CONTAINER_NAME" cat /tmp/docker-mailserver/opendkim/keys/${DOMAIN}/mail.txt

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Configuration DNS:"
echo "  Nom: mail._domainkey.${DOMAIN}"
echo "  Type: TXT"
echo "  Valeur: (copier ci-dessus, sans guillemets)"
echo ""

