#!/bin/bash

# Docker Volume Restore Script
# For Emby Media Stack

set -e

# Configuration
PROJECT_NAME="emby-media-stack"

# Check arguments
if [ $# -ne 2 ]; then
    echo "Usage: $0 <service-name> <backup-file>"
    echo ""
    echo "Available services:"
    echo "  - emby-config"
    echo "  - radarr-config"
    echo "  - sonarr-config"
    echo "  - overseerr-config"
    echo "  - prowlarr-config"
    echo "  - qbittorrent-config"
    echo "  - sabnzbd-config"
    echo "  - traefik-letsencrypt"
    echo ""
    echo "Example:"
    echo "  $0 emby-config ~/backups/emby-config-20250117.tar.gz"
    exit 1
fi

SERVICE_NAME=$1
BACKUP_FILE=$2
VOLUME_NAME="${PROJECT_NAME}_${SERVICE_NAME}"

echo "============================================"
echo "  Docker Volume Restore Script"
echo "============================================"
echo ""
echo "Service: $SERVICE_NAME"
echo "Volume: $VOLUME_NAME"
echo "Backup File: $BACKUP_FILE"
echo ""

# Check if backup file exists
if [ ! -f "$BACKUP_FILE" ]; then
    echo "ERROR: Backup file not found: $BACKUP_FILE"
    exit 1
fi

# Check if volume exists
if ! docker volume inspect "$VOLUME_NAME" &>/dev/null; then
    echo "Volume does not exist. Creating..."
    docker volume create "$VOLUME_NAME"
fi

# Warning
echo "⚠  WARNING: This will REPLACE all data in $VOLUME_NAME"
read -p "Continue? (yes/no) " -r
echo
if [[ ! $REPLY =~ ^yes$ ]]; then
    echo "Restore cancelled"
    exit 0
fi

# Stop container if running
CONTAINER_NAME="${SERVICE_NAME%-config}"
if docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo "Stopping container: $CONTAINER_NAME..."
    docker compose stop "$CONTAINER_NAME"
    STOPPED=true
fi

# Restore backup
echo "Restoring backup..."
docker run --rm \
    -v "$VOLUME_NAME:/data" \
    -v "$(dirname $BACKUP_FILE):/backup" \
    alpine \
    sh -c "rm -rf /data/* /data/..?* /data/.[!.]* 2>/dev/null || true && tar xzf /backup/$(basename $BACKUP_FILE) -C /data"

echo "  ✓ Restore complete"

# Restart container if it was stopped
if [ "$STOPPED" = true ]; then
    echo "Starting container: $CONTAINER_NAME..."
    docker compose start "$CONTAINER_NAME"
fi

echo ""
echo "============================================"
echo "  Restore Complete!"
echo "============================================"
echo ""
echo "Volume $VOLUME_NAME has been restored from:"
echo "  $BACKUP_FILE"
echo ""
