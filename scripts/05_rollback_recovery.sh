#!/usr/bin/env bash
#
# 05_rollback_recovery.sh
# Manages Timeshift snapshots so each hardening step can be rolled back.
#
# Usage:
#   sudo ./05_rollback_recovery.sh snapshot ["comment"]
#   sudo ./05_rollback_recovery.sh list
#   sudo ./05_rollback_recovery.sh restore <snapshot-name>

set -euo pipefail

log()  { printf '\033[1;32m[+]\033[0m %s\n' "$1"; }
err()  { printf '\033[1;31m[x]\033[0m %s\n' "$1" >&2; }

if [[ $EUID -ne 0 ]]; then
  err "Run as root (sudo)."
  exit 1
fi

if ! command -v timeshift >/dev/null 2>&1; then
  log "Installing timeshift..."
  apt update -qq
  apt install -y timeshift
fi

case "${1:-}" in
  snapshot)
    comment="${2:-hardening-step}"
    timeshift --create --comments "$comment" --tags D
    log "Snapshot created with comment: $comment"
    ;;
  list)
    timeshift --list
    ;;
  restore)
    [[ -z "${2:-}" ]] && { err "Usage: $0 restore <snapshot-name>"; exit 1; }
    err "This rolls back the ENTIRE system to the chosen snapshot. This cannot be undone."
    read -r -p "Type the snapshot name again to confirm restore: " confirm
    if [[ "$confirm" != "$2" ]]; then
      err "Confirmation did not match. Aborting."
      exit 1
    fi
    timeshift --restore --snapshot "$2"
    ;;
  *)
    echo "Usage: $0 {snapshot [comment]|list|restore <snapshot-name>}"
    exit 1
    ;;
esac
