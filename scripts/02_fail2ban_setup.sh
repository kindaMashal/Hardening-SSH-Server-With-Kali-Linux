#!/usr/bin/env bash
#
# 02_fail2ban_setup.sh
# Installs and configures Fail2Ban to watch auth.log and ban brute-force
# SSH login attempts via iptables.
#
# Usage: sudo ./02_fail2ban_setup.sh

set -euo pipefail

# configs
SSH_PORT="2222"         
MAX_RETRY="3"            
BAN_TIME="3600"          
FIND_TIME="600"          
JAIL_LOCAL="/etc/fail2ban/jail.local"


log()  { printf '\033[1;32m[+]\033[0m %s\n' "$1"; }
err()  { printf '\033[1;31m[x]\033[0m %s\n' "$1" >&2; }

if [[ $EUID -ne 0 ]]; then
  err "Run as root (sudo)."
  exit 1
fi

log "Installing fail2ban..."
apt update -qq
apt install -y fail2ban

if [[ -f "$JAIL_LOCAL" ]]; then
  cp "$JAIL_LOCAL" "${JAIL_LOCAL}.bak.$(date +%Y%m%d-%H%M%S)"
  log "Backed up existing jail.local"
fi

cat > "$JAIL_LOCAL" <<EOF
[sshd]
enabled  = true
port     = ${SSH_PORT}
filter   = sshd
logpath  = ${LOG_PATH}
maxretry = ${MAX_RETRY}
bantime  = ${BAN_TIME}
findtime = ${FIND_TIME}
EOF

log "Wrote $JAIL_LOCAL"

systemctl enable fail2ban --now
systemctl restart fail2ban

log "Fail2Ban sshd jail status:"
fail2ban-client status sshd || true
