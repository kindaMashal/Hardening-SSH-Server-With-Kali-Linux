#!/usr/bin/env bash
#
# run_all.sh
# Interactive menu to run the hardening modules in a sensible order:
# snapshot first, then SSH, Fail2Ban, users, optionally Wazuh.
#
# Usage: sudo ./run_all.sh

set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ $EUID -ne 0 ]]; then
  echo "Run as root (sudo)." >&2
  exit 1
fi

PS3="Select a step to run (Ctrl+C to quit): "
options=(
  "Snapshot system (Timeshift)"
  "Harden SSH"
  "Set up Fail2Ban"
  "Create admin user + apply directory permissions"
  "Disable a user account"
  "Set up Wazuh (optional, heavy)"
  "List / restore snapshots"
  "Quit"
)

select opt in "${options[@]}"; do
  case "$REPLY" in
    1) "$DIR/05_rollback_recovery.sh" snapshot "pre-hardening" ;;
    2) "$DIR/01_ssh_hardening.sh" ;;
    3) "$DIR/02_fail2ban_setup.sh" ;;
    4)
       read -r -p "Admin username to create: " u
       "$DIR/03_user_access_control.sh" create-admin "$u"
       "$DIR/03_user_access_control.sh" set-perms
       ;;
    5)
       read -r -p "Username to disable: " u
       "$DIR/03_user_access_control.sh" disable-user "$u"
       ;;
    6) "$DIR/04_wazuh_setup.sh" ;;
    7)
       "$DIR/05_rollback_recovery.sh" list
       read -r -p "Snapshot name to restore (blank to skip): " s
       [[ -n "$s" ]] && "$DIR/05_rollback_recovery.sh" restore "$s"
       ;;
    8) break ;;
    *) echo "Invalid option." ;;
  esac
done
