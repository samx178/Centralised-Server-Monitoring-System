#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
BACKUP_DIR="$PROJECT_ROOT/backups"
TIMESTAMP="$(date +"%Y%m%d_%H%M%S")"
ARCHIVE_NAME="logging_backup_$TIMESTAMP.tar.gz"

echo "===================================================="
echo " Creating Logging Infrastructure Backup             "
echo "===================================================="

mkdir -p "$BACKUP_DIR"

echo " -> Archiving Loki indices, chunks, and Grafana configurations..."
tar -czf "$BACKUP_DIR/$ARCHIVE_NAME" \
    -C "$PROJECT_ROOT" \
    loki/ \
    grafana/ \
    nginx/nginx.conf \
    .env

echo " -> Backup completed successfully!"
echo " -> Backup archive saved to: $BACKUP_DIR/$ARCHIVE_NAME"
ls -lh "$BACKUP_DIR/$ARCHIVE_NAME"
