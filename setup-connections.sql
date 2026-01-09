-- Script SQL pour créer des connexions pré-configurées dans Guacamole
-- À exécuter après l'initialisation de la base de données

-- Connexion Firefox OSINT
INSERT INTO guacamole_connection (connection_name, protocol, max_connections)
VALUES ('Firefox OSINT', 'vnc', 3);

-- Récupérer l'ID de la connexion Firefox
DO $$
DECLARE
    firefox_id INTEGER;
BEGIN
    SELECT connection_id INTO firefox_id FROM guacamole_connection WHERE connection_name = 'Firefox OSINT';
    
    -- Paramètres de connexion Firefox
    INSERT INTO guacamole_connection_parameter (connection_id, parameter_name, parameter_value)
    VALUES 
        (firefox_id, 'hostname', 'firefox-osint'),
        (firefox_id, 'port', '3000'),
        (firefox_id, 'password', ''),
        (firefox_id, 'enable-audio', 'true'),
        (firefox_id, 'enable-drive', 'true'),
        (firefox_id, 'drive-name', 'firefox-drive'),
        (firefox_id, 'drive-path', '/firefox-downloads'),
        (firefox_id, 'create-drive-path', 'true');
END $$;

-- Connexion Chromium OSINT
INSERT INTO guacamole_connection (connection_name, protocol, max_connections)
VALUES ('Chromium OSINT', 'vnc', 3);

DO $$
DECLARE
    chromium_id INTEGER;
BEGIN
    SELECT connection_id INTO chromium_id FROM guacamole_connection WHERE connection_name = 'Chromium OSINT';
    
    -- Paramètres de connexion Chromium
    INSERT INTO guacamole_connection_parameter (connection_id, parameter_name, parameter_value)
    VALUES 
        (chromium_id, 'hostname', 'chromium-osint'),
        (chromium_id, 'port', '3000'),
        (chromium_id, 'password', ''),
        (chromium_id, 'enable-audio', 'true'),
        (chromium_id, 'enable-drive', 'true'),
        (chromium_id, 'drive-name', 'chromium-drive'),
        (chromium_id, 'drive-path', '/chromium-downloads'),
        (chromium_id, 'create-drive-path', 'true');
END $$;

-- Connexion Windows Desktop
INSERT INTO guacamole_connection (connection_name, protocol, max_connections)
VALUES ('Windows Desktop', 'rdp', 2);

DO $$
DECLARE
    windows_id INTEGER;
BEGIN
    SELECT connection_id INTO windows_id FROM guacamole_connection WHERE connection_name = 'Windows Desktop';
    
    -- Paramètres de connexion Windows
    INSERT INTO guacamole_connection_parameter (connection_id, parameter_name, parameter_value)
    VALUES 
        (windows_id, 'hostname', 'xrdp-desktop'),
        (windows_id, 'port', '3389'),
        (windows_id, 'username', 'root'),
        (windows_id, 'password', 'root'),
        (windows_id, 'security', 'any'),
        (windows_id, 'ignore-cert', 'true'),
        (windows_id, 'enable-drive', 'true'),
        (windows_id, 'drive-name', 'windows-drive'),
        (windows_id, 'create-drive-path', 'true'),
        (windows_id, 'console-audio', 'true'),
        (windows_id, 'disable-audio', 'false');
END $$;

-- Groupe OSINT pour les connexions
INSERT INTO guacamole_connection_group (connection_group_name, type, max_connections)
VALUES ('OSINT Browsers', 'ORGANIZATIONAL', NULL);

-- Associer les connexions au groupe
DO $$
DECLARE
    group_id INTEGER;
    firefox_id INTEGER;
    chromium_id INTEGER;
    windows_id INTEGER;
BEGIN
    SELECT connection_group_id INTO group_id FROM guacamole_connection_group WHERE connection_group_name = 'OSINT Browsers';
    SELECT connection_id INTO firefox_id FROM guacamole_connection WHERE connection_name = 'Firefox OSINT';
    SELECT connection_id INTO chromium_id FROM guacamole_connection WHERE connection_name = 'Chromium OSINT';
    SELECT connection_id INTO windows_id FROM guacamole_connection WHERE connection_name = 'Windows Desktop';
    
    UPDATE guacamole_connection SET parent_id = group_id WHERE connection_id IN (firefox_id, chromium_id, windows_id);
END $$;

-- Permissions pour guacadmin
DO $$
DECLARE
    admin_entity_id INTEGER;
    firefox_id INTEGER;
    chromium_id INTEGER;
    windows_id INTEGER;
    group_id INTEGER;
BEGIN
    -- Récupérer l'ID de l'utilisateur admin
    SELECT entity_id INTO admin_entity_id FROM guacamole_entity WHERE name = 'guacadmin' AND type = 'USER';
    
    -- Récupérer les IDs des connexions
    SELECT connection_id INTO firefox_id FROM guacamole_connection WHERE connection_name = 'Firefox OSINT';
    SELECT connection_id INTO chromium_id FROM guacamole_connection WHERE connection_name = 'Chromium OSINT';
    SELECT connection_id INTO windows_id FROM guacamole_connection WHERE connection_name = 'Windows Desktop';
    SELECT connection_group_id INTO group_id FROM guacamole_connection_group WHERE connection_group_name = 'OSINT Browsers';
    
    -- Donner les permissions
    INSERT INTO guacamole_connection_permission (entity_id, connection_id, permission)
    VALUES 
        (admin_entity_id, firefox_id, 'READ'),
        (admin_entity_id, chromium_id, 'READ'),
        (admin_entity_id, windows_id, 'READ');
        
    INSERT INTO guacamole_connection_group_permission (entity_id, connection_group_id, permission)
    VALUES 
        (admin_entity_id, group_id, 'READ');
END $$;
