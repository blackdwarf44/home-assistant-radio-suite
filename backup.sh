#!/bin/bash

set -e

PROJECT_DIR="/home/ha/radio"
BACKUP_DIR="$PROJECT_DIR/backups"

VERSION=$(<"$PROJECT_DIR/VERSION")
DATE=$(date +%Y%m%d-%H%M)

mkdir -p "$BACKUP_DIR"

ARCHIVE="$BACKUP_DIR/radio-suite-v${VERSION}-${DATE}.tar.gz"

echo "==========================================="
echo " Home Assistant Radio Suite Backup"
echo "==========================================="
echo "Version : $VERSION"
echo "Archive : $(basename "$ARCHIVE")"
echo

tar \
    --exclude='./backups' \
    --exclude='./logs' \
    --exclude='./state' \
    -czf "$ARCHIVE" \
    -C /home/ha radio

SIZE=$(du -h "$ARCHIVE" | cut -f1)

echo
echo "Backup completed successfully."
echo "File : $ARCHIVE"
echo "Size : $SIZE"
