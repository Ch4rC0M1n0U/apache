# Apache Guacamole - Configuration OSINT
## Police Judiciaire Fédérale - DR5-OA5

Configuration complète d'Apache Guacamole avec navigateurs isolés pour investigations OSINT.

---

## 📋 Vue d'ensemble

Cette configuration fournit un accès centralisé et sécurisé via Tailscale à des environnements de navigation isolés pour les investigations OSINT.

### Environnements de navigation isolés

**Navigateurs standard :**
- **Firefox** (port 6001) - Navigateur standard pour investigations générales
- **Chromium Ungoogled** (port 6010) - Version dégooglée de Chrome
- **Windows Desktop** (port 6389) - Environnement Windows via XRDP

**Navigateurs avec Tor (optionnel) :**
- **Firefox + Tor** (port 6030) - Navigation anonyme via réseau Tor
- **Chromium + Tor** (port 6050) - Chrome avec proxy Tor
- **Tor Browser** (port 6040) - Navigateur Tor officiel
- **Brave Browser** (port 6060) - Alternative privacy-focused
- **Opera Browser** (port 6070) - Diversité d'empreintes navigateur

### Fonctionnalités

- ✅ Accès via navigateur web (clientless) via Tailscale
- ✅ Sessions isolées par utilisateur
- ✅ Enregistrement des sessions (optionnel)
- ✅ Partage de fichiers entre environnements
- ✅ Accès multi-utilisateurs concurrent
- ✅ Intégration avec Tailscale (100.64.0.2)
- ✅ Chiffrement SSL/TLS
- ✅ Gestion des utilisateurs et permissions
- ✅ Isolation réseau via `osint_networks`

---

## 🔧 Prérequis

### Système
- Serveur Linux (Ubuntu 20.04+ recommandé)
- Minimum 4 CPU cores
- Minimum 8 GB RAM (16 GB recommandé pour navigateurs Tor)
- 50 GB d'espace disque libre
- Docker 20.10+
- Docker Compose 2.0+

### Réseau
- **Tailscale déjà installé et configuré** (100.64.0.2)
- Réseau Docker `osint_networks` existant
- Ports disponibles : 6000-6080, 6389, 6443, 9050-9051

### Configuration actuelle
```bash
# Vérifier Tailscale
tailscale status

# Vérifier le réseau Docker
docker network ls | grep osint_networks
```

---

## 📦 Installation

### 1. Préparer le répertoire de travail

```bash
# Créer le répertoire de travail
mkdir -p /opt/guacamole-osint
cd /opt/guacamole-osint

# Copier tous les fichiers de configuration
```

### 2. Vérifier le réseau Docker

```bash
# Vérifier que le réseau osint_networks existe
docker network inspect osint_networks

# Si le réseau n'existe pas, le créer
docker network create osint_networks
```

### 3. Rendre les scripts exécutables

```bash
chmod +x deploy-guacamole.sh
chmod +x generate-sql-schema.sh
chmod +x manage-users.sh
```

### 4. Configurer les variables d'environnement

```bash
# Éditer le fichier .env
nano .env

# Modifier au minimum :
# - GUAC_DB_PASSWORD (mot de passe base de données)
# - FIREFOX_PASSWORD (mot de passe conteneur Firefox)
# - CHROMIUM_PASSWORD (mot de passe conteneur Chromium)
```

### 5. Lancer le déploiement

```bash
./deploy-guacamole.sh
```

---

## ⚙️ Configuration

### Première connexion à Guacamole

1. **Via Tailscale** : `https://100.64.0.2:6443` ou `http://100.64.0.2:6080/guacamole`
2. Identifiants par défaut :
   - **Username:** `guacadmin`
   - **Password:** `guacadmin`
3. **⚠️ IMPORTANT:** Changez immédiatement le mot de passe !

### Changer le mot de passe admin

```bash
./manage-users.sh
# Choisir l'option 4
```

### Créer des utilisateurs pour l'équipe

```bash
./manage-users.sh
# Choisir l'option 1
# Suivre les instructions
```

### Configuration automatique des connexions

```bash
# Appliquer les connexions pré-configurées
docker exec -i guacamole-postgres psql -U guacamole_user -d guacamole_db < setup-connections.sql
```

### Configuration manuelle via l'interface

#### Configuration Firefox OSINT

1. Settings → Connections → New Connection
2. **Name:** Firefox OSINT
3. **Protocol:** VNC
4. **Network:**
   - Hostname: `firefox-osint`
   - Port: `3000`
