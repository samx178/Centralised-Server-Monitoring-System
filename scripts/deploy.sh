#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo "===================================================="
echo " Deploying Centralized Logging Platform Stack       "
echo "===================================================="

cd "$PROJECT_ROOT"

# Ensure installation step was completed
if [ ! -f "$PROJECT_ROOT/.env" ]; then
    echo " -> .env file missing. Running installation script..."
    bash "$SCRIPT_DIR/install.sh"
fi

if [ ! -f "$PROJECT_ROOT/nginx/ssl/server.crt" ]; then
    echo " -> SSL certificates missing. Generating..."
    bash "$SCRIPT_DIR/generate-ssl.sh"
fi

# Pull latest images and bring up services idempotently
echo " -> Starting Docker Compose stack (Loki, Grafana, Nginx, Alloy)..."
docker compose up -d --remove-orphans

echo " -> Waiting for services to pass health checks..."
sleep 5

bash "$SCRIPT_DIR/status.sh"

echo "===================================================="
echo " Deployment successful!                            "
echo " Access Grafana UI at: https://localhost (or configured domain)"
echo " Login user: $(grep GRAFANA_ADMIN_USER .env | cut -d '=' -f2 || echo 'admin')"
echo "===================================================="
