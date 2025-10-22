#!/bin/bash

# TrueNAS NFS Mount Configuration Script
# For Emby Media Stack

set -e

echo "============================================"
echo "  TrueNAS NFS Mount Setup"
echo "============================================"
echo ""

# Configuration
# Update these to match your TrueNAS server
TRUENAS_HOST="${TRUENAS_HOST:-truenas.local}"
TRUENAS_SHARE="${TRUENAS_SHARE:-/mnt/pool01/Media}"
MOUNT_POINT="/mnt/truenas-media"
MEDIA_STACK_DIR="media-stack"

echo "Configuration:"
echo "  TrueNAS Host: $TRUENAS_HOST"
echo "  TrueNAS Share: $TRUENAS_SHARE"
echo "  Mount Point: $MOUNT_POINT"
echo "  Media Stack Directory: $MOUNT_POINT/$MEDIA_STACK_DIR"
echo ""

# Check if NFS client is installed
if ! dpkg -l | grep -q nfs-common; then
    echo "Installing NFS client..."
    sudo apt update
    sudo apt install -y nfs-common
fi

# Create mount point
if [ ! -d "$MOUNT_POINT" ]; then
    echo "Creating mount point: $MOUNT_POINT"
    sudo mkdir -p "$MOUNT_POINT"
fi

# Test mount
echo ""
echo "Testing NFS connection to $TRUENAS_HOST..."
if ! showmount -e "$TRUENAS_HOST" 2>/dev/null; then
    echo "ERROR: Cannot connect to TrueNAS NFS server."
    echo "Please verify:"
    echo "  1. TrueNAS NFS service is running"
    echo "  2. Share is exported and accessible from this network"
    echo "  3. Hostname resolves: ping $TRUENAS_HOST"
    exit 1
fi

echo "✓ NFS server is accessible"

# Check if already mounted
if mount | grep -q "$MOUNT_POINT"; then
    echo ""
    echo "Mount point is already in use:"
    mount | grep "$MOUNT_POINT"
    read -p "Unmount and continue? (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        sudo umount "$MOUNT_POINT"
    else
        exit 1
    fi
fi

# Mount now
echo ""
echo "Mounting NFS share..."
sudo mount -t nfs4 "${TRUENAS_HOST}:${TRUENAS_SHARE}" "$MOUNT_POINT"

if mount | grep -q "$MOUNT_POINT"; then
    echo "✓ Successfully mounted!"
    df -h | grep "$MOUNT_POINT"
else
    echo "ERROR: Mount failed"
    exit 1
fi

# Add to fstab if not already there
echo ""
if grep -q "$MOUNT_POINT" /etc/fstab; then
    echo "✓ Entry already exists in /etc/fstab"
else
    echo "Adding entry to /etc/fstab for persistent mount..."
    FSTAB_ENTRY="${TRUENAS_HOST}:${TRUENAS_SHARE} ${MOUNT_POINT} nfs4 rw,hard,intr,timeo=600,retrans=2 0 0"
    echo "$FSTAB_ENTRY" | sudo tee -a /etc/fstab
    echo "✓ Added to /etc/fstab"
fi

# Create media-stack directory structure
echo ""
echo "Creating media-stack directory structure..."
sudo mkdir -p "$MOUNT_POINT/$MEDIA_STACK_DIR"/{downloads,incomplete,movies,tv}

# Set permissions
echo "Setting permissions..."
sudo chown -R nobody:nogroup "$MOUNT_POINT/$MEDIA_STACK_DIR"
sudo chmod -R 775 "$MOUNT_POINT/$MEDIA_STACK_DIR"

echo ""
echo "Directory structure:"
ls -la "$MOUNT_POINT/$MEDIA_STACK_DIR/"

echo ""
echo "============================================"
echo "  TrueNAS Mount Setup Complete!"
echo "============================================"
echo ""
echo "Mount Point: $MOUNT_POINT"
echo "Media Stack Path: $MOUNT_POINT/$MEDIA_STACK_DIR"
echo ""
echo "Update your .env file with:"
echo "  MEDIA_PATH=$MOUNT_POINT/$MEDIA_STACK_DIR"
echo ""
echo "Directory structure created:"
echo "  $MOUNT_POINT/$MEDIA_STACK_DIR/downloads   - Completed downloads"
echo "  $MOUNT_POINT/$MEDIA_STACK_DIR/incomplete  - In-progress downloads"
echo "  $MOUNT_POINT/$MEDIA_STACK_DIR/movies      - Movie library"
echo "  $MOUNT_POINT/$MEDIA_STACK_DIR/tv          - TV show library"
echo ""
