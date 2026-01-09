#!/bin/bash

# Script de déploiement Apache Guacamole pour OSINT
# Police Judiciaire Fédérale - DR5-OA5

set -e

echo "================================================"
echo "Déploiement Apache Guacamole pour OSINT"
echo "================================================"
echo ""

# Couleurs pour l'affichage
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Fonction pour afficher les messages
info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Vérifier que Docker est installé
if ! command -v docker &> /dev/null; then
    error "Docker n'est pas installé. Veuillez l'installer d'abord."
    exit 1
fi

if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
    error "Docker Compose n'est pas installé. Veuillez l'installer d'abord."
    exit 1
fi

info "Docker et Docker Compose sont installés ✓"

# Créer les répertoires nécessaires
info "Création de la structure de répertoires..."
mkdir -p guacamole-home
mkdir -p firefox-downloads
mkdir -p chromium-downloads
mkdir -p windows-apps
mkdir -p ssl

# Vérifier si le fichier .env existe
if [ ! -f .env ]; then
    warning "Le fichier .env n'existe pas. Création avec des valeurs par défaut..."
    cat > .env << EOF
# Configuration Apache Guacamole
GUAC_DB_PASSWORD=$(openssl rand -base64 32)

# Firefox credentials
FIREFOX_USER=osint_ff
FIREFOX_PASSWORD=$(openssl rand -base64 24)

# Chromium credentials
CHROMIUM_USER=osint_chrome
CHROMIUM_PASSWORD=$(openssl rand -base64 24)

# Timezone
TZ=Europe/Brussels

# Domaine
DOMAIN=guacamole.local
EOF
    warning "Fichier .env créé avec des mots de passe aléatoires. Vérifiez et modifiez si nécessaire."
fi

# Générer le schéma SQL si nécessaire
if [ ! -f initdb.sql ]; then
    info "Génération du schéma SQL Guacamole..."
    docker run --rm guacamole/guacamole /opt/guacamole/bin/initdb.sh --postgres > initdb.sql
    info "Schéma SQL généré ✓"
else
    info "Le schéma SQL existe déjà ✓"
fi

# Générer des certificats SSL auto-signés si nécessaire
if [ ! -f ssl/certificate.crt ] || [ ! -f ssl/private.key ]; then
    info "Génération de certificats SSL auto-signés..."
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout ssl/private.key \
        -out ssl/certificate.crt \
        -subj "/C=BE/ST=Brussels/L=Brussels/O=PJF/OU=OSINT/CN=guacamole.local"
    info "Certificats SSL générés ✓"
    warning "⚠️  Ce sont des certificats auto-signés. Pour la production, utilisez Let's Encrypt ou vos propres certificats."
else
    info "Les certificats SSL existent déjà ✓"
fi

# Arrêter les conteneurs existants
info "Arrêt des conteneurs existants (si présents)..."
docker-compose -f guacamole-docker-compose.yml down 2>/dev/null || true

# Démarrer les services
info "Démarrage des services Docker..."
docker-compose -f guacamole-docker-compose.yml up -d

# Attendre que les services démarrent
info "Attente du démarrage des services (30 secondes)..."
sleep 30

# Vérifier l'état des services
info "Vérification de l'état des services..."
docker-compose -f guacamole-docker-compose.yml ps

echo ""
echo "================================================"
echo -e "${GREEN}Déploiement terminé !${NC}"
echo "================================================"
echo ""
echo "Accès aux services :"
echo "-------------------"
echo "⚠️  Accès UNIQUEMENT via Tailscale (100.64.0.0/10)"
echo ""
echo "• Guacamole (via HTTPS): https://100.64.0.2:6443"
echo "  Identifiants par défaut: guacadmin / guacadmin"
echo "  ⚠️  Changez le mot de passe immédiatement !"
echo ""
echo "• Guacamole (direct): http://100.64.0.2:6080/guacamole"
echo "• Firefox: http://100.64.0.2:6001"
echo "• Chromium: http://100.64.0.2:6010"
echo "• XRDP Desktop: rdp://100.64.0.2:6389"
echo ""
echo "Configuration des connexions dans Guacamole :"
echo "-------------------------------------------"
echo "1. Connectez-vous à Guacamole"
echo "2. Allez dans Paramètres > Connexions"
echo "3. Créez les connexions suivantes :"
echo ""
echo "   Firefox:"
echo "   - Protocole: VNC"
echo "   - Hôte: firefox-osint"
echo "   - Port: 3000"
echo ""
echo "   Chromium:"
echo "   - Protocole: VNC"
echo "   - Hôte: chromium-osint"
echo "   - Port: 3000"
echo ""
echo "   Windows Desktop:"
echo "   - Protocole: RDP"
echo "   - Hôte: xrdp-desktop"
echo "   - Port: 3389"
echo ""
echo "Commandes utiles :"
echo "------------------"
echo "• Voir les logs: docker-compose -f guacamole-docker-compose.yml logs -f"
echo "• Redémarrer: docker-compose -f guacamole-docker-compose.yml restart"
echo "• Arrêter: docker-compose -f guacamole-docker-compose.yml down"
echo ""
echo "Configuration pare-feu recommandée :"
echo "------------------------------------"
echo "Les services sont accessibles uniquement via Tailscale."
echo "Le réseau osint_networks est utilisé pour l'isolation."
echo ""
