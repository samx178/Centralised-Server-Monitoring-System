# Configuration & Retention Reference

This guide details the configuration settings for Loki, Grafana, Grafana Alloy, and Nginx.

---

## 1. Loki Configuration (`loki/loki-config.yml`)

### Log Retention Tuning
Retention is set to **7 days** (`168h`) by default. To adjust retention:
1. Open `loki/loki-config.yml`.
2. Modify `retention_period`:
   ```yaml
   limits_config:
     reject_old_samples: true
     reject_old_samples_max_age: 336h # 14 days
     retention_period: 336h           # 14 days
   ```
3. Restart Loki:
   ```bash
   docker compose restart loki
   ```

### Storage Backend (EBS -> S3 Migration)
The initial setup uses filesystem storage attached to EBS. To migrate Loki to AWS S3:
1. Update `schema_config` in `loki/loki-config.yml`:
   ```yaml
   schema_config:
     configs:
       - from: 2024-01-01
         store: tsdb
         object_store: s3
         schema: v13
         index:
           prefix: index_
           period: 24h
   ```
2. Add S3 bucket credentials under `storage_config`:
   ```yaml
   storage_config:
     aws:
       s3: s3://us-east-1/company-loki-bucket
       region: us-east-1
   ```

---

## 2. Grafana Alloy Collector Configuration (`alloy/config.alloy`)

Alloy uses River language config. It dynamically discovers containers by inspecting `/var/run/docker.sock`.

### Dynamic Label Fallbacks
- `application`: Docker label `application` -> Container name
- `service`: Docker label `service` -> Docker Compose service -> Container name
- `environment`: Docker label `environment` -> `production`
- `role`: Docker label `role` -> `backend`
- `instance`: `EC2_INSTANCE_ID` environment variable -> `ec2-instance-1`

### Modifying Ingestion Backoff / Retry
To configure retry attempts when Loki is temporarily unavailable:
```river
loki.write "central_loki" {
  endpoint {
    url = sys.env("LOKI_URL")
    min_backoff_period = "500ms"
    max_backoff_period = "10s"
    max_retries = 15
  }
}
```

---

## 3. Nginx Reverse Proxy (`nginx/nginx.conf`)

- **Port 80**: HTTP redirect to HTTPS `:443`. Contains `/healthz` for AWS ALBs.
- **Port 443**: SSL termination for Grafana (`proxy_pass http://grafana:3000`).
- **Security Rule**: Explicitly blocks external access to Loki API (`location /loki/ { return 403; }`).
