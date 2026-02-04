#!/bin/bash
#
# Test Mail Service - Initialisation
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SERVICE_DIR="$(dirname "$SCRIPT_DIR")"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║   Test Mail Service - Initialisation                            ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

cd "$SERVICE_DIR"

generate_password() {
    openssl rand -base64 48 | tr -d "=+/" | cut -c1-${1:-24}
}

if [ -f .env ]; then
    echo -e "${YELLOW}⚠ .env existe${NC}"
    echo -n "Régénérer ? (y/N): "
    read -r response
    [[ ! "$response" =~ ^[Yy]$ ]] && exit 0
    mv .env .env.backup.$(date +%Y%m%d_%H%M%S)
fi

echo -e "${CYAN}Génération .env...${NC}"

TEST_PASSWORD=$(generate_password 24)
ADMIN_PASSWORD=$(generate_password 24)
NOREPLY_PASSWORD=$(generate_password 24)

cat > .env << EOF
# Test Mail Service - Configuration
# Généré le $(date +"%d/%m/%Y à %H:%M:%S")

MAIL_HOSTNAME=mail.test.com
MAIL_DOMAIN=test.com
POSTMASTER_ADDRESS=admin@test.com

SSL_TYPE=manual

SMTP_PORT=25
SUBMISSION_PORT=587
SMTPS_PORT=465
IMAPS_PORT=993
WEBMAIL_PORT=8080

# Comptes email
TEST_EMAIL_PASSWORD=${TEST_PASSWORD}
ADMIN_EMAIL_PASSWORD=${ADMIN_PASSWORD}
NOREPLY_EMAIL_PASSWORD=${NOREPLY_PASSWORD}

DOMAIN=test.com
EOF

chmod 600 .env

# Créer répertoires
mkdir -p backups logs config

# Créer postfix-accounts.cf
cat > config/postfix-accounts.cf << EOF
# Test Mail - Comptes
test@test.com|{PLAIN}${TEST_PASSWORD}
admin@test.com|{PLAIN}${ADMIN_PASSWORD}
noreply@test.com|{PLAIN}${NOREPLY_PASSWORD}
EOF

chmod 600 config/postfix-accounts.cf

# Créer alias
cat > config/postfix-virtual.cf << EOF
# Test Mail - Alias
postmaster@test.com admin@test.com
webmaster@test.com admin@test.com
abuse@test.com admin@test.com
security@test.com admin@test.com
EOF

# Sauvegarder mots de passe
cat > .passwords.txt << EOF
# Test Mail Service - Mots de passe
# Généré le $(date +"%d/%m/%Y à %H:%M:%S")

test@test.com: ${TEST_PASSWORD}
admin@test.com: ${ADMIN_PASSWORD}
noreply@test.com: ${NOREPLY_PASSWORD}

IMPORTANT:
- Ces comptes sont pour les tests uniquement
- Ne pas utiliser en production
- Utilise les certificats Cloudflare Origin de ~/certificats/
EOF

chmod 600 .passwords.txt

echo ""
echo -e "${GREEN}✓ Initialisation terminée !${NC}"
echo ""
echo "════════════════════════════════════════════════════════════════"
echo "📧 Comptes Email Créés"
echo "════════════════════════════════════════════════════════════════"
echo ""
echo "  • test@test.com      : ${TEST_PASSWORD}"
echo "  • admin@test.com     : ${ADMIN_PASSWORD}"
echo "  • noreply@test.com   : ${NOREPLY_PASSWORD}"
echo ""
echo "════════════════════════════════════════════════════════════════"
echo "🔐 Certificats SSL"
echo "════════════════════════════════════════════════════════════════"
echo ""
echo "  Utilise les certificats Cloudflare Origin:"
echo "  • Certificat: ~/certificats/serverOrigin/test.com.pem"
echo "  • Clé privée: ~/certificats/client/test.com.key"
echo ""
echo "════════════════════════════════════════════════════════════════"
echo ""
echo -e "${YELLOW}📝 PROCHAINES ÉTAPES:${NC}"
echo "   1. Vérifier config/postfix-accounts.cf"
echo "   2. Lancer: ./scripts/deploy.sh"
echo "   3. Récupérer DKIM: ./scripts/get-dkim.sh"
echo ""
echo -e "${YELLOW}⚠ SAUVEGARDER .passwords.txt dans un endroit sécurisé !${NC}"
echo ""
