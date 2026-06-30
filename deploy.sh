#!/bin/bash
# =============================================================================
# FoundryVTT Deploy Script
# Usage: deploy.sh <path-to-zip>
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"

LOCK_FILE="/tmp/foundryvtt-deploy.lock"

# ── helpers ──────────────────────────────────────────────────────────────────

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG_FILE"
}

die() {
    log "ERROR: $*"
    exit 1
}

cleanup() {
    rm -f "$LOCK_FILE"
}

# ── validation ────────────────────────────────────────────────────────────────

[ $# -eq 1 ] || die "Usage: deploy.sh <path-to-zip>"
ZIP_FILE="$1"
[ -f "$ZIP_FILE" ] || die "File not found: $ZIP_FILE"

# Prevent concurrent deploys
if [ -e "$LOCK_FILE" ]; then
    log "Deploy already in progress — skipping $ZIP_FILE"
    exit 0
fi
trap cleanup EXIT
touch "$LOCK_FILE"

log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log "Starting deployment: $(basename "$ZIP_FILE")"

# Verify it's a valid zip before touching anything
unzip -t "$ZIP_FILE" &>/dev/null || die "Invalid or corrupt zip file: $ZIP_FILE"

# ── stop ──────────────────────────────────────────────────────────────────────

log "Stopping PM2 process: $PM2_PROCESS_NAME"
if pm2 describe "$PM2_PROCESS_NAME" &>/dev/null; then
    pm2 stop "$PM2_PROCESS_NAME"
else
    log "WARNING: PM2 process '$PM2_PROCESS_NAME' not found — continuing anyway"
fi

# ── backup ────────────────────────────────────────────────────────────────────

TIMESTAMP=$(date '+%Y%m%d_%H%M%S')
mkdir -p "$BACKUP_DIR"

if [ -d "$FOUNDRY_INSTALL_DIR" ]; then
    BACKUP_PATH="$BACKUP_DIR/foundryvtt_$TIMESTAMP"
    log "Backing up $FOUNDRY_INSTALL_DIR → $BACKUP_PATH"
    cp -r "$FOUNDRY_INSTALL_DIR" "$BACKUP_PATH"

    # Prune old backups
    BACKUP_COUNT=$(find "$BACKUP_DIR" -maxdepth 1 -name 'foundryvtt_*' -type d | wc -l)
    if [ "$BACKUP_COUNT" -gt "$BACKUP_KEEP" ]; then
        TO_DELETE=$(( BACKUP_COUNT - BACKUP_KEEP ))
        log "Pruning $TO_DELETE old backup(s)"
        find "$BACKUP_DIR" -maxdepth 1 -name 'foundryvtt_*' -type d \
            | sort | head -n "$TO_DELETE" \
            | xargs rm -rf
    fi
fi

# ── extract ───────────────────────────────────────────────────────────────────

log "Extracting to $FOUNDRY_INSTALL_DIR"
rm -rf "$FOUNDRY_INSTALL_DIR"
mkdir -p "$FOUNDRY_INSTALL_DIR"
unzip -q "$ZIP_FILE" -d "$FOUNDRY_INSTALL_DIR"

# FoundryVTT zips sometimes nest everything inside a single subdirectory.
# If the zip extracted into exactly one subdirectory, flatten it.
SUBDIRS=( "$FOUNDRY_INSTALL_DIR"/*/ )
if [ ${#SUBDIRS[@]} -eq 1 ] && [ -d "${SUBDIRS[0]}" ]; then
    log "Flattening extracted subdirectory: $(basename "${SUBDIRS[0]}")"
    shopt -s dotglob
    mv "${SUBDIRS[0]}"* "$FOUNDRY_INSTALL_DIR/"
    shopt -u dotglob
    rmdir "${SUBDIRS[0]}"
fi

# ── start ─────────────────────────────────────────────────────────────────────

# If PM2 already knows about the process (stopped state from above), restart it
# with its saved config. Otherwise run the full start command — this handles a
# fresh server, a pm2 reset, or the very first deploy.
log "Starting PM2 process: $PM2_PROCESS_NAME"
if pm2 describe "$PM2_PROCESS_NAME" &>/dev/null; then
    pm2 restart "$PM2_PROCESS_NAME"
else
    log "Process not in PM2 list — running full start command"
    pm2 start "$FOUNDRY_INSTALL_DIR/server/resources/app/main.js" \
        --interpreter="$NODE_BIN" \
        --name "$PM2_PROCESS_NAME" \
        -- \
        --dataPath="$FOUNDRY_DATA_DIR"
fi
pm2 save

# ── archive processed zip ─────────────────────────────────────────────────────

PROCESSED_DIR="$DROP_DIR/processed"
mkdir -p "$PROCESSED_DIR"
mv "$ZIP_FILE" "$PROCESSED_DIR/$(basename "$ZIP_FILE" .zip)_${TIMESTAMP}.zip"
log "Zip archived to $PROCESSED_DIR"

log "Deployment complete ✓"
log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
