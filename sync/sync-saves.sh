#!/bin/bash

RCLONE="/userdata/sync/rclone"
CONFIG="/userdata/sync/rclone.conf"
LOG="/userdata/sync/sync.log"
REMOTE="gdrive:retroarch-saves"
LOCKFILE="/tmp/sync.lock"
BACKUP_DIR="/userdata/sync/backups"

DIRS=(
  "/userdata/saves"
  "/userdata/system/configs/retroarch/saves"
)

log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$LOG"
}

TIMESTAMP=$(date '+%Y-%m-%d_%H%M%S')

if [ -f "$LOCKFILE" ]; then
  exit 0
fi
touch "$LOCKFILE"

log "=== sync triggered ==="

ping -c 1 -W 2 google.com >/dev/null 2>&1
if [ $? -ne 0 ]; then
  log "no network"
  rm -f "$LOCKFILE"
  exit 0
fi

if [ ! -x "$RCLONE" ]; then
  log "installing rclone..."
  mkdir -p /userdata/sync
  curl -L --connect-timeout 10 --max-time 60 \
    -o /tmp/rclone.zip \
    "https://downloads.rclone.org/rclone-current-linux-arm64.zip" 2>/dev/null
  if [ $? -eq 0 ] && [ -s /tmp/rclone.zip ]; then
    unzip -o /tmp/rclone.zip -d /tmp/rclone-extract 2>/dev/null
    for dir in /tmp/rclone-extract/*/; do
      [ -f "${dir}rclone" ] && cp "${dir}rclone" "$RCLONE"
    done
    chmod +x "$RCLONE" 2>/dev/null
    rm -rf /tmp/rclone.zip /tmp/rclone-extract
  fi
fi

if [ ! -x "$RCLONE" ]; then
  log "rclone unavailable"
  rm -f "$LOCKFILE"
  exit 0
fi

if [ ! -f "$CONFIG" ]; then
  log "rclone.conf missing"
  rm -f "$LOCKFILE"
  exit 0
fi

mkdir -p "$BACKUP_DIR/$TIMESTAMP"

for dir in "${DIRS[@]}"; do
  [ ! -d "$dir" ] && mkdir -p "$dir"
  name=$(basename "$dir")

  log "backing up $name to $BACKUP_DIR/$TIMESTAMP/$name"
  cp -r "$dir" "$BACKUP_DIR/$TIMESTAMP/" 2>/dev/null

  log "uploading $name to Drive"
  $RCLONE copy --checksum --retries 1 --config "$CONFIG" \
    "$dir/" "$REMOTE/$name/" >> "$LOG" 2>&1

  log "downloading $name from Drive"
  $RCLONE copy --checksum --retries 1 --config "$CONFIG" \
    "$REMOTE/$name/" "$dir/" >> "$LOG" 2>&1
done

log "=== sync done ==="
rm -f "$LOCKFILE"
