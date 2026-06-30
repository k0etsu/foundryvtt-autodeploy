#!/bin/bash
# =============================================================================
# FoundryVTT Drop-Zone Watcher
# Monitors DROP_DIR for new .zip files and triggers deploy.sh automatically.
# Run as a systemd service (see foundryvtt-watcher.service).
# =============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG_FILE"
}

mkdir -p "$DROP_DIR"
log "Watcher started — monitoring $DROP_DIR for .zip uploads"

# close_write: fires when a process finishes writing and closes the file (cp, SFTP)
# moved_to: fires when a file is mv'd into the drop zone from the same filesystem
inotifywait -m -e close_write,moved_to --format '%f' "$DROP_DIR" | while read -r FILENAME; do
    case "$FILENAME" in
        *.zip)
            log "Detected zip: $FILENAME"
            bash "$SCRIPT_DIR/deploy.sh" "$DROP_DIR/$FILENAME" \
                || log "ERROR: deploy.sh exited with status $?"
            ;;
        *)
            # Ignore non-zip files silently
            ;;
    esac
done
