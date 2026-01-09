# Commandes Rapides Guacamole OSINT
# Police Judiciaire Fédérale - DR5-OA5

## 🚀 Déploiement Initial

# 1. Vérifier les prérequis
./check-prerequisites.sh

# 2. Déployer Guacamole
./deploy-guacamole.sh

# 3. Vérifier que tout fonctionne
docker-compose -f guacamole-docker-compose.yml ps

# 4. Accéder à Guacamole
# https://100.64.0.2:6443
# Identifiants: guacadmin / guacadmin

## 👥 Gestion des Utilisateurs

# Gérer les utilisateurs (menu interactif)
./manage-users.sh

# Lister les utilisateurs
docker exec -i guacamole-postgres psql -U guacamole_user -d guacamole_db -c \
  "SELECT e.name FROM guacamole_entity e WHERE e.type = 'USER' ORDER BY e.name;"

# Changer le mot de passe admin
./manage-users.sh  # Option 4

## 🔧 Gestion des Services

### Navigateurs Standards

# Voir l'état
docker-compose -f guacamole-docker-compose.yml ps

# Démarrer tous les services
docker-compose -f guacamole-docker-compose.yml up -d

# Arrêter tous les services
docker-compose -f guacamole-docker-compose.yml down

# Redémarrer un service spécifique
docker-compose -f guacamole-docker-compose.yml restart firefox-osint
docker-compose -f guacamole-docker-compose.yml restart chromium-osint
docker-compose -f guacamole-docker-compose.yml restart guacamole

# Voir les logs
docker-compose -f guacamole-docker-compose.yml logs -f
docker-compose -f guacamole-docker-compose.yml logs -f firefox-osint

### Navigateurs avec Tor (optionnel)

# Démarrer les navigateurs Tor
docker-compose -f guacamole-tor-browsers.yml up -d

# Voir l'état
docker-compose -f guacamole-tor-browsers.yml ps

# Redémarrer Firefox Tor
docker-compose -f guacamole-tor-browsers.yml restart firefox-tor

# Vérifier Tor
docker logs tor-proxy

# Tester le circuit Tor
docker exec firefox-tor curl --socks5 tor-proxy:9050 https://check.torproject.org

# Arrêter les navigateurs Tor
docker-compose -f guacamole-tor-browsers.yml down

## 🔍 Monitoring et Diagnostics

# Voir qui est connecté actuellement
docker logs guacamole 2>&1 | grep "User \"" | grep "logged in" | tail -20

# Historique des connexions (dernières 24h)
docker exec -i guacamole-postgres psql -U guacamole_user -d guacamole_db -c \
  "SELECT ch.username, c.connection_name, ch.start_date, ch.end_date 
   FROM guacamole_connection_history ch 
   JOIN guacamole_connection c ON ch.connection_id = c.connection_id 
   WHERE ch.start_date > NOW() - INTERVAL '24 hours' 
   ORDER BY ch.start_date DESC LIMIT 20;"

# Sessions actives
docker exec -i guacamole-postgres psql -U guacamole_user -d guacamole_db -c \
  "SELECT ch.username, c.connection_name, ch.start_date 
   FROM guacamole_connection_history ch 
   JOIN guacamole_connection c ON ch.connection_id = c.connection_id 
   WHERE ch.end_date IS NULL;"

# Utilisation des ressources
docker stats

# Espace disque des volumes
docker system df -v

# Logs Nginx (dernières erreurs)
docker logs nginx-guacamole 2>&1 | grep -i error | tail -20

## 🧹 Nettoyage et Maintenance

# Effacer une session de navigateur (redémarrer le conteneur)
docker-compose -f guacamole-docker-compose.yml restart firefox-osint

