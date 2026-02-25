#!/usr/bin/env bash
# Generate Nginx configuration safely.
# Usage: ./create-nginx.sh <application> <domain> <port>
set -e

APP_NAME=$1
DOMAIN=$2
PORT=$3

NGINX_AVAILABLE="/etc/nginx/sites-available"
NGINX_ENABLED="/etc/nginx/sites-enabled"
TEMPLATE_FILE="$(dirname "$0")/nginx-template.conf"

# Validate input
if [ -z "$APP_NAME" ] || [ -z "$DOMAIN" ] || [ -z "$PORT" ]; then
    echo "❌ Error: Missing arguments."
    echo "Usage: ./create-nginx.sh <application> <domain> <port>"
    exit 1
fi

echo "🌐 Configuring Nginx for $DOMAIN..."
NGINX_CONF="$NGINX_AVAILABLE/$APP_NAME.conf"

# Replace placeholders in template
# Note: Using sed to replace {{DOMAIN}} and {{PORT}}
sed -e "s/{{DOMAIN}}/$DOMAIN/g" -e "s/{{PORT}}/$PORT/g" "$TEMPLATE_FILE" | sudo tee "$NGINX_CONF" > /dev/null

# Create symlink if it doesn't exist
if [ ! -f "$NGINX_ENABLED/$APP_NAME.conf" ]; then
    sudo ln -s "$NGINX_CONF" "$NGINX_ENABLED/"
fi

# Test and reload nginx
echo "🧪 Testing Nginx configuration..."
sudo nginx -t
echo "♻️  Reloading Nginx..."
sudo systemctl reload nginx

echo "✅ Nginx configuration for $APP_NAME ($DOMAIN) complete!"
if [[ $DOMAIN =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
    echo "⚠️  Note: You are using an IP address. SSL (enable-ssl.sh) will not work."
fi
