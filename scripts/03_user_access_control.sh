#!/usr/bin/env bash
#
# 03_user_access_control.sh
# Helpers for least-privilege user management:
#   - create a dedicated sudo-capable admin account
#   - disable/lock unwanted accounts
#   - apply directory permission tiers under /srv/seclab
#
# Usage:
#   sudo ./03_user_access_control.sh create-admin <username>
#   sudo ./03_user_access_control.sh disable-user <username>
#   sudo ./03_user_access_control.sh set-perms

set -euo pipefail

log()  { printf '\033[1;32m[+]\033[0m %s\n' "$1"; }
err()  { printf '\033[1;31m[x]\033[0m %s\n' "$1" >&2; }

if [[ $EUID -ne 0 ]]; then
  err "Run as root (sudo)."
  exit 1
fi

create_admin() {
  local user="$1"
  if id "$user" &>/dev/null; then
    log "User '$user' already exists."
  else
    adduser --gecos "" "$user"
  fi
  usermod -aG sudo "$user"
  log "User '$user' created/updated and added to the sudo group."
}

disable_user() {
  local user="$1"
  if ! id "$user" &>/dev/null; then
    err "User '$user' does not exist."
    exit 1
  fi
  usermod -L "$user"                   # locks the password (prepends '!' to the hash)
  usermod -s /usr/sbin/nologin "$user" # blocks interactive shell access
  log "User '$user' disabled (password locked, shell set to nologin)."
}

set_perms() {
  mkdir -p /srv/seclab/admin /srv/seclab/shared /srv/seclab/logs
  chown seclab:seclab /srv/seclab/admin 2>/dev/null || \
    log "Note: user/group 'seclab' not found, skipping chown (create it first if needed)."
  chmod 700 /srv/seclab/admin    # owner only
  chmod 755 /srv/seclab/shared   # owner rw, group/other read
  chmod 750 /srv/seclab/logs     # owner rw, group read, others none
  log "Applied directory permission tiers under /srv/seclab/"
}

case "${1:-}" in
  create-admin)
    [[ -z "${2:-}" ]] && { err "Usage: $0 create-admin <username>"; exit 1; }
    create_admin "$2"
    ;;
  disable-user)
    [[ -z "${2:-}" ]] && { err "Usage: $0 disable-user <username>"; exit 1; }
    disable_user "$2"
    ;;
  set-perms)
    set_perms
    ;;
  *)
    echo "Usage: $0 {create-admin <user>|disable-user <user>|set-perms}"
    exit 1
    ;;
esac
