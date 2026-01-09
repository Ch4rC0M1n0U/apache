#!/bin/bash
# Script pour générer le schéma SQL initial de Guacamole

echo "Génération du schéma SQL pour Guacamole..."

# Créer un conteneur temporaire pour extraire les scripts SQL
docker run --rm guacamole/guacamole /opt/guacamole/bin/initdb.sh --postgres > initdb.sql

echo "Schéma SQL généré dans initdb.sql"
echo "Vous pouvez maintenant démarrer les services avec docker-compose up -d"
