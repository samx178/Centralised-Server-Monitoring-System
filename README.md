# Centralized Backend Logging & Observability Platform

A production-grade, fully reproducible, centralized logging and observability platform built with **Grafana**, **Loki**, **Grafana Alloy**, **Nginx**, and **Docker Compose**.

Designed for multiple backend microservices running across multiple AWS EC2 instances.

---

## 🌟 Primary Architecture Principle: ZERO HARDCODED INFRASTRUCTURE

This codebase enforces strict dynamic infrastructure discovery:
- ❌ **No hardcoded container IDs** or `/var/lib/docker/containers/...` file paths.
- ❌ **No hardcoded EC2 IP addresses** or static server lists.
- ❌ **No static backend application names** inside log collector configurations.
- ❌ **No manual Grafana dashboard modifications** when onboarding new services.

### How Dynamic Discovery Works
```
Application EC2 Instance
       │
       ├── Docker Containers (stdout/stderr)
       │        │ (with metadata labels: application, service, environment)
       │        ▼
       │  /var/run/docker.sock
       │        │
       └────────┼──────> Grafana Alloy (discovery.docker engine)
                │              │
                │              ▼ Extracts labels dynamically
                └──────> Central Loki Server
                               │
                               ▼
                       Grafana Dashboard (Populates dropdown filters dynamically)
```

When a container is recreated (`docker compose down && docker compose up`) or rebuilt (`--build`), its Docker container ID changes. Grafana Alloy automatically tracks Docker Engine lifecycle events via `/var/run/docker.sock` and seamlessly resumes log scraping without losing log streams or requiring config reloads.

---

## 🛠️ Technology Stack

