#!/usr/bin/env bash
# backup.sh: save n8n's data (workflows, credentials, encryption key) to ~/backups.
# Full guide: https://volyte.com/blog/install-n8n-on-vps (step 8)
#
# Usage, from your n8n folder:  bash backup.sh
# Daily at 02:00 with cron:     0 2 * * * cd ~/n8n && bash backup.sh >/dev/null 2>&1
#
# The archive includes n8n's encryption key. Without it, saved credentials can't be
# read on a new server, so keep the file somewhere safe and private.

set -euo pipefail

BACKUP_DIR="${BACKUP_DIR:-$HOME/backups}"
KEEP_DAYS="${KEEP_DAYS:-14}"

VOLUME="$(docker volume ls -q | grep -E '_n8n_data$' | head -n 1 || true)"
if [[ -z "$VOLUME" ]]; then
  echo "No n8n data volume found. Check the name with: docker volume ls"
  exit 1
fi

mkdir -p "$BACKUP_DIR"
chmod 700 "$BACKUP_DIR"
FILE="n8n-$(date +%F).tar.gz"

docker run --rm -v "$VOLUME":/data:ro -v "$BACKUP_DIR":/backup alpine \
  tar czf "/backup/$FILE" -C /data .
chmod 600 "$BACKUP_DIR/$FILE"

# Delete backups older than KEEP_DAYS days
find "$BACKUP_DIR" -name 'n8n-*.tar.gz' -mtime +"$KEEP_DAYS" -delete

echo "Saved $BACKUP_DIR/$FILE"
