#!/usr/bin/env bash
# Deploy or update an application.
# Usage: ./deploy.sh <application>
set -e

APP_NAME=$1
APPS_ROOT="/srv/apps"
NGINX_AVAILABLE="/etc/nginx/sites-available"
NGINX_ENABLED="/etc/nginx/sites-enabled"
TEMPLATE_FILE="$(dirname "$0")/nginx-template.conf"

# Validate input
if [ -z "$APP_NAME" ]; then
    echo "❌ Error: App name is required."
    echo "Usage: ./deploy.sh <application>"
    exit 1
fi

APP_DIR="$APPS_ROOT/$APP_NAME"
CONFIG_FILE="$APP_DIR/.env"

# 1. Initialize app directory
if [ ! -d "$APP_DIR" ]; then
    echo "🏗️  Setting up new application: $APP_NAME"
    # Ask for Git URL (optional)
    read -p "❓ Git Repository URL (leave empty if manual upload): " GIT_URL
    if [ -n "$GIT_URL" ]; then
        git clone "$GIT_URL" "$APP_DIR"
    else
        mkdir -p "$APP_DIR"
    fi
    
    # Ask for Domain and Port
    read -p "❓ Domain for this app (leave empty to use Public IP): " DOMAIN
    if [ -z "$DOMAIN" ]; then
        echo "🔍 No domain provided. Fetching Public IP..."
        DOMAIN=$(curl -s https://icanhazip.com || curl -s https://ifconfig.me)
        echo "🌐 Using Public IP: $DOMAIN"
    fi
    read -p "❓ Port this app runs on (e.g., 4000): " PORT
    
    # Save config
    echo "DOMAIN=$DOMAIN" > "$CONFIG_FILE"
    echo "PORT=$PORT" >> "$CONFIG_FILE"
else
    echo "🔄 Updating existing application: $APP_NAME"
    # Load config
    if [ -f "$CONFIG_FILE" ]; then
        source "$CONFIG_FILE"
    else
        read -p "❓ Domain for this app (e.g., app.example.com): " DOMAIN
        read -p "❓ Port this app runs on (e.g., 4000): " PORT
        echo "DOMAIN=$DOMAIN" > "$CONFIG_FILE"
        echo "PORT=$PORT" >> "$CONFIG_FILE"
    fi
    
    # Pull latest code if it's a git repo
    if [ -d "$APP_DIR/.git" ]; then
        echo "📥 Pulling latest changes..."
        cd "$APP_DIR" && git pull
    fi
fi

# 2. Setup Nginx config (Skipped - handled per project)
# Note: Ensure your project has its own Nginx configuration if needed.

# 3. Start containers
echo "🚀 Starting containers for $APP_NAME..."
cd "$APP_DIR"

if [ ! -f "docker-compose.yml" ] && [ ! -f "compose.yaml" ]; then
    echo "⚠️  Warning: No docker-compose.yml found in $APP_DIR"
    echo "Please ensure your docker-compose file is present before running again."
    exit 0
fi

docker compose pull || true
docker compose build
docker compose up -d

# 4. Show status
echo "📊 Current status of $APP_NAME:"
docker compose ps

echo "✅ Deployment of $APP_NAME complete!"
