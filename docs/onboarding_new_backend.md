# Onboarding a New Backend Container

This step-by-step guide explains how to deploy a new backend container so that its logs are automatically scraped, labeled, and indexed in Grafana without changing central logging configuration or Grafana dashboards.

---

## Zero Configuration Principle

You do **NOT** need to:
- Edit Loki config files.
- Edit Grafana Alloy config files.
- Modify Grafana dashboard JSON.
- SSH into the central logging server.

---

## Required Docker Container Metadata

When deploying a new backend microservice, write logs to `stdout`/`stderr` and attach metadata labels in your project's `docker-compose.yml`.

### Example `docker-compose.yml` for New Backend:

```yaml
version: '3.8'

services:
  order-service:
    image: your-registry/order-service:v1.2.0
    container_name: order_service_backend
    restart: always
    
    # Write stdout/stderr logs naturally in application code
    # (e.g., console.log, python logging.getLogger, logback, log4j)
    
    labels:
      logging: "true"
      application: "order-service"
      service: "orders-api"
      role: "backend"
      environment: "production"

    ports:
      - "8080:8080"
```

---

## Verification Steps

1. Start your container on the Application EC2 server:
   ```bash
   docker compose up -d
   ```
2. Open Grafana at `https://logs.yourcompany.com`.
3. Select the **Backend Logs Dashboard**.
4. Open the **Backend Application** filter dropdown:
   - `order-service` will automatically appear in the list.
5. Select `order-service` to view its real-time log stream.
