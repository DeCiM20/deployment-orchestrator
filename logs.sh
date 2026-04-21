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
cd "$APP_DIR"

if [ ! -f "docker-compose.yml" ] && [ ! -f "compose.yaml" ]; then
    echo "❌ Error: No docker-compose.yml found in $APP_DIR"
    exit 1
fi

docker compose logs -f
