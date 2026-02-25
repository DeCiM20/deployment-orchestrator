# Deployment Orchestrator 🚀

A collection of lightweight, production-ready shell scripts to manage application deployments on a VPS/EC2 using Docker and Nginx.

## 🏗️ Architecture Philosophy
- **Secure**: No application ports are ever exposed to the public internet via the firewall.
- **Controlled**: Only Nginx (80/443) and SSH (22) are open.
- **Predictable**: Applications run in isolated Docker containers, proxied via Nginx.

---

## 📂 File Explanations

### 1️⃣ `bootstrap.sh`
**Purpose**: One-time server initialization.
- Updates system packages
- Installs Docker & Docker Compose
- Installs Nginx, Certbot (for SSL), & UFW
- Creates `/srv/apps` for your deployments

**Example**:
```bash
sudo ./bootstrap.sh
```

### 2️⃣ `firewall-setup.sh`
**Purpose**: Secure the server with a strict firewall.
- Sets "Deny All" as default for incoming traffic
- Allows ports 22, 80, and 443

**Example**:
```bash
sudo ./firewall-setup.sh
```

### 3️⃣ `deploy.sh`
**Purpose**: Deploy or update a specific application.
- Prompts for Domain and Port on first run
- Uses `create-nginx.sh` for proxy configuration
- Runs `docker compose up -d`

**Example**:
```bash
./deploy.sh my-api
```

### 4️⃣ `create-nginx.sh`
**Purpose**: Generate Nginx configuration safely.
- Copies template and replaces placeholders
- Handles symlinking and service reload

**Example**:
```bash
./create-nginx.sh my-api api.example.com 8080
```

### 5️⃣ `enable-ssl.sh`
**Purpose**: Enable HTTPS for a domain using Certbot.
- Wraps Certbot's Nginx plugin

**Example**:
```bash
./enable-ssl.sh api.example.com
```

### 6️⃣ `restart.sh`
**Purpose**: Safely restart an existing application.
```bash
./restart.sh my-api
```

### 7️⃣ `logs.sh`
**Purpose**: Quickly view real-time logs for an application.
```bash
./logs.sh my-api
```

### 8️⃣ `remove.sh`
**Purpose**: **(Destructive)** Completely delete an application and its configuration.
```bash
./remove.sh my-api
```

### 9️⃣ `nginx-template.conf`
**Purpose**: Reusable Nginx configuration template.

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
5. **Enable SSL** (Optional but recommended):
   ```bash
   ./enable-ssl.sh <your-domain>
   ```