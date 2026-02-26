#!/usr/bin/env bash
# Initialize global infrastructure (network, postgres, redis).
set -e

echo "🏗️  Setting up global infrastructure..."

# 1. Create docker network if it doesn't exist
if ! docker network ls | grep -q "infra-net"; then
    echo "🌐 Creating docker network: infra-net..."
    docker network create infra-net
else
    echo "✅ Docker network 'infra-net' already exists."
fi

# 2. Get Infrastructure Password
if [ -z "$POSTGRES_PASSWORD" ]; then
    read -sp "🔑 Enter PostgreSQL Password: " POSTGRES_PASSWORD
    echo "" # New line after masked input
fi

if [ -z "$POSTGRES_PASSWORD" ]; then
    echo "❌ Error: PostgreSQL password cannot be empty."
    exit 1
fi

# 3. Start infrastructure containers
INFRA_DIR="$(dirname "$0")/infra"
if [ -d "$INFRA_DIR" ]; then
    echo "🚀 Starting Postgres and Redis..."
    cd "$INFRA_DIR"
    POSTGRES_PASSWORD=$POSTGRES_PASSWORD docker compose up -d
    echo "✅ Infrastructure containers are up."
else
    echo "❌ Error: Infrastructure directory not found at $INFRA_DIR"
    exit 1
fi
