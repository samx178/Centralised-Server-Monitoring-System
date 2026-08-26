#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo "===================================================="
echo " Updating Centralized Logging Platform Stack        "
echo "===================================================="

cd "$PROJECT_ROOT"

echo " -> Pulling latest container images..."
docker compose pull

echo " -> Re-deploying stack with updated images/configuration..."
docker compose up -d --remove-orphans

echo " -> Pruning unused dangling images..."
docker image prune -f

bash "$SCRIPT_DIR/status.sh"

echo "===================================================="
echo " Stack successfully updated!                       "
echo "===================================================="
