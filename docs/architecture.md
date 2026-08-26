# Architecture Specification — Centralized Backend Logging & Observability Platform

## 1. System Overview

The Centralized Backend Logging Platform is designed to collect, index, store, and visualize logs from multiple backend microservices running inside Docker containers across multiple AWS EC2 instances.

The core principle driving the entire architecture is **Zero Hardcoded Infrastructure**. The platform dynamically discovers running containers, extracts metadata, and categorizes log streams without relying on hardcoded container IDs, host IPs, or manually maintained application lists.

---

## 2. Component Topology

```
                                  INTERNET
                                     │
                                     ▼
                              logs.example.com
                                     │
                                  HTTPS 443
                                     │
                                     ▼
                            ┌─────────────────┐
                            │   NGINX PROXY   │
                            └────────┬────────┘
                                     │
                                     ▼
                            ┌─────────────────┐
                            │   GRAFANA UI    │
                            └────────┬────────┘
                                     │
                                     │ LogQL Query
                                     ▼
                            ┌─────────────────┐
                            │   LOKI SERVER   │ (Port 3100 - Private SG)
                            └────────▲────────┘
                                     │
                                     │ Push Logs (/loki/api/v1/push)
            ┌────────────────────────┼────────────────────────┐
            │                        │                        │
            ▼                        ▼                        ▼
     ┌──────────────┐         ┌──────────────┐         ┌──────────────┐
     │ Application  │         │ Application  │         │ Application  │
     │    EC2 #1    │         │    EC2 #2    │         │    EC2 #3    │
     │              │         │              │         │              │
     │ ┌──────────┐ │         │ ┌──────────┐ │         │ ┌──────────┐ │
     │ │Backend A │ │         │ │Backend C │ │         │ │Backend E │ │
     │ └────┬─────┘ │         │ └────┬─────┘ │         │ └────┬─────┘ │
     │      │stdout │         │      │stdout │         │      │stdout │
     │      ▼       │         │      ▼       │         │      ▼       │
     │ /var/run/    │         │ /var/run/    │         │ /var/run/    │
     │ docker.sock  │         │ docker.sock  │         │ docker.sock  │
     │      │       │         │      │       │         │      │       │
     │      ▼       │         │      ▼       │         │      ▼       │
     │ Grafana Alloy│         │ Grafana Alloy│         │ Grafana Alloy│
     └──────────────┘         └──────────────┘         └──────────────┘
```

---

## 3. Core Architectural Components

### 3.1 Logging Server (Central Node)
- **Loki**: Indexless, highly compressed log aggregation engine. Stores indices and chunks locally (TSDB format) with 7-day retention. Designed to allow seamless future migration to AWS S3.
- **Grafana**: Web interface provisioned with Loki datasource and dynamic dashboards.
- **Nginx**: Edge reverse proxy handling TLS termination, forwarding `:443` to Grafana `:3000`, and strictly forbidding public access to Loki `:3100`.

### 3.2 Application Servers (Agent Nodes)
- **Grafana Alloy**: Native log collection agent running on every EC2 instance.
- **Dynamic Docker Discovery**: Connects directly to `/var/run/docker.sock` to detect container lifecycle events.
- **Container Re-creation Safety**: Automatically resumes scraping when containers are stopped, recreated (`docker compose down && docker compose up`), or rebuilt without requiring configuration reloads.

---

## 4. Metadata Taxonomy & Loki Labels

To optimize Loki index performance and prevent high-cardinality label explosions, only low-cardinality metadata is promoted to Loki labels:

| Label Name | Source | Description | Example Values |
| :--- | :--- | :--- | :--- |
| `instance` | AWS IMDS / Hostname | EC2 server identity | `ec2-prod-app-01`, `i-0a1b2c3d4e` |
| `application` | Docker label `application` | Logical application name | `auth-service`, `payment-service` |
| `service` | Docker label `service` | Microservice component | `authentication`, `checkout` |
| `environment` | Docker label `environment` | Environment stage | `production`, `staging` |
| `role` | Docker label `role` | Node function | `backend`, `worker`, `api-gateway` |
| `container` | Docker API | Container name | `test_auth_service` |
| `level` | Log Parser | Parsed log level | `info`, `warn`, `error`, `fatal` |

> [!CAUTION]
> High-cardinality fields such as `user_id`, `request_id`, `email`, `session_id`, or `JWT` MUST NOT be used as Loki labels. They remain searchable within the log message body using LogQL text filtering (`|=`).
