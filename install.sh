#!/bin/bash
# =============================================================================
# FoundryVTT Auto-Deploy Installer
# Run once as root on your Ubuntu/Debian server.
# =============================================================================
set -euo pipefail

INSTALL_DIR="/home/foundryvtt/deploy"
SERVICE_NAME="foundryvtt-watcher"

# ── dependencies ──────────────────────────────────────────────────────────────

echo "Installing inotify-tools..."
apt-get update -qq
apt-get install -y inotify-tools unzip

# ── copy scripts ──────────────────────────────────────────────────────────────

echo "Copying scripts to $INSTALL_DIR..."
mkdir -p "$INSTALL_DIR"
if [ "$(realpath .)" != "$(realpath "$INSTALL_DIR")" ]; then
    cp config.sh deploy.sh watch.sh "$INSTALL_DIR/"
fi
chown -R foundryvtt:foundryvtt "$INSTALL_DIR"
chmod +x "$INSTALL_DIR/deploy.sh" "$INSTALL_DIR/watch.sh"

# ── systemd service ───────────────────────────────────────────────────────────

# Patch the service file to point at the new install dir before copying
sed "s|/opt/foundryvtt-deploy|$INSTALL_DIR|g" foundryvtt-watcher.service \
    > "/etc/systemd/system/${SERVICE_NAME}.service"

systemctl daemon-reload
systemctl enable "$SERVICE_NAME"
systemctl start "$SERVICE_NAME"

# ── directories ───────────────────────────────────────────────────────────────

source "$INSTALL_DIR/config.sh"

# Create the drop zone; backups dir already exists on this server
mkdir -p "$DROP_DIR"
chown foundryvtt:foundryvtt "$DROP_DIR"

# Pre-create the log file
touch "$LOG_FILE"
chown foundryvtt:foundryvtt "$LOG_FILE"

echo ""
echo "Done. Service status:"
systemctl status "$SERVICE_NAME" --no-pager

echo ""
echo "Next steps:"
echo "  1. Edit $INSTALL_DIR/config.sh if any paths differ from the defaults."
echo "  2. SFTP your FoundryVTT zip to: $DROP_DIR/"
echo "  3. Watch the log: tail -f $LOG_FILE"
echo ""
echo "Manual deploy: bash $INSTALL_DIR/deploy.sh <path-to-zip>"
