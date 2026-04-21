#!/usr/bin/env bash
# Restart app containers safely.
# Usage: ./restart.sh <application>
set -e

APP_NAME=$1
APPS_ROOT="/srv/apps"

if [ -z "$APP_NAME" ]; then
    echo "❌ Error: App name is required."
    echo "Usage: ./restart.sh <application>"
    exit 1
fi

APP_DIR="$APPS_ROOT/$APP_NAME"

if [ ! -d "$APP_DIR" ]; then
    echo "❌ Error: Application directory $APP_DIR does not exist."
    exit 1
fi

echo "♻️  Restarting $APP_NAME..."
cd "$APP_DIR"

if [ ! -f "docker-compose.yml" ] && [ ! -f "compose.yaml" ]; then
    echo "❌ Error: No docker-compose.yml found in $APP_DIR"
    exit 1
fi

docker compose restart

echo "📊 Status after restart:"
docker compose ps

echo "✅ $APP_NAME restarted successfully."
