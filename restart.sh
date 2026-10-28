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
COMPOSE_FILE=""
if [ -f "docker-compose.yml" ]; then
    COMPOSE_FILE="docker-compose.yml"
elif [ -f "compose.yaml" ]; then
    COMPOSE_FILE="compose.yaml"
elif [ -f "docker-compose.yaml" ]; then
    COMPOSE_FILE="docker-compose.yaml"
else
    echo "❌ Error: No docker-compose file found in $APP_DIR"
    exit 1
fi

docker compose -f "$COMPOSE_FILE" restart

echo "📊 Status after restart:"
docker compose -f "$COMPOSE_FILE" ps


echo "✅ $APP_NAME restarted successfully."
