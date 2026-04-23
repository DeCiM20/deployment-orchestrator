# Deployment Orchestrator 🚀

A collection of lightweight, production-ready shell scripts to manage application deployments on a VPS/EC2 using Docker and Nginx.

## 🏗️ Architecture Philosophy

- **Secure**: No application ports are ever exposed to the public internet via the firewall.
- **Controlled**: Only Nginx (80/443) and SSH (22) are open.
- **Predictable**: Applications run in isolated Docker containers, proxied via Nginx.
- **Shared Infrastructure**: A global `internal` network allows apps to communicate with shared services like Postgres and Redis.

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

- **Project-Based Nginx**: Automatically detects `nginx.conf` in your app directory (`/srv/apps/<app-name>/nginx.conf`) and applies it.
- If no `nginx.conf` is provided, it skips Nginx setup but still starts Docker containers.
- Supports **Domain-based** or **IP-based** deployment (via the app's internal config).
- Orchestrates Nginx config and Docker containers.

### 4️⃣ `nginx-template.conf`

**Purpose**: A high-quality reference template for your application's Nginx configuration.

- Includes **Security Headers** (X-Frame-Options, CSP, etc.).
- Includes **Optimized Proxy Settings** and timeouts.
- Designed to be copied into your project as `nginx.conf` and customized.

### 5️⃣ `enable-ssl.sh`

**Purpose**: Enable HTTPS for a domain using Certbot.

- **Blocked for IP addresses** (Let's Encrypt requires a domain).

> [!NOTE]
> **What Certbot does for you:**
>
> 1. Verifies domain ownership via HTTP challenge.
> 2. Generates a valid SSL certificate.
> 3. Edits your custom Nginx config to add the HTTPS block.
> 4. Configures auto-renewal chron jobs.
> 5. Reloads Nginx to apply changes.

### 6️⃣ `setup-infra.sh`

**Purpose**: Initialize the shared backbone.

- Creates `internal` docker network.
- Starts global Postgres and Redis containers.

### 7️⃣ `remove.sh`

**Purpose**: Completely remove an application, its containers, and its Nginx configuration.

### 8️⃣ `restart.sh`

**Purpose**: Quickly restart an application's containers.

---

## 🛠️ Global Infrastructure

Shared services are managed in the `infra/` directory. By default, they are connected to the `internal` network.

- **Postgres**: `global-postgres:5432`
- **Redis**: `global-redis:6379`

Any app you deploy can join the `internal` to access these services without exposing them publicly.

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
4. **Prepare your app folder**:
   - Ensure your app has a `docker-compose.yml`.
   - Add a custom `nginx.conf` if you want Nginx proxying. (See `nginx-template.conf` for a reference).
5. **Deploy**:

   ```bash
   ./deploy.sh <your-app-name>
   ```

6. **Enable SSL** (Optional):
   ```bash
   ./enable-ssl.sh <your-domain>
   ```
