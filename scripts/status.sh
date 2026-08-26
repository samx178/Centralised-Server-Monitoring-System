#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo "===================================================="
echo " Centralized Logging Platform Status                "
echo "===================================================="

cd "$PROJECT_ROOT"

echo "[1/2] Container Status:"
docker compose ps

echo ""
echo "[2/2] Endpoint Health Verification:"

# Loki check
if command -v curl >/dev/null 2>&1; then
    LOKI_STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:3100/ready 2>/dev/null || echo "FAILED")
    if [ "$LOKI_STATUS" = "200" ]; then
        echo " -> Loki (3100): [OK] (HTTP 200 Ready)"
    else
        echo " -> Loki (3100): [UNHEALTHY/STARTING] (HTTP $LOKI_STATUS)"
    fi

    # Grafana check
    GRAFANA_STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:3000/api/health 2>/dev/null || echo "FAILED")
    if [ "$GRAFANA_STATUS" = "200" ]; then
        echo " -> Grafana (3000): [OK] (HTTP 200 Healthy)"
    else
        echo " -> Grafana (3000): [UNHEALTHY/STARTING] (HTTP $GRAFANA_STATUS)"
    fi

    # Nginx check
    NGINX_STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:80/healthz 2>/dev/null || echo "FAILED")
    if [ "$NGINX_STATUS" = "200" ]; then
        echo " -> Nginx Proxy (80/443): [OK] (HTTP 200 Healthy)"
    else
        echo " -> Nginx Proxy (80/443): [UNHEALTHY/STARTING] (HTTP $NGINX_STATUS)"
    fi
else
    echo " -> curl utility not found, relying on docker status above."
fi
echo "===================================================="