5. **Display:** Activer "Recording" si nécessaire

#### Configuration Chromium OSINT

- **Name:** Chromium OSINT
- **Protocol:** VNC
- **Hostname:** `chromium-osint`
- **Port:** `3000`

#### Configuration Windows Desktop

- **Name:** Windows Desktop
- **Protocol:** RDP
- **Hostname:** `xrdp-desktop`
- **Port:** `3389`
- **Username:** `root`
- **Password:** `root`
- **Security mode:** Any

---

## 🚀 Utilisation

### Accès aux environnements via Tailscale

#### Via Guacamole (Recommandé)
```
https://100.64.0.2:6443
```
1. Connectez-vous avec vos identifiants
2. Cliquez sur la connexion souhaitée
3. Le navigateur/desktop s'ouvre dans votre navigateur web

#### Accès direct aux conteneurs (pour tests)
```
Firefox standard:      http://100.64.0.2:6001
Chromium standard:     http://100.64.0.2:6010
Firefox + Tor:         http://100.64.0.2:6030
Chromium + Tor:        http://100.64.0.2:6050
Brave:                 http://100.64.0.2:6060
Opera:                 http://100.64.0.2:6070
```

### Activer les navigateurs avec Tor (optionnel)

```bash
cd /opt/guacamole-osint

# Démarrer les navigateurs avec Tor
docker-compose -f guacamole-tor-browsers.yml up -d

# Vérifier l'état
docker-compose -f guacamole-tor-browsers.yml ps
```

### Partage de fichiers

Les téléchargements sont automatiquement sauvegardés dans :
```
/opt/guacamole-osint/firefox-downloads/
/opt/guacamole-osint/chromium-downloads/
/opt/guacamole-osint/firefox-tor-downloads/
/opt/guacamole-osint/chromium-tor-downloads/
```

---

## 🔐 Sécurité

### Restriction d'accès Tailscale

La configuration Nginx est déjà configurée pour **accepter uniquement** les connexions depuis Tailscale (100.64.0.0/10).

```nginx
# Dans nginx.conf (déjà configuré)
allow 100.64.0.0/10;
deny all;
```

### Bonnes pratiques

1. **Certificats SSL en production**
   ```bash
   # Générer avec Let's Encrypt
   certbot certonly --standalone -d guacamole.votredomaine.com
   
   # Copier les certificats
   cp /etc/letsencrypt/live/guacamole.votredomaine.com/fullchain.pem ./ssl/certificate.crt
   cp /etc/letsencrypt/live/guacamole.votredomaine.com/privkey.pem ./ssl/private.key
   
   # Redémarrer
   docker-compose -f guacamole-docker-compose.yml restart nginx-guacamole
   ```

2. **Changer tous les mots de passe par défaut**

3. **Activer l'authentification à deux facteurs**
   - Settings → Preferences → TOTP dans Guacamole

4. **Sauvegardes régulières**
   ```bash
   # Sauvegarder la base de données
   docker exec guacamole-postgres pg_dump -U guacamole_user guacamole_db > backup-$(date +%Y%m%d).sql
   ```

### Configuration pare-feu UFW

```bash
# Bloquer tout par défaut
ufw default deny incoming
ufw default allow outgoing

# Autoriser SSH
ufw allow 22/tcp

# Les ports Guacamole sont accessibles uniquement via Tailscale
# Tailscale gère le pare-feu automatiquement
# Pas besoin d'ouvrir les ports 6000+ publiquement

# Activer le pare-feu
ufw enable
```

### Logs et audit

```bash
# Connexions utilisateurs
docker logs guacamole | grep "User \"" | grep "logged in"

# Logs Nginx
docker logs nginx-guacamole

# Logs navigateurs
docker logs firefox-osint
docker logs chromium-osint
```

---

## 🛠️ Maintenance

### Commandes utiles

```bash
# Navigateurs standard
docker-compose -f guacamole-docker-compose.yml ps
docker-compose -f guacamole-docker-compose.yml logs -f
docker-compose -f guacamole-docker-compose.yml restart
docker-compose -f guacamole-docker-compose.yml down

# Navigateurs Tor
docker-compose -f guacamole-tor-browsers.yml ps
docker-compose -f guacamole-tor-browsers.yml logs -f tor-proxy
docker-compose -f guacamole-tor-browsers.yml restart firefox-tor
```

