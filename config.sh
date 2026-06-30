#!/bin/bash
# =============================================================================
# FoundryVTT Auto-Deploy Configuration
# Defaults are set below. To override without editing this file, copy
# .env.example to .env in the same directory and set your values there.
# =============================================================================

# Directory where FoundryVTT application files live
FOUNDRY_INSTALL_DIR="/home/foundryvtt/server"

# FoundryVTT user data directory (passed to --dataPath)
FOUNDRY_DATA_DIR="/home/foundryvtt/data"

# Node binary to use (nvm path — update if you upgrade Node)
NODE_BIN="/home/foundryvtt/.nvm/versions/node/v22.12.0/bin/node"

# PM2 process name (check with: pm2 list)
PM2_PROCESS_NAME="foundryvtt"

# Drop zone: SFTP your zip files here (a subdirectory of home keeps the watcher clean)
DROP_DIR="/home/foundryvtt/updates"

# Backups of previous installs are stored here (directory already exists)
BACKUP_DIR="/home/foundryvtt/backups"

# How many old backups to keep (oldest are pruned automatically)
BACKUP_KEEP=5

# Log file path
LOG_FILE="/home/foundryvtt/foundryvtt-deploy.log"

# Load local overrides (not committed to git)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/.env" ]; then
    # shellcheck source=/dev/null
    source "$SCRIPT_DIR/.env"
fi
