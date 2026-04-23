# Deployment Orchestrator 🚀

A collection of lightweight, production-ready shell scripts to manage application deployments on a VPS/EC2 using Docker and Traefik.

## 🏗️ Architecture Philosophy

- **Secure**: No application ports are ever exposed to the public internet via the firewall.
- **Controlled**: Only Traefik (80/443) and SSH (22) are open.
- **Isolated**: Dual-network structure (`web` and `internal`) ensures databases are never reachable from the internet.
- **Automated SSL**: SSL certificates are automatically managed and renewed by Traefik using Let's Encrypt.
- **Dynamic**: Applications are automatically discovered and routed by Traefik using Docker labels.

---

## 📂 File Explanations

### 1️⃣ `bootstrap.sh`

**Purpose**: One-time server initialization.

- Updates system packages and installs Docker and UFW.
- Creates `/srv/apps` for your deployments.
- **Automatically initializes global infrastructure** (Networks, Traefik, Postgres, Redis).

### 2️⃣ `firewall-setup.sh`

**Purpose**: Secure the server with a strict firewall.

- Allows only ports 22, 80, and 443.

### 3️⃣ `deploy.sh`

**Purpose**: Deploy or update a specific application.

- Pulls the latest code and restarts containers via `docker compose`.
- **Automatic Routing**: In a Traefik setup, Traefik will automatically pick up the new container via labels.
- You must ensure the correct Traefik labels are present in your app's `docker-compose.yml`.

### 4️⃣ `setup-infra.sh`

**Purpose**: Initialize the shared backbone.

- Creates `web` and `internal` docker networks.
- Starts Traefik (Reverse Proxy & SSL).
- Starts global Postgres and Redis containers on the `internal` network.

### 5️⃣ `remove.sh`

**Purpose**: Completely remove an application and its containers.

### 6️⃣ `restart.sh`

**Purpose**: Quickly restart an application's containers.

---

## 🛠️ Global Infrastructure

Shared services are managed in the `infra/` directory.

- **Postgres**: `postgres:5432` (Only accessible via `internal` network)
- **Redis**: `redis:6379` (Only accessible via `internal` network)
- **Traefik**: Automated reverse proxy on the `web` network.

Any app you deploy can join the `web` network to be discovered by Traefik and the `internal` network to access shared databases without exposing them publicly.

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
   - Add Traefik labels to your app's services for routing and SSL.
5. **Deploy**:

   ```bash
   ./deploy.sh <your-app-name>
   ```

## 🔒 Traefik Configuration

Your application's `docker-compose.yml` should include labels like:

```yaml
services:
  myapp:
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.myapp.rule=Host(`yourdomain.com`)"
      - "traefik.http.routers.myapp.entrypoints=websecure"
      - "traefik.http.routers.myapp.tls.certresolver=letsencrypt"
    networks:
      - web
      - internal
```
