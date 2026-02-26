#!/usr/bin/env bash
# Dynamic, interactive Nginx configuration generator.
# Works for containers (proxies) and static frontends.
set -e

# Constants
NGINX_AVAILABLE="/etc/nginx/sites-available"
NGINX_ENABLED="/etc/nginx/sites-enabled"

# Functions

# Print header
print_header() {
    echo "🌐 Nginx Interactive Config Generator"
}

# Collect user input
collect_input() {
    read -p "🔹 Application name: " APP_NAME
    if [[ -z "$APP_NAME" ]]; then echo "❌ App name is required."; exit 1; fi

    echo "🔹 Routing type:"
    echo "  1) Domain-based (e.g. app.example.com)"
    echo "  2) Path-based (e.g. server-ip/app1)"
    read -p "Selection [1-2]: " ROUTE_TYPE_CHOICE

    if [[ "$ROUTE_TYPE_CHOICE" == "1" ]]; then
        ROUTE_TYPE="domain"
        read -p "🔹 Domain name: " DOMAIN
    else
        ROUTE_TYPE="path"
        DOMAIN="_"
        read -p "🔹 Base path (e.g. app1): " BASE_PATH
        # Remove leading slash if provided
        BASE_PATH="${BASE_PATH#/}"
    fi

    echo "🔹 What components does this app have?"
    echo "  1) Only backend(s)"
    echo "  2) Frontend + Backend(s)"
    read -p "Selection [1-2]: " COMPONENT_CHOICE

    HAS_FRONTEND=false
    if [[ "$COMPONENT_CHOICE" == "2" ]]; then
        HAS_FRONTEND=true
        read -p "🔹 Static folder path (e.g. /srv/apps/$APP_NAME/frontend): " STATIC_PATH
    fi

    read -p "🔹 How many backend services? (e.g. 1): " BACKEND_COUNT
    BACKENDS=()
    for ((i=1; i<=BACKEND_COUNT; i++)); do
        echo "Backend Service #$i"
        read -p "  Path prefix (e.g. /api or /): " B_PATH
        read -p "  Internal port (e.g. 4000): " B_PORT
        read -p "  Strip prefix? (y/n): " B_STRIP
        
        # Ensure path starts with /
        if [[ ! "$B_PATH" =~ ^/ ]]; then B_PATH="/$B_PATH"; fi
        
        BACKENDS+=("$B_PATH|$B_PORT|$B_STRIP")
    done
}

# Generate a single location block for a backend
generate_backend_location() {
    local b_path=$1
    local b_port=$2
    local b_strip=$3
    local full_path="$b_path"

    if [[ "$ROUTE_TYPE" == "path" ]]; then
        full_path="/$BASE_PATH$b_path"
        # Avoid double slashes if b_path is /
        full_path=$(echo "$full_path" | sed 's/\/\//\//g')
    fi

    cat <<EOF
    location $full_path {
EOF

    if [[ "$b_strip" == "y" || "$b_strip" == "Y" ]]; then
        # If it's path-based, we need to strip /$BASE_PATH$b_path
        # But rewrite rules in nginx are tricky. 
        # For simplicity, we use rewrite if b_path is not /
        if [[ "$b_path" != "/" ]]; then
            cat <<EOF
        rewrite ^$full_path(.*) /\$1 break;
EOF
        elif [[ "$ROUTE_TYPE" == "path" ]]; then
            cat <<EOF
        rewrite ^/$BASE_PATH(.*) /\$1 break;
EOF
        fi
    fi

    cat <<EOF
        proxy_pass http://127.0.0.1:$b_port;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host \$host;
        proxy_cache_bypass \$http_upgrade;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
EOF
}

# Build the full configuration
build_config() {
    CONFIG_CONTENT="server {
    listen 80;
    server_name $DOMAIN;

"

    # Frontend Static block
    if [[ "$HAS_FRONTEND" == "true" ]]; then
        local fe_path="/"
        if [[ "$ROUTE_TYPE" == "path" ]]; then
            fe_path="/$BASE_PATH/"
        fi
        
        CONFIG_CONTENT+="$(cat <<EOF
    location $fe_path {
        alias $STATIC_PATH/;
        index index.html;
        try_files \$uri \$uri/ /index.html;
    }

EOF
)"
    fi

    # Backend blocks
    for be in "${BACKENDS[@]}"; do
        IFS='|' read -r b_path b_port b_strip <<< "$be"
        CONFIG_CONTENT+="$(generate_backend_location "$b_path" "$b_port" "$b_strip")"
        CONFIG_CONTENT+=$'\n'
    done

    CONFIG_CONTENT+="}"
}

# Apply configuration
apply_config() {
    NGINX_CONF="$NGINX_AVAILABLE/$APP_NAME.conf"
    
    echo -e "\n GENERATED CONFIG"
    echo "$CONFIG_CONTENT"

    if [ -f "$NGINX_CONF" ]; then
        read -p "⚠️  File $NGINX_CONF already exists. Overwrite? (y/n): " CONFIRM
        if [[ "$CONFIRM" != "y" && "$CONFIRM" != "Y" ]]; then
            echo "❌ Aborted."
            exit 1
        fi
    fi

    echo "$CONFIG_CONTENT" | sudo tee "$NGINX_CONF" > /dev/null
    
    # Enable if not already
    if [ ! -L "$NGINX_ENABLED/$APP_NAME.conf" ]; then
        sudo ln -s "$NGINX_CONF" "$NGINX_ENABLED/"
    fi

    echo "🧪 Testing Nginx configuration..."
    if sudo nginx -t; then
        echo "♻️  Reloading Nginx..."
        sudo systemctl reload nginx
        echo "✅ Success! Nginx configuration updated."
    else
        echo "❌ Nginx test failed! Configuration was written but NOT applied."
        exit 1
    fi
}

# Main Execution

print_header
collect_input
build_config
apply_config
