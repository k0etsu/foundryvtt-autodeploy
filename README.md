# foundryvtt-autodeploy

Automated deploy scripts for a self-hosted FoundryVTT server running under **PM2** on Ubuntu/Debian. Drop a FoundryVTT zip into a watched directory and the server restarts with the new version automatically.

## How it works

1. `watch.sh` (managed by a systemd service) monitors a drop-zone directory with `inotifywait`.
2. When a `.zip` appears, it calls `deploy.sh`.
3. `deploy.sh` stops PM2, backs up the current install, extracts the new zip, restarts PM2, and archives the processed zip.

## Requirements

- Ubuntu/Debian with `inotify-tools` and `unzip`
- [PM2](https://pm2.keymetrics.io/) running FoundryVTT
- Node.js installed via nvm (or adjust `NODE_BIN` in config)
- A `foundryvtt` system user with an SFTP drop-zone directory

## Install

```bash
# Run once as root on the server
sudo bash install.sh
```

`install.sh` will:
- Install `inotify-tools` and `unzip` via apt
- Copy scripts to `/home/foundryvtt/deploy/`
- Install and enable the `foundryvtt-watcher` systemd service
- Create the drop-zone and log file

## Configuration

Default paths are in `config.sh`. To override without editing that file:

```bash
cp .env.example .env
# Edit .env with your server-specific paths
```

`.env` is gitignored and sourced automatically by `config.sh` at runtime.

## Usage

**Automatic** — SFTP your `FoundryVTT-Linux-*.zip` into the drop-zone (default: `/home/foundryvtt/updates/`). The watcher triggers the deploy immediately.

**Manual** — run directly:

```bash
bash /home/foundryvtt/deploy/deploy.sh /path/to/FoundryVTT-Linux-13.351.zip
```

**Watch the log:**

```bash
tail -f /home/foundryvtt/foundryvtt-deploy.log
```

## File overview

| File | Purpose |
|------|---------|
| `config.sh` | All configurable paths and settings |
| `deploy.sh` | Core deploy logic (stop → backup → extract → start) |
| `watch.sh` | inotifywait loop that calls deploy.sh |
| `install.sh` | One-time server setup script |
| `foundryvtt-watcher.service` | systemd unit file for the watcher |
| `.env.example` | Template for local path overrides |