### Mise à jour des images

```bash
# Sauvegarder d'abord
docker exec guacamole-postgres pg_dump -U guacamole_user guacamole_db > backup-maj.sql

# Mettre à jour
docker-compose -f guacamole-docker-compose.yml pull
docker-compose -f guacamole-docker-compose.yml up -d

# Navigateurs Tor (si utilisés)
docker-compose -f guacamole-tor-browsers.yml pull
docker-compose -f guacamole-tor-browsers.yml up -d
```

### Monitoring

```bash
# Utilisation des ressources
docker stats

# Espace disque
df -h /var/lib/docker

# Connexions actives Guacamole
docker exec guacamole-postgres psql -U guacamole_user -d guacamole_db -c \
  "SELECT c.connection_name, ch.username, ch.start_date 
   FROM guacamole_connection_history ch 
   JOIN guacamole_connection c ON ch.connection_id = c.connection_id 
   WHERE ch.end_date IS NULL;"
```

---

## 🐛 Dépannage

### Problème : Impossible de se connecter via Tailscale

```bash
# Vérifier l'IP Tailscale
ip addr show tailscale0

# Vérifier que les services écoutent
netstat -tlnp | grep 6080
netstat -tlnp | grep 6443

# Vérifier les routes Tailscale
tailscale status
```

### Problème : Erreur "network osint_networks not found"

```bash
# Créer le réseau
docker network create osint_networks

# Redémarrer les services
docker-compose -f guacamole-docker-compose.yml up -d
```

### Problème : Les connexions VNC ne fonctionnent pas

```bash
# Vérifier la résolution DNS entre conteneurs
docker exec guacamole ping firefox-osint

# Vérifier les ports VNC
docker exec firefox-osint netstat -tlnp | grep 3000

# Redémarrer le navigateur
docker-compose -f guacamole-docker-compose.yml restart firefox-osint
```

### Problème : Tor ne fonctionne pas

```bash
# Vérifier le proxy Tor
docker logs tor-proxy

# Tester le circuit Tor
docker exec firefox-tor curl --socks5 tor-proxy:9050 https://check.torproject.org

# Redémarrer Tor
docker-compose -f guacamole-tor-browsers.yml restart tor-proxy
```

### Problème : Performance lente

```bash
# Augmenter la mémoire des navigateurs
# Éditer docker-compose.yml :
# mem_limit: 4g

# Vérifier les ressources
docker stats

# Nettoyer Docker
docker system prune -a
```

---

## 📊 Architecture réseau

```
Tailscale VPN (100.64.0.0/10)
    │
    ├─ 100.64.0.2 (Serveur OSINT)
    │
    └─ Docker Network: osint_networks
         │
         ├─ nginx-guacamole (ports 6000, 6443)
         ├─ guacamole (port 6080)
         ├─ guacd
         ├─ guacamole-postgres
         │
         ├─ firefox-osint (port 6001)
         ├─ chromium-osint (port 6010)
         ├─ xrdp-desktop (port 6389)
         │
         └─ Tor Stack (optionnel)
              ├─ tor-proxy (ports 9050, 9051)
              ├─ firefox-tor (port 6030)
              ├─ chromium-tor (port 6050)
              ├─ brave-browser (port 6060)
              └─ opera-browser (port 6070)
```

---

## 📝 Notes pour l'équipe

### Bonnes pratiques OSINT

1. **Isolation des sessions** : Utilisez un navigateur différent pour chaque cible/enquête
2. **Effacement des traces** : Redémarrez le conteneur après chaque session sensible
3. **Tor pour anonymat** : Utilisez les navigateurs Tor pour les recherches nécessitant l'anonymat
4. **Sauvegarde des preuves** : Les téléchargements sont sauvegardés automatiquement

### Commandes rapides

```bash
# Redémarrer un navigateur (efface la session)
docker-compose -f guacamole-docker-compose.yml restart firefox-osint

# Créer un nouvel utilisateur
./manage-users.sh

# Voir qui est connecté
docker logs guacamole | grep "logged in" | tail -20
```

---

## 🆘 Support

Pour toute question ou problème :
1. Consultez les logs : `docker-compose logs -f`
2. Vérifiez l'état des conteneurs : `docker-compose ps`
3. Contactez l'administrateur système DR5-OA5

---

**Version:** 1.0  
**Dernière mise à jour:** $(date +%Y-%m-%d)  
**Police Judiciaire Fédérale - DR5-OA5**
