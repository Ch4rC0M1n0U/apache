#!/bin/bash

# Script d'installation du service systemd Guacamole
# À exécuter avec sudo

set -e

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

info() { echo -e "${GREEN}[INFO]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Vérifier les privilèges root
if [ "$EUID" -ne 0 ]; then 
    error "Ce script doit être exécuté avec sudo"
    exit 1
fi

info "Installation du service systemd Guacamole OSINT..."

# Vérifier que le répertoire existe
if [ ! -d "/opt/guacamole-osint" ]; then
    error "Le répertoire /opt/guacamole-osint n'existe pas"
    error "Déployez d'abord Guacamole avec ./deploy-guacamole.sh"
    exit 1
fi

# Copier le fichier service
info "Copie du fichier service..."
cp guacamole-osint.service /etc/systemd/system/

# Recharger systemd
info "Rechargement de systemd..."
systemctl daemon-reload

# Activer le service au démarrage
info "Activation du service au démarrage..."
systemctl enable guacamole-osint.service

info "Service installé avec succès !"
echo ""
echo "Commandes utiles:"
echo "  sudo systemctl start guacamole-osint    # Démarrer"
echo "  sudo systemctl stop guacamole-osint     # Arrêter"
echo "  sudo systemctl status guacamole-osint   # Voir l'état"
echo "  sudo systemctl restart guacamole-osint  # Redémarrer"
echo ""
echo "Le service démarrera automatiquement au prochain boot."
