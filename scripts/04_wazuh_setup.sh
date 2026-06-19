#!/usr/bin/env bash
#
# 04_wazuh_setup.sh
# Installs Docker and deploys the Wazuh single node stack (indexer,
# manager, dashboard) for centralized log analysis.
#
# Usage: sudo ./04_wazuh_setup.sh
#
# disclaimer: Wazuh is resource intensive so might be difficult to run on Kali Linux
# confirm that your host meets requirements before running.

set -euo pipefail

WAZUH_BRANCH="v4.7.0"
INSTALL_DIR="/opt/wazuh-docker"

log()  { printf '\033[1;32m[+]\033[0m %s\n' "$1"; }
err()  { printf '\033[1;31m[x]\033[0m %s\n' "$1" >&2; }

if [[ $EUID -ne 0 ]]; then
  err "Run as root (sudo)."
  exit 1
fi

log "Installing Docker..."
apt update -qq
apt install -y docker.io docker-compose
systemctl enable docker --now

if [[ -d "$INSTALL_DIR" ]]; then
  log "Wazuh repo already cloned at $INSTALL_DIR"
else
  git clone https://github.com/wazuh/wazuh-docker.git -b "$WAZUH_BRANCH" "$INSTALL_DIR"
fi

cd "$INSTALL_DIR/single-node" 2>/dev/null || cd "$INSTALL_DIR"

log "Generating indexer certificates..."
docker-compose -f generate-indexer-certs.yml run --rm generator

log "Starting Wazuh stack (this can take a few minutes on first run)..."
docker-compose up -d

log "Wazuh dashboard should be reachable at https://localhost"
log "After login, install an agent on monitored hosts from the dashboard's Agents page."
