#!/usr/bin/env bash
# Initialize global infrastructure (network, postgres, redis).
set -e

echo "🏗️  Setting up global infrastructure..."

# 1. Create docker networks if they don't exist
for network in "web" "internal"; do
    if ! docker network ls | grep -q "$network"; then
        echo "🌐 Creating docker network: $network..."
        docker network create "$network"
    else
        echo "✅ Docker network '$network' already exists."
    fi
done

# 2. Get Infrastructure Password
if [ -z "$POSTGRES_PASSWORD" ]; then
    read -sp "🔑 Enter PostgreSQL Password: " POSTGRES_PASSWORD
    echo "" # New line after masked input
fi

if [ -z "$POSTGRES_PASSWORD" ]; then
    echo "❌ Error: PostgreSQL password cannot be empty."
    exit 1
fi

# 3. Start Traefik
TRAEFIK_DIR="$(dirname "$0")/traefik"
if [ -d "$TRAEFIK_DIR" ]; then
    echo "🚀 Starting Traefik..."
    cd "$TRAEFIK_DIR"
    docker compose up -d
    echo "✅ Traefik is up."
else
    echo "❌ Error: Traefik directory not found at $TRAEFIK_DIR"
    exit 1
fi

# 4. Start infrastructure containers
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
