# 🚀 Guide de Démarrage Rapide - Guacamole OSINT
## Police Judiciaire Fédérale - DR5-OA5

---

## Installation en 5 étapes

### 1️⃣ Transférer les fichiers sur votre serveur

```bash
# Sur le serveur (100.64.0.2)
mkdir -p /opt/guacamole-osint
cd /opt/guacamole-osint

# Transférer tous les fichiers dans ce répertoire
```

### 2️⃣ Vérifier les prérequis

```bash
cd /opt/guacamole-osint
chmod +x *.sh
./check-prerequisites.sh
```

**✅ Ce script vérifie :**
- Docker et Docker Compose
- Tailscale (100.64.0.2)
- Réseau Docker `osint_networks`
- Ports disponibles
- Ressources système

### 3️⃣ Configurer les mots de passe

```bash
nano .env
# Modifier TOUTES les variables GUAC_DB_PASSWORD, FIREFOX_PASSWORD, etc.
```

⚠️ **IMPORTANT** : Ne laissez pas les mots de passe par défaut !

### 4️⃣ Déployer Guacamole

```bash
./deploy-guacamole.sh
```

**Ce script va :**
- ✅ Créer la structure de répertoires
- ✅ Générer les certificats SSL auto-signés
- ✅ Initialiser la base de données PostgreSQL
- ✅ Démarrer tous les conteneurs Docker
- ✅ Afficher les URLs d'accès

### 5️⃣ Première connexion

1. **Ouvrir dans votre navigateur** (via Tailscale) :
   ```
   https://100.64.0.2:6443
   ```

2. **Se connecter avec** :
   - Username: `guacadmin`
   - Password: `guacadmin`

3. **⚠️ IMMÉDIATEMENT changer le mot de passe** :
   ```bash
   ./manage-users.sh
   # Choisir option 4
   ```

4. **Créer des utilisateurs pour l'équipe** :
   ```bash
   ./manage-users.sh
   # Choisir option 1
   ```

---

## 🎯 Accès rapides (via Tailscale)

| Service | URL |
|---------|-----|
| **Guacamole (HTTPS)** | `https://100.64.0.2:6443` |
| **Guacamole (HTTP)** | `http://100.64.0.2:6080/guacamole` |
| Firefox | `http://100.64.0.2:6001` |
| Chromium | `http://100.64.0.2:6010` |
| Windows Desktop | `rdp://100.64.0.2:6389` |

---

## 🔧 Navigation dans Guacamole

Une fois connecté à Guacamole :

1. **Cliquez sur votre nom** (en haut à droite) → **Settings**
2. **Allez dans Connections** → **New Connection**
3. **Créez les connexions** :

### Firefox OSINT
- Protocol: `VNC`
- Hostname: `firefox-osint`
- Port: `3000`

### Chromium OSINT
- Protocol: `VNC`
- Hostname: `chromium-osint`
- Port: `3000`

### Windows Desktop
- Protocol: `RDP`
- Hostname: `xrdp-desktop`
- Port: `3389`
- Username: `root`
- Password: `root`

**Ou en automatique** :
```bash
docker exec -i guacamole-postgres psql -U guacamole_user -d guacamole_db < setup-connections.sql
```

---

## 🌐 Activer Tor (Optionnel)

Si vous avez besoin de navigateurs avec Tor :

```bash
cd /opt/guacamole-osint
docker-compose -f guacamole-tor-browsers.yml up -d
```

**Accès :**
- Firefox + Tor: `http://100.64.0.2:6030`
- Chromium + Tor: `http://100.64.0.2:6050`
- Brave: `http://100.64.0.2:6060`
- Opera: `http://100.64.0.2:6070`

---

## 🔄 Commandes de base

```bash
# Voir l'état des services
docker-compose -f guacamole-docker-compose.yml ps

# Voir les logs
docker-compose -f guacamole-docker-compose.yml logs -f

# Redémarrer un navigateur (efface la session)
docker-compose -f guacamole-docker-compose.yml restart firefox-osint

# Arrêter tous les services
docker-compose -f guacamole-docker-compose.yml down

# Démarrer tous les services
docker-compose -f guacamole-docker-compose.yml up -d
```

---

## 🤖 Démarrage automatique au boot

```bash
sudo ./install-systemd-service.sh
```

Puis :
```bash
sudo systemctl enable guacamole-osint
sudo systemctl start guacamole-osint
```

---

## 📚 Documentation complète

- **README complet** : `README-GUACAMOLE.md`
- **Commandes rapides** : `COMMANDES-RAPIDES.md`
- **Scripts disponibles** :
  - `check-prerequisites.sh` - Vérifier l'environnement
  - `deploy-guacamole.sh` - Déployer Guacamole
  - `manage-users.sh` - Gérer les utilisateurs
  - `install-systemd-service.sh` - Service systemd

---

## 🆘 Problèmes courants

### "Impossible de se connecter"
```bash
# Vérifier que tous les conteneurs sont démarrés
docker-compose -f guacamole-docker-compose.yml ps

# Vérifier Tailscale
tailscale status
```

### "Réseau osint_networks not found"
```bash
docker network create osint_networks
docker-compose -f guacamole-docker-compose.yml up -d
```

### "Port déjà utilisé"
```bash
# Voir ce qui utilise les ports
netstat -tlnp | grep -E "6080|6443"

# Arrêter les services conflictuels ou modifier les ports
```

---

## 📞 Support

**Pour toute question :**
1. Consultez `README-GUACAMOLE.md`
2. Consultez `COMMANDES-RAPIDES.md`
3. Contactez l'administrateur système DR5-OA5

---

**Version:** 1.0  
**Police Judiciaire Fédérale - DR5-OA5**  
**Configuration adaptée pour Tailscale (100.64.0.2) et réseau osint_networks**
