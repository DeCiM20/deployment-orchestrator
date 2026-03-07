#!/usr/bin/env bash
# Deploy or update an application.
# Usage: ./deploy.sh <application>
set -e

APP_NAME=$1
APPS_ROOT="/srv/apps"
NGINX_AVAILABLE="/etc/nginx/sites-available"
NGINX_ENABLED="/etc/nginx/sites-enabled"

# Validate input
if [ -z "$APP_NAME" ]; then
    echo "❌ Error: App name is required."
    echo "Usage: ./deploy.sh <application>"
    exit 1
fi

APP_DIR="$APPS_ROOT/$APP_NAME"

# 1. Validate application directory
if [ ! -d "$APP_DIR" ]; then
    echo "❌ Error: Application directory $APP_DIR does not exist."
    echo "Run ./clone-app.sh first if this is a new app."
    exit 1
fi

echo "🚀 Deploying/Updating application: $APP_NAME"

# 2. Update code and start containers
cd "$APP_DIR"

# Pull latest code if it's a git repo
if [ -d ".git" ]; then
    echo "📥 Pulling latest changes..."
    git pull
fi

if [ ! -f "docker-compose.yml" ] && [ ! -f "compose.yaml" ]; then
    echo "⚠️  Warning: No docker-compose.yml found in $APP_DIR"
    echo "Please ensure your docker-compose file is present before running again."
    exit 1
fi

echo "🏗️  Building and starting containers..."
docker compose pull || true
docker compose up -d --build

# 3. Setup Nginx config
# We do this AFTER starting containers so that if Nginx checks for port availability, they are up.
NGINX_CONF_SRC="$APP_DIR/nginx.conf"
NGINX_CONF_DEST="$NGINX_AVAILABLE/$APP_NAME.conf"

if [ -f "$NGINX_CONF_SRC" ]; then
    echo "🌐 Found pre-configured Nginx config at $NGINX_CONF_SRC"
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
        echo "💡 Tip: If you get 'host not found in upstream', ensure you use '127.0.0.1' or 'localhost' if Nginx is on the host."
        exit 1
    fi
else
    echo "ℹ️  No nginx.conf found in $APP_DIR. Skipping Nginx setup."
fi

# 4. Show status
echo "📊 Current status of $APP_NAME:"
docker compose ps

echo "✅ Deployment of $APP_NAME complete!"
