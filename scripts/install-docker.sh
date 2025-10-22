#!/bin/bash

# Docker Installation Script for Ubuntu 24.04
# For Emby Media Stack

set -e

echo "============================================"
echo "  Docker Installation Script"
echo "============================================"
echo ""

# Check if running as root
if [ "$EUID" -eq 0 ]; then
   echo "Please do not run as root. Run as regular user with sudo access."
   exit 1
fi

# Check Ubuntu version
if ! grep -q "24.04" /etc/os-release 2>/dev/null && ! grep -q "22.04" /etc/os-release 2>/dev/null; then
    echo "Warning: This script is designed for Ubuntu 24.04/22.04 LTS"
    read -p "Continue anyway? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

echo "Step 1: Removing old Docker versions (if any)..."
sudo apt remove -y docker docker-engine docker.io containerd runc 2>/dev/null || true

echo ""
echo "Step 2: Updating package index..."
sudo apt update

echo ""
echo "Step 3: Installing prerequisites..."
sudo apt install -y \
    ca-certificates \
    curl \
    gnupg \
    lsb-release

echo ""
echo "Step 4: Adding Docker GPG key..."
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg

echo ""
echo "Step 5: Adding Docker repository..."
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

echo ""
echo "Step 6: Installing Docker Engine..."
sudo apt update
sudo apt install -y \
    docker-ce \
    docker-ce-cli \
    containerd.io \
    docker-buildx-plugin \
    docker-compose-plugin

echo ""
echo "Step 7: Adding user to docker group..."
sudo usermod -aG docker $USER

echo ""
echo "Step 8: Enabling Docker service..."
sudo systemctl enable docker
sudo systemctl start docker

echo ""
echo "Step 9: Verifying installation..."
docker version
echo ""
docker compose version

echo ""
echo "============================================"
echo "  Docker Installation Complete!"
echo "============================================"
echo ""
echo "IMPORTANT: You must log out and log back in for group changes to take effect."
echo ""
echo "After logging back in, verify with:"
echo "  docker run hello-world"
echo ""
echo "Next steps:"
echo "  1. Log out and back in"
echo "  2. Clone emby-media-stack repository"
echo "  3. Configure .env file"
echo "  4. Run: docker compose up -d"
echo ""
