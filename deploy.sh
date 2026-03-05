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
    mkdir -p "$APP_DIR"
    
    # Ask for Git URL (optional)
    read -p "❓ Git Repository URL (leave empty if manual upload): " GIT_URL
    if [ -not -z "$GIT_URL" ]; then
        git clone "$GIT_URL" "$APP_DIR"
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

# 2. Setup Nginx config
NGINX_CONF_SRC="$APP_DIR/nginx.conf"
NGINX_CONF_DEST="$NGINX_AVAILABLE/$APP_NAME.conf"

if [ -f "$NGINX_CONF_SRC" ]; then
    echo "🌐 Found custom Nginx config at $NGINX_CONF_SRC"
    sudo cp "$NGINX_CONF_SRC" "$NGINX_CONF_DEST"
    
    # Enable if not already
    if [ ! -L "$NGINX_ENABLED/$APP_NAME.conf" ]; then
        echo "🔗 Enabling Nginx config..."
        sudo ln -sf "$NGINX_CONF_DEST" "$NGINX_ENABLED/"
    fi
    
    echo "🧪 Testing Nginx configuration..."
    if sudo nginx -t; then
        echo "♻️  Reloading Nginx..."
        sudo systemctl reload nginx
    else
        echo "❌ Nginx configuration test failed! Please check your nginx.conf."
        exit 1
    fi
else
    echo "ℹ️  No nginx.conf found in $APP_DIR. Skipping Nginx setup."
    echo "💡 You can use $(dirname "$0")/nginx-template.conf as a reference."
fi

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
