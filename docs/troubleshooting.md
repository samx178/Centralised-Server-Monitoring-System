# Troubleshooting Guide — Centralized Backend Logging

This guide provides diagnostics and remediation commands for common operational issues.

---

## 1. Quick Diagnostic Checklist

Run the status script to check all service endpoints:
```bash
bash scripts/status.sh
```

Inspect container logs directly:
```bash
# Check Central Alloy collector logs
docker compose logs -f alloy

# Check Loki engine logs
docker compose logs -f loki

# Check Grafana logs
docker compose logs -f grafana

# Check Nginx proxy logs
docker compose logs -f nginx
```

---

## 2. Common Issues & Remediation

### Issue A: Alloy fails to access `/var/run/docker.sock`
**Symptoms**: Alloy log displays `permission denied while trying to connect to the Docker daemon socket`.
**Solution**:
Ensure Alloy container runs as `user: root` in `docker-compose.yml` or grant read permissions on host:
```bash
sudo chmod 666 /var/run/docker.sock
```

---

### Issue B: Logs from application EC2 instances are not arriving in Loki
**Symptoms**: Grafana dashboard does not list new EC2 instance in `$instance` dropdown.
**Diagnostic Commands**:
1. On Application EC2, test connectivity to Central Loki private IP:
   ```bash
   curl -i http://<CENTRAL_LOGGING_EC2_PRIVATE_IP>:3100/ready
   ```
2. If `curl` times out or fails to connect:
   - Check AWS Security Group on Central Logging EC2. Ensure port `3100` allows TCP inbound from Application EC2 Security Group / Private Subnet.
3. Check Alloy agent logs on Application EC2:
   ```bash
   docker logs app_alloy_agent
   ```

---

### Issue C: Docker container recreated but logs stopped appearing
**Symptoms**: Container rebuild occurred (`docker compose up -d --build`) and logs aren't updating.
**Explanation**: Grafana Alloy automatically tracks Docker socket events (`start`, `die`, `destroy`).
**Solution**:
Verify container logs are written to stdout/stderr:
```bash
docker logs <your-container-name>
```
Force Alloy container discovery refresh:
```bash
docker compose restart alloy
```

---

### Issue D: Loki returns "entry out of order" or sample rejected
**Symptoms**: Loki logs show `entry out of order` or `sample too old`.
**Solution**:
Ensure system time (NTP) is synchronized across all EC2 instances:
```bash
sudo timedatectl set-ntp true
```

---

### Issue E: Public user cannot access Loki port 3100
**Expected Behavior**: This is **by design**. Loki port 3100 is intentionally kept private. Nginx blocks `/loki/` routes externally and returns HTTP 403 Forbidden.
