#!/bin/bash

# Heimdall Auto-Configuration Script
# This script populates Heimdall dashboard with links to your media stack services
# Set DOMAIN environment variable to match your .env configuration

# Wait for Heimdall to be ready
sleep 10

DB_PATH="/config/www/app.sqlite"
DOMAIN="${DOMAIN:-media.home.example.com}"

# Check if applications are already added
APP_COUNT=$(sqlite3 $DB_PATH "SELECT COUNT(*) FROM items WHERE title != 'app.dashboard';")

if [ "$APP_COUNT" -gt 1 ]; then
    echo "Applications already configured, skipping..."
    exit 0
fi

# Add applications to Heimdall
sqlite3 $DB_PATH <<SQL
-- Clear existing items except dashboard
DELETE FROM items WHERE title != 'app.dashboard';

-- Insert Emby
INSERT INTO items (title, colour, url, description, pinned, "order", type, user_id, appid, created_at, updated_at)
VALUES ('Emby', '#52b54b', 'http://emby.${DOMAIN}', 'Media Server', 1, 1, 1, 1, 'Emby', datetime('now'), datetime('now'));

-- Insert Radarr
INSERT INTO items (title, colour, url, description, pinned, "order", type, user_id, appid, created_at, updated_at)
VALUES ('Radarr', '#ffc230', 'http://radarr.${DOMAIN}', 'Movie Management', 1, 2, 1, 1, 'Radarr', datetime('now'), datetime('now'));

-- Insert Sonarr
INSERT INTO items (title, colour, url, description, pinned, "order", type, user_id, appid, created_at, updated_at)
VALUES ('Sonarr', '#35c5f4', 'http://sonarr.${DOMAIN}', 'TV Show Management', 1, 3, 1, 1, 'Sonarr', datetime('now'), datetime('now'));

-- Insert Overseerr
INSERT INTO items (title, colour, url, description, pinned, "order", type, user_id, appid, created_at, updated_at)
VALUES ('Overseerr', '#a055f4', 'http://overseerr.${DOMAIN}', 'Request Management', 1, 4, 1, 1, 'Overseerr', datetime('now'), datetime('now'));

-- Insert qBittorrent
INSERT INTO items (title, colour, url, description, pinned, "order", type, user_id, appid, created_at, updated_at)
VALUES ('qBittorrent', '#3a79c3', 'http://media-stack.${DOMAIN}:8080', 'Torrent Client', 1, 5, 1, 1, 'qBittorrent', datetime('now'), datetime('now'));

-- Insert SABnzbd
INSERT INTO items (title, colour, url, description, pinned, "order", type, user_id, appid, created_at, updated_at)
VALUES ('SABnzbd', '#ffc72c', 'http://media-stack.${DOMAIN}:8081', 'Usenet Client', 1, 6, 1, 1, 'SABnzbd', datetime('now'), datetime('now'));

-- Insert Prowlarr
INSERT INTO items (title, colour, url, description, pinned, "order", type, user_id, appid, created_at, updated_at)
VALUES ('Prowlarr', '#ff6f00', 'http://media-stack.${DOMAIN}:9696', 'Indexer Manager', 1, 7, 1, 1, 'Prowlarr', datetime('now'), datetime('now'));

-- Insert Traefik
INSERT INTO items (title, colour, url, description, pinned, "order", type, user_id, appid, created_at, updated_at)
VALUES ('Traefik', '#24a1c1', 'http://traefik.${DOMAIN}', 'Reverse Proxy Dashboard', 1, 8, 1, 1, 'Traefik', datetime('now'), datetime('now'));
SQL

echo "Heimdall applications added successfully!"
