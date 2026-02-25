# Deployment Orchestrator 🚀

A collection of lightweight, production-ready shell scripts to manage application deployments on a VPS/EC2 using Docker and Nginx.

## 🏗️ Architecture Philosophy
- **Secure**: No application ports are ever exposed to the public internet via the firewall.
- **Controlled**: Only Nginx (80/443) and SSH (22) are open.
- **Predictable**: Applications run in isolated Docker containers, proxied via Nginx.
- **Shared Infrastructure**: A global `infra-net` network allows apps to communicate with shared services like Postgres and Redis.

---

## 📂 File Explanations

### 1️⃣ `bootstrap.sh`
**Purpose**: One-time server initialization.
- Updates system packages and installs Docker, Nginx, Certbot, and UFW.
- Creates `/srv/apps` for your deployments.
- **Automatically initializes global infrastructure** (Network, Postgres, Redis).

### 2️⃣ `firewall-setup.sh`
**Purpose**: Secure the server with a strict firewall.
- Allows only ports 22, 80, and 443.

### 3️⃣ `deploy.sh`
**Purpose**: Deploy or update a specific application.
- Supports **Domain-based** or **IP-based** deployment.
- If no domain is provided, it automatically detects your server's Public IP.
- Orchestrates Nginx config and Docker containers.

### 4️⃣ `enable-ssl.sh`
**Purpose**: Enable HTTPS for a domain using Certbot.
- **Blocked for IP addresses** (Let's Encrypt requires a domain).

> [!NOTE]
> **What Certbot does for you:**
> 1. Verifies domain ownership via HTTP challenge.
> 2. Generates a valid SSL certificate.
> 3. Edits Nginx config to add the HTTPS block.
> 4. Configures auto-renewal chron jobs.
> 5. Reloads Nginx to apply changes.

### 5️⃣ `setup-infra.sh`
**Purpose**: Initialize the shared backbone.
- Creates `infra-net` docker network.
- Starts global Postgres and Redis containers.

---

## 🛠️ Global Infrastructure

Shared services are managed in the `infra/` directory. By default, they are connected to the `infra-net` network.

- **Postgres**: `global-postgres:5432`
- **Redis**: `global-redis:6379`

Any app you deploy can join the `infra-net` to access these services without exposing them publicly.

---

## 🚀 Getting Started

1. **Clone this repository** on your production server.
2. **Make scripts executable**:
   ```bash
   chmod +x *.sh
   ```
3. **Initialize the server**:
   ```bash
   sudo ./bootstrap.sh
   sudo ./firewall-setup.sh
   ```
4. **Deploy an app**:
   ```bash
   ./deploy.sh <your-app-name>
   ```
   *Tip: Leave the domain prompt empty if you only want to use the Public IP.*

5. **Enable SSL**:
   ```bash
   ./enable-ssl.sh <your-domain>
   ```