| Layer | Component | Description |
| :--- | :--- | :--- |
| **Log Storage Engine** | [Grafana Loki](https://grafana.com/oss/loki/) v3.0.0 | High-performance, indexless log database with 7-day retention and S3 migration readiness |
| **Log Collector** | [Grafana Alloy](https://grafana.com/docs/alloy/latest/) v1.1.0 | Modern River-based log scraping agent with dynamic Docker discovery |
| **Visualization UI** | [Grafana](https://grafana.com/oss/grafana/) v10.4.0 | Real-time log analytics dashboard with dynamic LogQL label variables |
| **Reverse Proxy** | Nginx v1.25 | SSL/TLS edge proxy forwarding to Grafana and blocking public access to Loki |
| **Orchestration** | Docker Compose v2.20+ | Multi-container reproducible stack |

---

## 📁 Repository Structure

```
centralized-logging/
├── README.md                          # Main project documentation & quickstart
├── .env.example                       # Environment template with sensible defaults
├── docker-compose.yml                 # Central Logging Server stack definition
├── docker-compose.test-apps.yml       # Mock backend microservices for instant local testing
│
├── alloy/
│   └── config.alloy                   # Grafana Alloy dynamic Docker discovery configuration
│
├── loki/
│   └── loki-config.yml                # Loki storage, compaction, and retention configuration
│
├── grafana/
│   ├── provisioning/
│   │   ├── datasources/loki.yml       # Automated Loki datasource provisioning
│   │   └── dashboards/dashboards.yml # Automated dashboard provider provisioning
│   └── dashboards/
│       └── backend-logs.json          # Dynamic Grafana Backend Logs Dashboard
│
├── nginx/
│   ├── nginx.conf                     # HTTPS reverse proxy configuration & security rules
│   └── ssl/                           # TLS certificate storage (.gitignored)
│
├── agent/                             # Standalone agent package for remote Application EC2s
│   ├── README.md                      # Onboarding guide for Application EC2 servers
│   ├── docker-compose.alloy.yml       # Standalone Alloy agent compose file
│   └── config.alloy                   # Remote Alloy river configuration
│
├── scripts/
│   ├── install.sh                     # System prerequisite validation & directory setup
│   ├── deploy.sh                      # Idempotent deployment script
│   ├── update.sh                     # Zero-downtime stack update script
│   ├── backup.sh                      # Data & configuration backup script
│   ├── status.sh                      # Service status & endpoint health check script
│   └── generate-ssl.sh                # Helper script generating self-signed SSL certificates
│
├── docs/
│   ├── architecture.md                # System topology and metadata taxonomy
│   ├── deployment.md                  # AWS EC2 production deployment step-by-step
│   ├── configuration.md               # Retention tuning and S3 storage migration reference
│   ├── troubleshooting.md            # Diagnostic commands and operational remedies
│   └── onboarding_new_backend.md      # Guide for developers adding labels to new backends
│
└── tests/
    ├── test_all.sh                    # POSIX bash runner executing all 10 PRD tests
    ├── test_all.ps1                   # Windows PowerShell test runner
    └── generate_test_logs.py          # Python test runner querying Loki API endpoints
```

---

## 🚀 Quickstart — Local Development & Testing

You can spin up the entire platform and test log ingestion locally in under 2 minutes.

### Step 1: Clone Repository
```bash
git clone https://github.com/your-org/centralized-logging.sub.git
cd centralized-logging
```

### Step 2: Initialize Environment & SSL Certificates
```bash
bash scripts/install.sh
```

### Step 3: Start Central Logging Server Stack
```bash
bash scripts/deploy.sh
```

### Step 4: Launch Mock Backend Microservices
```bash
docker compose -f docker-compose.test-apps.yml up -d
```

### Step 5: Open Grafana Dashboard
1. Open `https://localhost` (or `http://localhost:3000`) in your browser.
2. Log in with credentials from `.env` (default: `admin` / `admin_secret_password`).
3. You will immediately land on the **Backend Logs Dashboard**:
   - **EC2 Instance**: Select `$__all` or `ec2-central-logging-server`.
   - **Backend Application**: Select `auth-service` or `payment-service`.
   - View real-time log streams, total log metrics, error rates, and filter by text search!

---

## 🌐 Production AWS Deployment

Refer to [docs/deployment.md](file:///c:/Users/Samarth/Downloads/Centralised%20logging%20system/docs/deployment.md) for full instructions.

1. **Provision EC2 Instance**: Provision an Ubuntu 22.04 LTS instance for the Central Logging Server.
2. **Configure Security Group**:
   - Inbound `80` (HTTP) & `443` (HTTPS) from Internet `0.0.0.0/0`.
   - Inbound `3100` (TCP) ONLY from Application EC2 Security Group ID / Private Subnet CIDR.
3. **Deploy Repository**:
   ```bash
   git clone <repo_url> && cd centralized-logging
   cp .env.example .env
   # Edit .env with production passwords and domain names
   bash scripts/install.sh
   bash scripts/deploy.sh
   ```

---

## 🏷️ Onboarding a New Backend Container

To connect a new backend service, simply add metadata labels to your application's `docker-compose.yml`:

```yaml
services:
  order-service:
    image: company/order-service:latest
    labels:
      logging: "true"
      application: "order-service"
      service: "orders-api"
      role: "backend"
      environment: "production"
```

No changes are required in central configuration or Grafana dashboards. The service will automatically appear in Grafana dropdowns! See [docs/onboarding_new_backend.md](file:///c:/Users/Samarth/Downloads/Centralised%20logging%20system/docs/onboarding_new_backend.md) for details.

---

## 🧪 Testing & Verification Suite

Execute the automated verification suite to validate all 10 PRD acceptance criteria:

**On Linux / macOS**:
```bash
bash tests/test_all.sh
```

**On Windows (PowerShell)**:
```powershell
.\tests\test_all.ps1
```

The test runner validates:
1. Basic Log Ingestion
2. Container Recreation Resilience (`docker compose down && up`)
3. Container Rebuild Resilience (`docker compose up --build`)
4. Independent Multi-backend Log Stream Separation
5. Dynamic Instance Labeling
6. Dynamic Grafana Dashboard Variable Population
7. Log Text Search
8. Real-time Live Log Streaming
9. Loki Temporary Downtime App Resilience
10. Security Isolation (Loki Port 3100 Public Route Blocking)

---

## 🔐 Security & Operations

- **Private Ingestion**: Loki runs strictly inside private networks. Public requests to `/loki/` via Nginx receive `HTTP 403 Forbidden`.
- **Secrets Management**: Credentials and passwords are managed exclusively via `.env` files and never committed to Git.
- **Backups**: Run `bash scripts/backup.sh` to generate timestamped archives of configs and Loki log storage.

---

## 📄 License
MIT License. Free for commercial and non-commercial use.
