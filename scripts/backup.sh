#!/bin/bash
#
# Test Mail - Backup
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SERVICE_DIR="$(dirname "$SCRIPT_DIR")"
BACKUP_DIR="$SERVICE_DIR/backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║   Test Mail Service - Backup                                    ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

mkdir -p "$BACKUP_DIR"

# Backup mailboxes
echo "━━━ Backup Mailboxes ━━━"
docker exec test-mailserver tar czf /tmp/mail-backup.tar.gz \
    /var/mail 2>/dev/null || true
docker cp test-mailserver:/tmp/mail-backup.tar.gz \
    "$BACKUP_DIR/mailboxes_${TIMESTAMP}.tar.gz"
echo "✓ Mailboxes: $BACKUP_DIR/mailboxes_${TIMESTAMP}.tar.gz"

# Backup DKIM keys
echo "━━━ Backup DKIM Keys ━━━"
docker exec test-mailserver tar czf /tmp/dkim-backup.tar.gz \
    /tmp/docker-mailserver/opendkim 2>/dev/null || true
docker cp test-mailserver:/tmp/dkim-backup.tar.gz \
    "$BACKUP_DIR/dkim_${TIMESTAMP}.tar.gz"
echo "✓ DKIM: $BACKUP_DIR/dkim_${TIMESTAMP}.tar.gz"

# Backup Roundcube database (si activé)
echo "━━━ Backup Roundcube ━━━"
if docker ps | grep -q test-roundcube; then
    # Roundcube utilise SQLite par défaut dans ce setup
    docker exec test-roundcube tar czf /tmp/roundcube-backup.tar.gz \
        /var/www/html 2>/dev/null || true
    docker cp test-roundcube:/tmp/roundcube-backup.tar.gz \
        "$BACKUP_DIR/roundcube_${TIMESTAMP}.tar.gz"
    echo "✓ Roundcube: $BACKUP_DIR/roundcube_${TIMESTAMP}.tar.gz"
else
    echo "⊘ Roundcube non activé (skipped)"
fi

# Backup configuration
echo "━━━ Backup Configuration ━━━"
cd "$SERVICE_DIR"
tar czf "$BACKUP_DIR/mail_config_${TIMESTAMP}.tar.gz" \
    config/ \
    .env \
    docker-compose.yml \
    2>/dev/null || true
echo "✓ Config: $BACKUP_DIR/mail_config_${TIMESTAMP}.tar.gz"

# Backup complet
echo "━━━ Archive Complète ━━━"
tar czf "$BACKUP_DIR/mail_complete_${TIMESTAMP}.tar.gz" \
    -C "$BACKUP_DIR" \
    "mailboxes_${TIMESTAMP}.tar.gz" \
    "dkim_${TIMESTAMP}.tar.gz" \
    "mail_config_${TIMESTAMP}.tar.gz" \
    2>/dev/null || true

# Ajouter roundcube si existe
if [ -f "$BACKUP_DIR/roundcube_${TIMESTAMP}.tar.gz" ]; then
    tar rzf "$BACKUP_DIR/mail_complete_${TIMESTAMP}.tar.gz" \
        -C "$BACKUP_DIR" \
        "roundcube_${TIMESTAMP}.tar.gz" \
        2>/dev/null || true
fi

echo "✓ Complet: $BACKUP_DIR/mail_complete_${TIMESTAMP}.tar.gz"

echo ""
echo "✓ Backup mail terminé !"
echo ""
echo "Backups créés:"
ls -lh "$BACKUP_DIR"/*${TIMESTAMP}* 2>/dev/null || true
echo ""
echo "Nettoyer les anciens backups:"
echo "   find $BACKUP_DIR -name '*.tar.gz' -mtime +30 -delete"
echo ""
