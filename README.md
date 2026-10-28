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

### 2️⃣ `setup/firewall.sh`

**Purpose**: Secure the server with a strict firewall.

- Allows only ports 22, 80, and 443.


### 3️⃣ `deploy.sh`

**Purpose**: Deploy or update an application using pre-built images from GitHub Container Registry (GHCR) or Docker Hub.

- **Zero on-server builds**: Offloads image compilation to your CI/CD or local machine.
- Pulls the latest pre-built container images and recreates containers.
- **Seeds `.env`**: Automatically seeds or updates the app's `.env` in the target folder (`/srv/apps/<app-name>/.env`).
- **Automatic Routing**: Traefik discovers updated containers via Docker labels.

```bash
# Deploy with existing .env in app directory:
./deploy.sh <app-folder-name>

# Deploy and seed/update .env from a source file:
./deploy.sh <app-folder-name> /path/to/source.env
```

### 4️⃣ `setup/infra.sh`

**Purpose**: Initialize the shared backbone.

- Creates `web` and `internal` docker networks.
- Starts Traefik (Reverse Proxy & SSL).
- Prompts whether to install shared Redis and PostgreSQL.
- **Records answers**: All prompts and user inputs are timestamped and recorded in `setup.answers.log`.

### 5️⃣ `setup/postgres.sh`

**Purpose**: Standalone PostgreSQL setup.

- Can be run at any time independently to spin up shared PostgreSQL on the `internal` network (`postgres:5432`).
- Can also be invoked during `./setup/infra.sh`.
- Records user credentials/answers in `setup.answers.log`.



### 6️⃣ `remove.sh`

**Purpose**: Completely remove an application and its containers.

### 7️⃣ `restart.sh`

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
   chmod +x *.sh setup/*.sh
   ```
3. **Initialize the server**:
   ```bash
   sudo ./bootstrap.sh
   sudo ./setup/firewall.sh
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
