#!/bin/bash

# Script de gestion des utilisateurs Guacamole
# Police Judiciaire Fédérale - DR5-OA5

set -e

# Couleurs
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

info() { echo -e "${GREEN}[INFO]${NC} $1"; }
warning() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Fonction pour hasher le mot de passe
hash_password() {
    local password=$1
    echo -n "$password" | openssl dgst -sha256 -binary | openssl base64
}

# Fonction pour créer un utilisateur
create_user() {
    local username=$1
    local password=$2
    local fullname=$3
    
    info "Création de l'utilisateur $username..."
    
    # Hasher le mot de passe
    local password_hash=$(hash_password "$password")
    local password_salt=$(openssl rand -base64 32)
    
    # Se connecter à la base de données
    docker exec -i guacamole-postgres psql -U guacamole_user -d guacamole_db << EOF
-- Créer l'entité
INSERT INTO guacamole_entity (name, type) 
VALUES ('$username', 'USER')
ON CONFLICT (name, type) DO NOTHING;

-- Créer l'utilisateur
DO \$\$
DECLARE
    entity_id_var INTEGER;
BEGIN
    SELECT entity_id INTO entity_id_var FROM guacamole_entity WHERE name = '$username' AND type = 'USER';
    
    INSERT INTO guacamole_user (entity_id, password_hash, password_salt, password_date)
    VALUES (entity_id_var, decode('$password_hash', 'base64'), decode('$password_salt', 'base64'), CURRENT_TIMESTAMP)
    ON CONFLICT (entity_id) DO UPDATE 
    SET password_hash = decode('$password_hash', 'base64'),
        password_salt = decode('$password_salt', 'base64'),
        password_date = CURRENT_TIMESTAMP;
END \$\$;
EOF
    
    info "Utilisateur $username créé avec succès ✓"
}

# Fonction pour donner les permissions
grant_permissions() {
    local username=$1
    
    info "Attribution des permissions à $username..."
    
    docker exec -i guacamole-postgres psql -U guacamole_user -d guacamole_db << EOF
DO \$\$
DECLARE
    entity_id_var INTEGER;
    firefox_id INTEGER;
    chromium_id INTEGER;
    windows_id INTEGER;
    group_id INTEGER;
BEGIN
    -- Récupérer l'ID de l'utilisateur
    SELECT entity_id INTO entity_id_var FROM guacamole_entity WHERE name = '$username' AND type = 'USER';
    
    -- Récupérer les IDs des connexions
    SELECT connection_id INTO firefox_id FROM guacamole_connection WHERE connection_name = 'Firefox OSINT';
    SELECT connection_id INTO chromium_id FROM guacamole_connection WHERE connection_name = 'Chromium OSINT';
    SELECT connection_id INTO windows_id FROM guacamole_connection WHERE connection_name = 'Windows Desktop';
    SELECT connection_group_id INTO group_id FROM guacamole_connection_group WHERE connection_group_name = 'OSINT Browsers';
    
    -- Donner les permissions de lecture sur les connexions
    INSERT INTO guacamole_connection_permission (entity_id, connection_id, permission)
    VALUES 
        (entity_id_var, firefox_id, 'READ'),
        (entity_id_var, chromium_id, 'READ'),
        (entity_id_var, windows_id, 'READ')
    ON CONFLICT DO NOTHING;
    
    -- Permission sur le groupe
    INSERT INTO guacamole_connection_group_permission (entity_id, connection_group_id, permission)
    VALUES (entity_id_var, group_id, 'READ')
    ON CONFLICT DO NOTHING;
END \$\$;
EOF
    
    info "Permissions attribuées avec succès ✓"
}

# Fonction pour lister les utilisateurs
list_users() {
    info "Liste des utilisateurs Guacamole :"
    docker exec -i guacamole-postgres psql -U guacamole_user -d guacamole_db << EOF
SELECT e.name as username, u.password_date as created_date
FROM guacamole_entity e
JOIN guacamole_user u ON e.entity_id = u.entity_id
WHERE e.type = 'USER'
ORDER BY e.name;
EOF
}

# Fonction pour supprimer un utilisateur
delete_user() {
    local username=$1
    
    warning "Suppression de l'utilisateur $username..."
    
    docker exec -i guacamole-postgres psql -U guacamole_user -d guacamole_db << EOF
DO \$\$
DECLARE
    entity_id_var INTEGER;
BEGIN
    SELECT entity_id INTO entity_id_var FROM guacamole_entity WHERE name = '$username' AND type = 'USER';
    
    -- Supprimer les permissions
    DELETE FROM guacamole_connection_permission WHERE entity_id = entity_id_var;
    DELETE FROM guacamole_connection_group_permission WHERE entity_id = entity_id_var;
    DELETE FROM guacamole_sharing_profile_permission WHERE entity_id = entity_id_var;
    DELETE FROM guacamole_system_permission WHERE entity_id = entity_id_var;
    DELETE FROM guacamole_user_permission WHERE entity_id = entity_id_var OR affected_user_id = entity_id_var;
    
    -- Supprimer l'utilisateur
    DELETE FROM guacamole_user WHERE entity_id = entity_id_var;
    DELETE FROM guacamole_entity WHERE entity_id = entity_id_var;
END \$\$;
EOF
    
    info "Utilisateur $username supprimé ✓"
}

# Menu principal
show_menu() {
    echo ""
    echo "================================"
    echo "Gestion des utilisateurs Guacamole"
    echo "================================"
    echo "1. Créer un utilisateur"
    echo "2. Lister les utilisateurs"
    echo "3. Supprimer un utilisateur"
    echo "4. Changer le mot de passe admin"
    echo "5. Quitter"
    echo ""
}

# Vérifier que les conteneurs sont en cours d'exécution
if ! docker ps | grep -q guacamole-postgres; then
    error "Le conteneur PostgreSQL n'est pas en cours d'exécution."
    error "Lancez d'abord: ./deploy-guacamole.sh"
    exit 1
fi

# Boucle principale
while true; do
    show_menu
    read -p "Choisissez une option: " choice
    
    case $choice in
        1)
            read -p "Nom d'utilisateur: " username
            read -sp "Mot de passe: " password
            echo ""
            read -p "Nom complet (optionnel): " fullname
            
            create_user "$username" "$password" "$fullname"
            grant_permissions "$username"
            ;;
        2)
            list_users
            ;;
        3)
            read -p "Nom d'utilisateur à supprimer: " username
            read -p "Êtes-vous sûr ? (oui/non): " confirm
            if [ "$confirm" = "oui" ]; then
                delete_user "$username"
            else
                warning "Suppression annulée"
            fi
            ;;
        4)
            read -p "Nouveau mot de passe pour guacadmin: " newpass
            create_user "guacadmin" "$newpass" "Administrator"
            info "Mot de passe admin changé ✓"
            ;;
        5)
            info "Au revoir !"
            exit 0
            ;;
        *)
            error "Option invalide"
            ;;
    esac
done
