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

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ANSWERS_FILE="$ROOT_DIR/setup.answers.log"

log_answer() {
    local question="$1"
    local answer="$2"
    local timestamp
    timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    mkdir -p "$ROOT_DIR"
    echo "[$timestamp] Question: $question | Answer: $answer" >> "$ANSWERS_FILE"
    chmod 600 "$ANSWERS_FILE" 2>/dev/null || true
}

# 2. Get ACME Email for Let's Encrypt
if [ -z "$ACME_EMAIL" ]; then
    read -rp "📧 Enter email for Let's Encrypt (ACME): " ACME_EMAIL
    echo ""
fi

if [ -z "$ACME_EMAIL" ]; then
    echo "❌ Error: ACME email cannot be empty."
    exit 1
fi

export ACME_EMAIL
log_answer "Enter email for Let's Encrypt (ACME)" "$ACME_EMAIL"


# 3. Start Traefik
TRAEFIK_DIR="$ROOT_DIR/traefik"
if [ -d "$TRAEFIK_DIR" ]; then
    echo "🚀 Starting Traefik..."

    # Render traefik.yml from template with environment variables
    if [ -f "$TRAEFIK_DIR/config/traefik.template.yml" ]; then
        envsubst < "$TRAEFIK_DIR/config/traefik.template.yml" > "$TRAEFIK_DIR/config/traefik.yml"
    fi


    # Ensure acme.json has correct permissions (required by Traefik)
    touch "$TRAEFIK_DIR/config/acme.json"
    chmod 600 "$TRAEFIK_DIR/config/acme.json"

    cd "$TRAEFIK_DIR"
    ACME_EMAIL=$ACME_EMAIL docker compose up -d
    echo "✅ Traefik is up."
else
    echo "❌ Error: Traefik directory not found at $TRAEFIK_DIR"
    exit 1
fi

# 4. Optional: Start Redis
read -r -p "❓ Do you want to install and run shared Redis? [y/N]: " INSTALL_REDIS
INSTALL_REDIS=${INSTALL_REDIS:-N}
log_answer "Do you want to install and run shared Redis?" "$INSTALL_REDIS"
if [[ "$INSTALL_REDIS" =~ ^[Yy]$ ]]; then
    REDIS_DIR="$ROOT_DIR/infra/redis"
    if [ -d "$REDIS_DIR" ]; then
        echo "🚀 Starting Redis..."
        cd "$REDIS_DIR"
        docker compose up -d
        echo "✅ Redis is up."
    else
        echo "❌ Error: Redis directory not found at $REDIS_DIR"
    fi
fi

# 5. Optional: Start PostgreSQL (invoking standalone postgres.sh)
read -r -p "❓ Do you want to install and run PostgreSQL? [y/N]: " INSTALL_POSTGRES
INSTALL_POSTGRES=${INSTALL_POSTGRES:-N}
log_answer "Do you want to install and run PostgreSQL?" "$INSTALL_POSTGRES"
if [[ "$INSTALL_POSTGRES" =~ ^[Yy]$ ]]; then
    bash "$SCRIPT_DIR/postgres.sh"
else
    echo "⏭️  Skipping PostgreSQL setup. You can run ./setup/postgres.sh at any time later."
fi



