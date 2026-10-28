#!/usr/bin/env bash
# View app logs quickly.
# Usage: ./logs.sh <application>
set -e

APP_NAME=$1
APPS_ROOT="/srv/apps"

if [ -z "$APP_NAME" ]; then
    echo "❌ Error: App name is required."
    echo "Usage: ./logs.sh <application>"
    exit 1
fi

APP_DIR="$APPS_ROOT/$APP_NAME"

if [ ! -d "$APP_DIR" ]; then
    echo "❌ Error: Application directory $APP_DIR does not exist."
    exit 1
fi

echo "📜 Streaming logs for $APP_NAME (Ctrl+C to stop)..."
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

docker compose -f "$COMPOSE_FILE" logs -f

