#!/usr/bin/env bash
# Clone an application repository to the apps root.
# Usage: ./clone-app.sh <application> <git_url>
set -e

APP_NAME=$1
GIT_URL=$2
APPS_ROOT="/srv/apps"

# Validate input
if [ -z "$APP_NAME" ] || [ -z "$GIT_URL" ]; then
    echo "❌ Error: App name and Git URL are required."
    echo "Usage: ./clone-app.sh <application> <git_url>"
    exit 1
fi

APP_DIR="$APPS_ROOT/$APP_NAME"

if [ -d "$APP_DIR" ]; then
    echo "❌ Error: Directory $APP_DIR already exists."
    exit 1
fi

echo "🏗️  Cloning $APP_NAME..."
git clone "$GIT_URL" "$APP_DIR"

echo "✅ App $APP_NAME cloned to $APP_DIR"
echo "💡 Now you can run: ./deploy.sh $APP_NAME"