# Nettoyer les téléchargements
rm -rf firefox-downloads/*
rm -rf chromium-downloads/*

# Nettoyer les images Docker inutilisées
docker image prune -a

# Nettoyer tout Docker (ATTENTION: supprime tout ce qui est inutilisé)
docker system prune -a --volumes

## 💾 Sauvegarde

# Sauvegarder la base de données
docker exec guacamole-postgres pg_dump -U guacamole_user guacamole_db > \
  backup-guacamole-$(date +%Y%m%d-%H%M%S).sql

# Sauvegarder les configurations
tar czf guacamole-config-$(date +%Y%m%d).tar.gz \
  guacamole-home/ \
  .env \
  nginx.conf \
  torrc

# Restaurer la base de données
docker exec -i guacamole-postgres psql -U guacamole_user -d guacamole_db < backup-guacamole-YYYYMMDD.sql

## 🔄 Mise à Jour

# Sauvegarder avant mise à jour
docker exec guacamole-postgres pg_dump -U guacamole_user guacamole_db > backup-avant-maj.sql

# Mettre à jour les images
docker-compose -f guacamole-docker-compose.yml pull
docker-compose -f guacamole-docker-compose.yml up -d

# Mettre à jour les navigateurs Tor
docker-compose -f guacamole-tor-browsers.yml pull
docker-compose -f guacamole-tor-browsers.yml up -d

## 🔧 Dépannage

### Problème: Service ne démarre pas

# Voir les logs détaillés
docker-compose -f guacamole-docker-compose.yml logs SERVICE_NAME

# Redémarrer le service
docker-compose -f guacamole-docker-compose.yml restart SERVICE_NAME

# Recréer le service
docker-compose -f guacamole-docker-compose.yml up -d --force-recreate SERVICE_NAME

### Problème: Réseau Docker

# Vérifier que le réseau osint_networks existe
docker network inspect osint_networks

# Recréer le réseau (ATTENTION: arrête les services)
docker-compose -f guacamole-docker-compose.yml down
docker network rm osint_networks
docker network create osint_networks
docker-compose -f guacamole-docker-compose.yml up -d

### Problème: Connexion VNC échoue

# Vérifier que le conteneur écoute sur le port VNC
docker exec firefox-osint netstat -tlnp | grep 3000

# Ping depuis Guacamole vers le navigateur
docker exec guacamole ping firefox-osint

# Redémarrer le navigateur
docker-compose -f guacamole-docker-compose.yml restart firefox-osint

### Problème: Mot de passe oublié

# Réinitialiser le mot de passe admin à "guacadmin"
docker exec -i guacamole-postgres psql -U guacamole_user -d guacamole_db << 'EOF'
UPDATE guacamole_user 
SET password_hash = decode('CA458A7D494E3BE824F5E1E175A1556C0F8EEF2C2D7DF3633BEC4A29C4411960', 'hex'),
    password_salt = decode('FE24ADC5E11E2B25288D1704ABE67A79E342ECC26064CE69C5B3177795A82264', 'hex'),
    password_date = CURRENT_TIMESTAMP
WHERE entity_id = (SELECT entity_id FROM guacamole_entity WHERE name = 'guacadmin' AND type = 'USER');
EOF

## 📊 Accès Rapides

# Via Tailscale
Guacamole HTTPS:     https://100.64.0.2:6443
Guacamole HTTP:      http://100.64.0.2:6080/guacamole

Firefox standard:    http://100.64.0.2:6001
Chromium standard:   http://100.64.0.2:6010
Windows Desktop:     rdp://100.64.0.2:6389

# Avec Tor (si activé)
Firefox Tor:         http://100.64.0.2:6030
Chromium Tor:        http://100.64.0.2:6050
Brave:               http://100.64.0.2:6060
Opera:               http://100.64.0.2:6070

## 🔐 Sécurité

# Voir les tentatives de connexion échouées
docker logs guacamole 2>&1 | grep -i "authentication failure"

# Voir les connexions réussies des dernières 24h
docker logs guacamole 2>&1 | grep "User \"" | grep "logged in" | \
  awk -v date="$(date -d '24 hours ago' '+%Y-%m-%d')" '$0 > date'

# Vérifier la configuration Tailscale
tailscale status
tailscale ip -4

# Vérifier les règles pare-feu UFW
sudo ufw status verbose

## 📁 Emplacements Importants

Répertoire principal:     /opt/guacamole-osint/
Base de données:          Volume Docker guacamole-db-data
Téléchargements Firefox:  ./firefox-downloads/
Téléchargements Chromium: ./chromium-downloads/
Configuration Nginx:      ./nginx.conf
Certificats SSL:          ./ssl/
Configuration Tor:        ./torrc

## 🆘 Aide

# Voir ce fichier
cat COMMANDES-RAPIDES.md

# Voir le README complet
cat README-GUACAMOLE.md

# Contacter l'admin système DR5-OA5
