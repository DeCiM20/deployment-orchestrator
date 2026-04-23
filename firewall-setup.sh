#!/usr/bin/env bash
# One-time firewall initialization.
# 3. Only Traefik (80/443) and SSH (22) will be public.
set -e

echo "🛡️ Setting up UFW firewall..."

# Default policies
ufw default deny incoming
ufw default allow outgoing

# Allow standard ports
echo "🔓 Allowing SSH, HTTP, and HTTPS..."
ufw allow 22
ufw allow 80
ufw allow 443

# Enable firewall
echo "🚀 Enabling UFW..."
# --force to avoid interactive prompt
ufw --force enable

# Show status
ufw status verbose

echo "✅ Firewall setup complete. Apps should only be accessible via Traefik proxy."
