#!/bin/bash

# Docker Volume Backup Script
# For Emby Media Stack

set -e

# Configuration
BACKUP_DIR="${HOME}/backups"
PROJECT_NAME="emby-media-stack"
DATE=$(date +%Y%m%d-%H%M%S)

# Services to backup
SERVICES=(
    "emby-config"
    "radarr-config"
    "sonarr-config"
    "overseerr-config"
    "prowlarr-config"
    "qbittorrent-config"
    "sabnzbd-config"
    "traefik-letsencrypt"
)

echo "============================================"
echo "  Docker Volume Backup Script"
echo "============================================"
echo ""
echo "Backup Directory: $BACKUP_DIR"
echo "Date: $DATE"
echo ""

# Create backup directory
mkdir -p "$BACKUP_DIR"

# Backup each service volume
for service in "${SERVICES[@]}"; do
    VOLUME_NAME="${PROJECT_NAME}_${service}"
    BACKUP_FILE="$BACKUP_DIR/${service}-${DATE}.tar.gz"

    echo "Backing up: $service..."
    echo "  Volume: $VOLUME_NAME"
    echo "  File: $BACKUP_FILE"

    # Check if volume exists
    if ! docker volume inspect "$VOLUME_NAME" &>/dev/null; then
        echo "  ⚠ Volume not found, skipping"
        continue
    fi

    # Create backup
    docker run --rm \
        -v "$VOLUME_NAME:/data" \
        -v "$BACKUP_DIR:/backup" \
        alpine \
        tar czf "/backup/$(basename $BACKUP_FILE)" -C /data .

    # Check if backup was successful
    if [ -f "$BACKUP_FILE" ]; then
        SIZE=$(du -h "$BACKUP_FILE" | cut -f1)
        echo "  ✓ Backup complete ($SIZE)"
    else
        echo "  ✗ Backup failed"
    fi

    echo ""
done

# Backup .env file (without secrets - just as reference)
if [ -f .env ]; then
    echo "Backing up .env file (reference only)..."
    cp .env "$BACKUP_DIR/.env-${DATE}"
    echo "  ✓ .env backed up"
    echo ""
fi

# Backup docker-compose.yml
if [ -f docker-compose.yml ]; then
    echo "Backing up docker-compose.yml..."
    cp docker-compose.yml "$BACKUP_DIR/docker-compose-${DATE}.yml"
    echo "  ✓ docker-compose.yml backed up"
    echo ""
fi

# Clean up old backups (keep last 7 days)
echo "Cleaning up old backups (keeping last 7 days)..."
find "$BACKUP_DIR" -name "*.tar.gz" -mtime +7 -delete
find "$BACKUP_DIR" -name ".env-*" -mtime +7 -delete
find "$BACKUP_DIR" -name "docker-compose-*.yml" -mtime +7 -delete
echo "  ✓ Cleanup complete"
echo ""

# Summary
echo "============================================"
echo "  Backup Complete!"
echo "============================================"
echo ""
echo "Backup location: $BACKUP_DIR"
echo "Backup date: $DATE"
echo ""
echo "To restore a service, use:"
echo "  ./scripts/restore-volume.sh <service-name> <backup-file>"
echo ""
echo "Example:"
echo "  ./scripts/restore-volume.sh emby-config $BACKUP_DIR/emby-config-${DATE}.tar.gz"
echo ""
