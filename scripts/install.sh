#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo "===================================================="
echo " Centralized Logging Platform - Installation Setup  "
echo "===================================================="

# 1. Check prerequisites
echo "[1/4] Checking system prerequisites..."
command -v docker >/dev/null 2>&1 || { echo "ERROR: docker is required but not installed. Aborting."; exit 1; }
command -v docker compose >/dev/null 2>&1 || command -v docker-compose >/dev/null 2>&1 || { echo "ERROR: docker compose is required but not installed. Aborting."; exit 1; }
command -v openssl >/dev/null 2>&1 || { echo "ERROR: openssl is required but not installed. Aborting."; exit 1; }

echo " -> Docker and required CLI tools found."

# 2. Environment Configuration
echo "[2/4] Initializing environment configuration..."
if [ ! -f "$PROJECT_ROOT/.env" ]; then
    echo " -> Creating .env from .env.example..."
    cp "$PROJECT_ROOT/.env.example" "$PROJECT_ROOT/.env"
    echo " -> NOTE: Please edit .env file to update default passwords and domain names for production."
else
    echo " -> Existing .env file found."
fi

# 3. Create required data and SSL directories
echo "[3/4] Creating data storage and SSL directories..."
mkdir -p "$PROJECT_ROOT/loki/data"
mkdir -p "$PROJECT_ROOT/grafana/data"
mkdir -p "$PROJECT_ROOT/nginx/ssl"

# 4. Generate SSL Certificates
echo "[4/4] Ensuring SSL certificates are present..."
bash "$SCRIPT_DIR/generate-ssl.sh"

echo "===================================================="
echo " Installation setup complete!                       "
echo " Next step: Run ./scripts/deploy.sh to start services"
echo "===================================================="
