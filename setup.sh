#!/bin/bash

# Script de gestion du serveur de mail de test

COMPOSE_FILE="docker-compose.yml"
CONFIG_DIR="./config"
DATA_DIR="./data"

# Couleurs pour les messages
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Fonction pour afficher les messages
info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Initialiser les répertoires
init() {
    info "Création des répertoires..."
    mkdir -p "$CONFIG_DIR"
    mkdir -p "$DATA_DIR/mail"
    mkdir -p "$DATA_DIR/state"
    info "Répertoires créés avec succès"
}

# Ajouter un compte email
add_account() {
    if [ -z "$1" ] || [ -z "$2" ]; then
        error "Usage: $0 add-account <email> <password>"
        exit 1
    fi

    EMAIL="$1"
    PASSWORD="$2"

    info "Ajout du compte $EMAIL..."
    docker exec -it mailserver-test setup email add "$EMAIL" "$PASSWORD"

    if [ $? -eq 0 ]; then
        info "Compte $EMAIL créé avec succès"
    else
        error "Erreur lors de la création du compte"
    fi
}

# Lister les comptes
list_accounts() {
    info "Liste des comptes emails :"
    docker exec -it mailserver-test setup email list
}

# Supprimer un compte
delete_account() {
    if [ -z "$1" ]; then
        error "Usage: $0 delete-account <email>"
        exit 1
    fi

    EMAIL="$1"
    info "Suppression du compte $EMAIL..."
    docker exec -it mailserver-test setup email del "$EMAIL"

    if [ $? -eq 0 ]; then
        info "Compte $EMAIL supprimé avec succès"
    else
        error "Erreur lors de la suppression du compte"
    fi
}

# Envoyer un email de test
send_test_email() {
    if [ -z "$1" ]; then
        error "Usage: $0 send-test-email <destinataire@test.local>"
        exit 1
    fi

    DEST="$1"
    info "Envoi d'un email de test à $DEST..."

    docker exec -it mailserver-test bash -c "echo 'Ceci est un email de test' | mail -s 'Test Email' $DEST"

    if [ $? -eq 0 ]; then
        info "Email envoyé avec succès"
    else
        error "Erreur lors de l'envoi de l'email"
    fi
}

# Tester la connexion IMAP
test_imap() {
    if [ -z "$1" ] || [ -z "$2" ]; then
        error "Usage: $0 test-imap <email> <password>"
        exit 1
    fi

    EMAIL="$1"
    PASSWORD="$2"

    info "Test de connexion IMAP pour $EMAIL..."

    # Utiliser openssl pour tester la connexion IMAP
    (
        sleep 1
        echo "a1 LOGIN $EMAIL $PASSWORD"
        sleep 1
        echo "a2 LIST \"\" \"*\""
        sleep 1
        echo "a3 LOGOUT"
    ) | openssl s_client -connect localhost:993 -quiet 2>/dev/null
}

# Afficher les logs
show_logs() {
    docker compose logs -f mailserver
}

# Démarrer le serveur
start() {
    info "Démarrage du serveur de mail..."
    docker compose up -d

    if [ $? -eq 0 ]; then
        info "Serveur démarré avec succès"
        info "Attente de 10 secondes pour l'initialisation..."
        sleep 10
        info "Vous pouvez maintenant créer des comptes avec: $0 add-account <email> <password>"
    else
        error "Erreur lors du démarrage du serveur"
    fi
}

# Arrêter le serveur
stop() {
    info "Arrêt du serveur de mail..."
    docker compose down
    info "Serveur arrêté"
}

# Redémarrer le serveur
restart() {
    stop
    start
}

# Afficher le statut
status() {
    docker compose ps
}

# Afficher l'aide
show_help() {
    cat << EOF
Script de gestion du serveur de mail de test

Usage: $0 <command> [arguments]

Commandes disponibles:
    init                          - Initialiser les répertoires
    start                         - Démarrer le serveur
    stop                          - Arrêter le serveur
    restart                       - Redémarrer le serveur
    status                        - Afficher le statut du serveur
    logs                          - Afficher les logs
    add-account <email> <pass>    - Ajouter un compte email
    list-accounts                 - Lister les comptes
    delete-account <email>        - Supprimer un compte
    send-test-email <dest>        - Envoyer un email de test
    test-imap <email> <pass>      - Tester la connexion IMAP
    help                          - Afficher cette aide

Exemples:
    $0 init
    $0 start
    $0 add-account test@test.local motdepasse123
    $0 send-test-email test@test.local
    $0 test-imap test@test.local motdepasse123

EOF
}

# Menu principal
case "$1" in
    init)
        init
        ;;
    start)
        start
        ;;
    stop)
        stop
        ;;
    restart)
        restart
        ;;
    status)
        status
        ;;
    logs)
        show_logs
        ;;
    add-account)
        add_account "$2" "$3"
        ;;
    list-accounts)
        list_accounts
        ;;
    delete-account)
        delete_account "$2"
        ;;
    send-test-email)
        send_test_email "$2"
        ;;
    test-imap)
        test_imap "$2" "$3"
        ;;
    help|--help|-h|"")
        show_help
        ;;
    *)
        error "Commande inconnue: $1"
        show_help
        exit 1
        ;;
esac
