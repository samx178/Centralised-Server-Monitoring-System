# Deployment Guide — Centralized Backend Logging Platform

This document describes how to deploy the Centralized Backend Logging Platform to an AWS EC2 instance.

---

## Prerequisites

1. **AWS EC2 Central Instance**:
   - Ubuntu 22.04 LTS / Amazon Linux 2023 (Recommended: `t3.medium` or higher with 20GB+ EBS).
2. **AWS Security Group Configuration**:
   - Inbound Rule 1: HTTP `80` (0.0.0.0/0) -> For Nginx HTTP redirect.
   - Inbound Rule 2: HTTPS `443` (0.0.0.0/0) -> For Grafana web access.
   - Inbound Rule 3: TCP `3100` (Application EC2 Security Group ID / Private Subnet CIDR ONLY) -> For Alloy agent log ingestion. **DO NOT expose 3100 to 0.0.0.0/0**.
3. **Software Installed on Central EC2**:
   - Git, Docker (`24.0+`), Docker Compose (`v2.20+`).

---

## Step-by-Step Production Deployment

### Step 1: Clone Repository on Central EC2
```bash
git clone https://github.com/your-org/centralized-logging.git /opt/centralized-logging
cd /opt/centralized-logging
```

### Step 2: Configure Environment
Copy `.env.example` to `.env` and set production secrets:
```bash
cp .env.example .env
nano .env
```
Key parameters to update:
```env
GRAFANA_ADMIN_PASSWORD=SetAStrongRandomPasswordHere!
DOMAIN_NAME=logs.yourcompany.com
EC2_INSTANCE_ID=ec2-central-logging
ENVIRONMENT=production
```

### Step 3: Run Installation Script
```bash
bash scripts/install.sh
```
This script validates Docker, initializes directories (`loki/data`, `grafana/data`), and generates initial SSL certificates.

### Step 4: Add Domain SSL Certificate (Optional / Production)
For production domains, place your Let's Encrypt / Certbot SSL certificates into `nginx/ssl/`:
- `nginx/ssl/server.crt`
- `nginx/ssl/server.key`

### Step 5: Deploy Services
```bash
bash scripts/deploy.sh
```
The script brings up Loki, Grafana, Nginx, and local Alloy agent in detached mode and verifies health endpoints.

### Step 6: Verify Deployment
Run status verification:
```bash
bash scripts/status.sh
```
Open `https://logs.yourcompany.com` in your web browser and log into Grafana with `GRAFANA_ADMIN_USER` and `GRAFANA_ADMIN_PASSWORD`.

---

## Deploying Mock Backend Applications for Validation

To verify the stack immediately on local or staging instances:
```bash
docker compose -f docker-compose.test-apps.yml up -d
```
Log lines from `auth-service` and `payment-service` will begin streaming into Loki within 5 seconds and show up in Grafana automatically.
