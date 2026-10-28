#!/usr/bin/env bash
# Initialize standalone PostgreSQL on the internal network.
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
POSTGRES_COMPOSE_DIR="$ROOT_DIR/infra/postgres"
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

echo "🐘 Setting up standalone PostgreSQL..."

# 1. Ensure internal network exists
if ! docker network ls --format '{{.Name}}' | grep -Eq '^internal$'; then
    echo "🌐 Creating internal docker network..."
    docker network create internal
else
    echo "✅ Docker network 'internal' is ready."
fi

# 2. Get Infrastructure Password
if [ -z "$POSTGRES_PASSWORD" ]; then
    read -rsp "🔑 Enter PostgreSQL Password: " POSTGRES_PASSWORD
    echo ""
fi

if [ -z "$POSTGRES_PASSWORD" ]; then
    echo "❌ Error: PostgreSQL password cannot be empty."
    exit 1
fi

export POSTGRES_PASSWORD
export POSTGRES_USER=${POSTGRES_USER:-postgres}
export POSTGRES_DB=${POSTGRES_DB:-postgres}

log_answer "Enter PostgreSQL User" "$POSTGRES_USER"
log_answer "Enter PostgreSQL DB Name" "$POSTGRES_DB"
log_answer "Enter PostgreSQL Password" "$POSTGRES_PASSWORD"


# 3. Start PostgreSQL container
if [ ! -f "$POSTGRES_COMPOSE_DIR/docker-compose.yml" ]; then
    echo "❌ Error: Docker compose file not found at $POSTGRES_COMPOSE_DIR/docker-compose.yml"
    exit 1
fi

echo "🚀 Starting PostgreSQL container..."
cd "$POSTGRES_COMPOSE_DIR"
docker compose up -d


echo "✅ PostgreSQL is running on the 'internal' network (postgres:5432)."
