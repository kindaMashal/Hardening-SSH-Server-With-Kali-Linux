#!/usr/bin/env bash
#
# 01_ssh_hardening.sh
# Hardens the OpenSSH server daemon configuration:
#   - moves SSH off the default port
#   - disables root login
#   - limits auth attempts
#   - restricts login to an allow-list of users
#   - enforces key-based auth over passwords
#   - disables X11 forwarding
#
# Usage: sudo ./01_ssh_hardening.sh

set -euo pipefail

# configs
SSH_PORT="2222"                 
ALLOWED_USERS="kali"           
SSHD_CONFIG="/etc/ssh/sshd_config"
BACKUP_PATH="${SSHD_CONFIG}.bak.$(date +%Y%m%d-%H%M%S)"


log()  { printf '\033[1;32m[+]\033[0m %s\n' "$1"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$1"; }
err()  { printf '\033[1;31m[x]\033[0m %s\n' "$1" >&2; }

if [[ $EUID -ne 0 ]]; then
  err "This script must be run as root (sudo)."
  exit 1
fi


if ! command -v sshd >/dev/null 2>&1; then
  err "OpenSSH server is not installed. Install it with: apt install openssh-server"
  exit 1
fi
log "OpenSSH server detected: $(ssh -V 2>&1)"


systemctl enable ssh --now >/dev/null 2>&1 || true
log "SSH service enabled and started."

cp "$SSHD_CONFIG" "$BACKUP_PATH"
log "Backed up $SSHD_CONFIG -> $BACKUP_PATH"


set_directive() {
  local key="$1"
  local value="$2"
  if grep -qE "^[#[:space:]]*${key}[[:space:]]" "$SSHD_CONFIG"; then
    sed -i -E "s|^[#[:space:]]*${key}[[:space:]].*|${key} ${value}|" "$SSHD_CONFIG"
  else
    echo "${key} ${value}" >> "$SSHD_CONFIG"
  fi
}

log "Applying hardened directives..."
set_directive "Port"                   "$SSH_PORT"
set_directive "PermitRootLogin"        "no"
set_directive "MaxAuthTries"           "3"
set_directive "AllowUsers"             "$ALLOWED_USERS"
set_directive "PubkeyAuthentication"   "yes"
set_directive "PasswordAuthentication" "no"
set_directive "X11Forwarding"          "no"


if sshd -t -f "$SSHD_CONFIG"; then
  log "sshd_config syntax OK."
else
  err "sshd_config has a syntax error. Restoring backup."
  cp "$BACKUP_PATH" "$SSHD_CONFIG"
  exit 1
fi

warn "About to restart SSH on the NEW port ($SSH_PORT) with password auth disabled."
warn "Make sure you have a working SSH key for an allowed user (and/or console access)"
warn "before continuing, in case the new configuration locks you out."
read -r -p "Continue and restart SSH now? [y/N] " confirm
if [[ "${confirm,,}" != "y" ]]; then
  warn "Aborted by user. Config changes are saved to disk but SSH was not restarted."
  exit 0
fi

systemctl restart ssh
log "SSH restarted. New port: $SSH_PORT"
log "Rollback if needed: sudo cp $BACKUP_PATH $SSHD_CONFIG && sudo systemctl restart ssh"
