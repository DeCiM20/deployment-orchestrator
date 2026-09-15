#!/usr/bin/env bash
# Deploy or update an application.
# Usage: ./deploy.sh <application>
set -e
export GIT_TERMINAL_PROMPT=0

APP_NAME=$1
APPS_ROOT="/srv/apps"
DEPLOYMENT_LOG="$APPS_ROOT/deployments.log"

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
    if ! git pull; then
        echo "❌ Error: Git pull failed. This might be due to missing credentials or network issues."
        echo "💡 Tip: If you're being prompted for credentials, try configuring a credential helper:"
        echo "   git config --global credential.helper store"
        echo "   Or use SSH instead of HTTPS for your remote URL."
        exit 1
    fi
fi

if [ ! -f "docker-compose.yml" ] && [ ! -f "compose.yaml" ]; then
    echo "⚠️  Warning: No docker-compose.yml found in $APP_DIR"
    echo "Please ensure your docker-compose file is present before running again."
    exit 1
fi

echo "🏗️  Starting containers..."

# Extract git release tag and commit hash
if [ -d ".git" ]; then
    export RELEASE_TAG=$(git describe --tags --always 2>/dev/null || git rev-parse --short HEAD)
    export GIT_COMMIT_SHA=$(git rev-parse --short HEAD)
    echo "🏷️  Release Tag: $RELEASE_TAG"
    echo "📌 Commit SHA:  $GIT_COMMIT_SHA"
fi

read -r -p "❓ Do you want to do a full build (e.g., dependencies changed)? [y/N] " should_build
should_build=${should_build:-N}

docker compose pull || true

if [[ "$should_build" =~ ^[Yy]$ ]]; then
    echo "🏗️  Running docker compose with --build..."
    docker compose up -d --build
else
    echo "⚡ Running docker compose without --build..."
    docker compose up -d
fi

# 3. Notification (Optional)
# In a Traefik setup, Traefik will automatically pick up the new container via labels.
# You just need to ensure the labels are correct in your app's docker-compose.yml.
echo "🌐 Traefik will automatically detect and route to $APP_NAME if configured with correct labels."

# 4. Show status
echo "📊 Current status of $APP_NAME:"
docker compose ps

# 5. Cleanup old images
echo "🧹 Cleaning up old images..."
docker image prune -f

# 6. Log deployment version
if [ -d ".git" ]; then
    VERSION_HASH=$(git rev-parse --short HEAD)
    COMMIT_MSG=$(git log -1 --format=%s | cut -c1-50)
    TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    
    echo "📝 Logging deployment of $APP_NAME ($VERSION_HASH)..."
    # Ensure log file exists and is writable
    touch "$DEPLOYMENT_LOG" 2>/dev/null || true
    echo "$TIMESTAMP | $APP_NAME | $VERSION_HASH | $COMMIT_MSG" >> "$DEPLOYMENT_LOG"
    echo "$VERSION_HASH" > ".deployed_version"
fi

echo "✅ Deployment of $APP_NAME complete!"
