#!/usr/bin/env bash
# Wraps certbot safely to enable SSL.
# Usage: ./enable-ssl.sh <domain>
set -e

DOMAIN=$1

# Validate input
if [ -z "$DOMAIN" ]; then
    echo "❌ Error: Domain is required."
    echo "Usage: ./enable-ssl.sh <domain>"
    exit 1
fi

echo "🔒 Enabling SSL for $DOMAIN..."

# Check if certbot is installed
if ! command -v certbot &> /dev/null; then
    echo "❌ Error: certbot is not installed. Please run sudo ./bootstrap.sh first."
    exit 1
fi

# Run certbot
sudo certbot --nginx -d "$DOMAIN"

echo "✅ SSL enabled for $DOMAIN!"
