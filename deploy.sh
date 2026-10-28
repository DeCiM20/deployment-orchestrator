#!/usr/bin/env bash
# Deploy or update an application using pre-built images from GHCR (or container registries).
# Usage: ./deploy.sh <app-folder-name> [path/to/source.env]
set -e

APP_NAME="$1"
SOURCE_ENV="$2"
APPS_ROOT="/srv/apps"
DEPLOYMENT_LOG="$APPS_ROOT/deployments.log"

# 1. Validate arguments
if [ -z "$APP_NAME" ]; then
    echo "❌ Error: Application folder name is required."
    echo "Usage: ./deploy.sh <app-folder-name> [path/to/source.env]"
    echo "Example: ./deploy.sh my-service"
    echo "Example with env seeding: ./deploy.sh my-service ./envs/my-service.env"
    exit 1
fi

APP_DIR="$APPS_ROOT/$APP_NAME"

# 2. Check application directory
if [ ! -d "$APP_DIR" ]; then
    echo "❌ Error: Target application directory '$APP_DIR' does not exist."
    echo "Please create '$APP_DIR' with your docker-compose.yml first."
    exit 1
fi

echo "🚀 Deploying application: $APP_NAME ($APP_DIR)"
cd "$APP_DIR"

# 3. Validate Docker Compose file
COMPOSE_FILE=""
if [ -f "docker-compose.yml" ]; then
    COMPOSE_FILE="docker-compose.yml"
elif [ -f "compose.yaml" ]; then
    COMPOSE_FILE="compose.yaml"
elif [ -f "docker-compose.yaml" ]; then
    COMPOSE_FILE="docker-compose.yaml"
else
    echo "❌ Error: No docker-compose file found in $APP_DIR"
    echo "Expected docker-compose.yml or compose.yaml."
    exit 1
fi

# 4. Seed / Update environment file (.env)
if [ -n "$SOURCE_ENV" ]; then
    if [ -f "$SOURCE_ENV" ]; then
        echo "🌱 Seeding .env from $SOURCE_ENV into $APP_DIR/.env..."
        cp -f "$SOURCE_ENV" "$APP_DIR/.env"
        chmod 600 "$APP_DIR/.env"
    else
        echo "❌ Error: Source env file '$SOURCE_ENV' does not exist."
        exit 1
    fi
elif [ ! -f "$APP_DIR/.env" ]; then
    # Look for a local .env in the orchestrator directory matching the app name or default .env
    ORCHESTRATOR_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    if [ -f "$ORCHESTRATOR_DIR/.env.$APP_NAME" ]; then
        echo "🌱 Seeding .env from $ORCHESTRATOR_DIR/.env.$APP_NAME..."
        cp -f "$ORCHESTRATOR_DIR/.env.$APP_NAME" "$APP_DIR/.env"
        chmod 600 "$APP_DIR/.env"
    elif [ -f "$ORCHESTRATOR_DIR/.env" ]; then
        echo "🌱 No app-specific .env found; seeding from orchestrator .env..."
        cp -f "$ORCHESTRATOR_DIR/.env" "$APP_DIR/.env"
        chmod 600 "$APP_DIR/.env"
    else
        echo "ℹ️  No source .env specified and no existing .env found in $APP_DIR. Continuing..."
    fi
else
    echo "ℹ️  Existing $APP_DIR/.env found and preserved."
fi

# 5. Check GHCR / Registry Authentication (Optional helper)
if grep -Eq 'ghcr\.io' "$COMPOSE_FILE"; then
    echo "🔍 GHCR registry image detected in $COMPOSE_FILE."
    if [ -n "$GHCR_TOKEN" ] && [ -n "$GHCR_USERNAME" ]; then
        echo "🔑 Logging in to ghcr.io using provided credentials..."
        echo "$GHCR_TOKEN" | docker login ghcr.io -u "$GHCR_USERNAME" --password-stdin
    fi
fi

# 6. Pull latest pre-built container images from GHCR / registry
echo "📥 Pulling latest pre-built images from registry..."
docker compose -f "$COMPOSE_FILE" pull

# 7. Start/recreate containers with zero-downtime where possible
echo "⚡ Starting containers with updated images..."
docker compose -f "$COMPOSE_FILE" up -d --remove-orphans

# 8. Check health and running status
echo "📊 Current container status for $APP_NAME:"
docker compose -f "$COMPOSE_FILE" ps

# 9. Clean up dangling/unused images to save server disk space
echo "🧹 Cleaning up obsolete docker images..."
docker image prune -f

# 10. Record deployment log
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
mkdir -p "$APPS_ROOT"
touch "$DEPLOYMENT_LOG" 2>/dev/null || true
echo "$TIMESTAMP | $APP_NAME | Deployed via pre-built image pull" >> "$DEPLOYMENT_LOG"

echo "🌐 Traefik automatically discovers and routes traffic to $APP_NAME via Docker labels."
echo "✅ Deployment of $APP_NAME completed successfully!"
