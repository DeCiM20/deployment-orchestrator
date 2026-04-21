#!/usr/bin/env bash
# Completely remove an application.
# This is destructive!
# Usage: ./remove.sh <application>
set -e

APP_NAME=$1
APPS_ROOT="/srv/apps"
NGINX_AVAILABLE="/etc/nginx/sites-available"
NGINX_ENABLED="/etc/nginx/sites-enabled"

if [ -z "$APP_NAME" ]; then
    echo "❌ Error: App name is required."
    echo "Usage: ./remove.sh <application>"
    exit 1
fi

APP_DIR="$APPS_ROOT/$APP_NAME"

if [ ! -d "$APP_DIR" ]; then
    echo "❌ Error: Application directory $APP_DIR does not exist."
    exit 1
fi

echo "⚠️  WARNING: You are about to remove '$APP_NAME'."
echo "This will stop containers, remove the app directory, and delete Nginx configuration."
read -p "🤔 Are you sure you want to proceed? (y/N): " CONFIRM

if [[ "$CONFIRM" != "y" && "$CONFIRM" != "Y" ]]; then
    echo "❌ Cleanup cancelled."
    exit 0
fi

# 1. Stop and remove containers
echo "🛑 Stopping and removing containers..."
cd "$APP_DIR"
if [ -f "docker-compose.yml" ] || [ -f "compose.yaml" ]; then
    docker compose down
    
    read -p "🤔 Do you want to remove Docker images associated with this app? (y/N): " REMOVE_IMAGES
    if [[ "$REMOVE_IMAGES" == "y" || "$REMOVE_IMAGES" == "Y" ]]; then
        docker compose down --rmi all
    fi
fi

# 2. Remove Nginx config
echo "🌐 Removing Nginx configuration..."
sudo rm -f "$NGINX_ENABLED/$APP_NAME.conf"
sudo rm -f "$NGINX_AVAILABLE/$APP_NAME.conf"

echo "🧪 Testing Nginx configuration..."
sudo nginx -t
echo "♻️  Reloading Nginx..."
sudo systemctl reload nginx

# 3. Remove app directory
echo "📁 Deleting application directory: $APP_DIR"
sudo rm -rf "$APP_DIR"

echo "✅ App '$APP_NAME' has been completely removed."
