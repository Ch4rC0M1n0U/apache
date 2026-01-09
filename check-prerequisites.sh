#!/bin/bash

# Script de vérification pré-déploiement Guacamole
# Police Judiciaire Fédérale - DR5-OA5

set -e

# Couleurs
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

info() { echo -e "${GREEN}[✓]${NC} $1"; }
warning() { echo -e "${YELLOW}[!]${NC} $1"; }
error() { echo -e "${RED}[✗]${NC} $1"; }
section() { echo -e "\n${BLUE}=== $1 ===${NC}"; }

ERRORS=0

section "Vérification de l'environnement Guacamole OSINT"

# Vérifier Docker
section "Docker"
if command -v docker &> /dev/null; then
    DOCKER_VERSION=$(docker --version)
    info "Docker installé: $DOCKER_VERSION"
else
    error "Docker n'est pas installé"
    ((ERRORS++))
fi

# Vérifier Docker Compose
if docker compose version &> /dev/null 2>&1; then
    COMPOSE_VERSION=$(docker compose version)
    info "Docker Compose installé: $COMPOSE_VERSION"
elif command -v docker-compose &> /dev/null; then
    COMPOSE_VERSION=$(docker-compose --version)
    info "Docker Compose (standalone) installé: $COMPOSE_VERSION"
else
    error "Docker Compose n'est pas installé"
    ((ERRORS++))
fi

# Vérifier Tailscale
section "Tailscale"
if command -v tailscale &> /dev/null; then
    info "Tailscale est installé"
    
    # Vérifier le statut
    if tailscale status &> /dev/null; then
        info "Tailscale est actif"
        
        # Obtenir l'IP Tailscale
        TAILSCALE_IP=$(tailscale ip -4 2>/dev/null)
        if [ ! -z "$TAILSCALE_IP" ]; then
            info "Adresse IP Tailscale: $TAILSCALE_IP"
            
            if [ "$TAILSCALE_IP" = "100.64.0.2" ]; then
                info "IP correspond à l'IP attendue (100.64.0.2)"
            else
                warning "IP Tailscale différente de l'IP configurée (100.64.0.2)"
                warning "Actuelle: $TAILSCALE_IP"
                warning "Vous devrez peut-être mettre à jour nginx.conf et README"
            fi
        else
            error "Impossible d'obtenir l'IP Tailscale"
            ((ERRORS++))
        fi
        
        # Afficher les peers
        echo ""
        echo "Peers Tailscale connectés:"
        tailscale status | head -10
    else
        error "Tailscale n'est pas actif"
        error "Lancez: sudo tailscale up"
        ((ERRORS++))
    fi
else
    error "Tailscale n'est pas installé"
    error "Il semble que Tailscale devrait déjà être installé sur ce serveur"
    ((ERRORS++))
fi

# Vérifier le réseau Docker osint_networks
section "Réseau Docker osint_networks"
if docker network ls | grep -q osint_networks; then
    info "Le réseau osint_networks existe"
    
    # Afficher les détails du réseau
    echo ""
    echo "Détails du réseau osint_networks:"
    docker network inspect osint_networks | grep -A 5 "Subnet\|Gateway" || true
else
    warning "Le réseau osint_networks n'existe pas"
    warning "Voulez-vous le créer maintenant? (o/n)"
    read -r response
    if [[ "$response" =~ ^[Oo]$ ]]; then
        docker network create osint_networks
        info "Réseau osint_networks créé"
    else
        error "Le réseau osint_networks est requis"
        ((ERRORS++))
    fi
fi

# Vérifier les ports disponibles
section "Ports disponibles"
REQUIRED_PORTS=(6000 6001 6010 6080 6389 6443 9050 9051)
PORTS_IN_USE=()

for port in "${REQUIRED_PORTS[@]}"; do
    if netstat -tln 2>/dev/null | grep -q ":$port " || ss -tln 2>/dev/null | grep -q ":$port "; then
        warning "Port $port est déjà utilisé"
        PORTS_IN_USE+=($port)
    else
        info "Port $port est disponible"
    fi
done

if [ ${#PORTS_IN_USE[@]} -gt 0 ]; then
    warning "Certains ports sont déjà utilisés: ${PORTS_IN_USE[*]}"
    warning "Vous devrez peut-être arrêter certains services ou modifier les ports"
fi

# Vérifier l'espace disque
section "Espace disque"
AVAILABLE_SPACE=$(df -BG /var/lib/docker | awk 'NR==2 {print $4}' | sed 's/G//')
if [ "$AVAILABLE_SPACE" -ge 50 ]; then
    info "Espace disque disponible: ${AVAILABLE_SPACE}G (suffisant)"
else
    warning "Espace disque disponible: ${AVAILABLE_SPACE}G"
    warning "Recommandé: au moins 50G"
fi

# Vérifier la RAM
section "Mémoire RAM"
TOTAL_RAM=$(free -g | awk '/^Mem:/{print $2}')
if [ "$TOTAL_RAM" -ge 8 ]; then
    info "RAM totale: ${TOTAL_RAM}G (suffisant)"
else
    warning "RAM totale: ${TOTAL_RAM}G"
    warning "Recommandé: au moins 8G (16G pour navigateurs Tor)"
fi

# Vérifier les CPU
section "CPU"
CPU_CORES=$(nproc)
if [ "$CPU_CORES" -ge 4 ]; then
    info "Nombre de CPU cores: $CPU_CORES (suffisant)"
else
    warning "Nombre de CPU cores: $CPU_CORES"
    warning "Recommandé: au moins 4 cores"
fi

# Vérifier les fichiers de configuration
section "Fichiers de configuration"
CONFIG_FILES=(
    "guacamole-docker-compose.yml"
    ".env"
    "nginx.conf"
    "torrc"
    "deploy-guacamole.sh"
    "manage-users.sh"
)

for file in "${CONFIG_FILES[@]}"; do
    if [ -f "$file" ]; then
        info "Fichier $file présent"
    else
        error "Fichier $file manquant"
        ((ERRORS++))
    fi
done

# Vérifier le fichier .env
if [ -f ".env" ]; then
    if grep -q "VotreMotDePasseSecurise123!" .env; then
        warning "Le fichier .env contient encore les mots de passe par défaut"
        warning "Pensez à les modifier avant le déploiement!"
    fi
fi

# Résumé
section "Résumé"
if [ $ERRORS -eq 0 ]; then
    echo -e "${GREEN}"
    echo "╔════════════════════════════════════════════╗"
    echo "║  ✓ Tous les prérequis sont satisfaits !   ║"
    echo "╚════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo ""
    echo "Vous pouvez lancer le déploiement avec:"
    echo "  ./deploy-guacamole.sh"
else
    echo -e "${RED}"
    echo "╔════════════════════════════════════════════╗"
    echo "║  ✗ $ERRORS erreur(s) détectée(s)              ║"
    echo "╚════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo ""
    echo "Corrigez les erreurs ci-dessus avant de déployer."
    exit 1
fi

# Informations supplémentaires
section "Informations utiles"
echo "Configuration détectée:"
echo "  - IP Tailscale: ${TAILSCALE_IP:-Non détectée}"
echo "  - Réseau Docker: osint_networks"
echo "  - Ports Guacamole: 6080 (HTTP), 6443 (HTTPS)"
echo "  - Ports navigateurs: 6001 (Firefox), 6010 (Chromium)"
echo ""
echo "Après le déploiement, accédez à Guacamole via:"
echo "  https://${TAILSCALE_IP:-100.64.0.2}:6443"
echo ""
