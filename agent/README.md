# Application EC2 Logging Agent (Grafana Alloy)

This directory contains the standalone deployment package for installing **Grafana Alloy** as a log collector on target Application EC2 instances.

---

## Architecture Overview

```
Application EC2 Server
┌──────────────────────────────────────────────┐
│  Docker Container (Backend A) -> stdout     │
│  Docker Container (Backend B) -> stdout     │
│                     │                        │
│                     ▼                        │
│             /var/run/docker.sock             │
│                     │                        │
│                     ▼                        │
│             Grafana Alloy Agent              │
└─────────────────────┬────────────────────────┘
                      │ Private AWS Network (Port 3100)
                      ▼
            Central Loki Logging Server
```

---

## Onboarding a New Application EC2 Instance

### Step 1: Copy Agent Directory to Target EC2
Copy the `agent/` folder to the target EC2 server:
```bash
scp -r agent/ ubuntu@<APP_EC2_PRIVATE_IP>:~/alloy-agent
```

### Step 2: Configure Environment Variables
On the application EC2 server, set the `LOKI_URL` (pointing to Central Loki private IP) and `EC2_INSTANCE_ID`:

```bash
cd ~/alloy-agent

cat <<EOF > .env
LOKI_URL=http://<CENTRAL_LOGGING_EC2_PRIVATE_IP>:3100/loki/api/v1/push
EC2_INSTANCE_ID=ec2-prod-app-01
ENVIRONMENT=production
EOF
```

### Step 3: Start the Alloy Agent Container
```bash
docker compose -f docker-compose.alloy.yml up -d
```

### Step 4: Deploy Your Backend Containers
Ensure your application containers publish stdout/stderr logs and add metadata labels in `docker-compose.yml`:

```yaml
services:
  my-backend:
    image: my-backend-image:latest
    labels:
      logging: "true"
      application: "order-service"
      service: "orders"
      role: "backend"
      environment: "production"
```

Once started, Grafana Alloy automatically discovers your container via `/var/run/docker.sock` and streams logs to Loki. No changes are required on the central logging server or Grafana dashboard!
