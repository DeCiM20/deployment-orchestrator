#!/usr/bin/env bash
# One-time server initialization script to prepare a fresh VPS/EC2 to host Docker apps.
set -e

echo "🚀 Starting server bootstrap..."

# 1. Update system
echo "🔄 Updating system packages..."
apt update && apt upgrade -y

# 2. Install Docker and Docker Compose
echo "🐳 Installing Docker using official script..."
curl -fsSL https://get.docker.com | sh

# Ensure the invoking user can run docker without sudo
INVOKING_USER="${SUDO_USER:-$USER}"
if [ -n "$INVOKING_USER" ] && [ "$INVOKING_USER" != "root" ]; then
    echo "🔐 Adding $INVOKING_USER to docker group..."
    usermod -aG docker "$INVOKING_USER"
fi


echo "🐳 Verifying Docker installation..."
docker --version
docker compose version

# 3. Enable and start docker
echo "⚙️ Enabling Docker service..."
systemctl enable docker
systemctl start docker

# 4. Install tools
echo "🔌 Installing essential tools..."
apt install -y curl git jq gettext-base


# 5. Install ufw
echo "🛡️ Installing UFW (Uncomplicated Firewall)..."
apt install -y ufw

# 6. Create app directory
echo "📁 Creating base application directory at /srv/apps..."
mkdir -p /srv/apps

# 7. Set permissions
# Using the current SUDO_USER if available, otherwise current USER
TARGET_USER=${SUDO_USER:-$USER}
echo "🔐 Setting permissions for $TARGET_USER on /srv/apps..."
chown -R "$TARGET_USER":"$TARGET_USER" /srv/apps

# 8. Setup Global Infrastructure
echo "🏗️  Initializing global infrastructure (Network, Traefik, Redis, Postgres)..."
bash "$(dirname "$0")/setup/infra.sh"


echo "✅ Bootstrap complete! Your server is ready."
