# Linux Hardening Toolkit

A modular set of bash scripts to harden a Debian/Ubuntu-based host (developed
and tested on Kali Linux): SSH lockdown, Fail2Ban brute-force protection,
least-privilege user management, centralized log analysis with Wazuh, and
Timeshift-based rollback/recovery.

Each script maps to one stage of the hardening process and can be run
independently or via the interactive `run_all.sh` menu.

## Our Documentation and Contribution:
[You'll find our paper shared on this link](https://docs.google.com/document/d/16gmnMVbgasg_JscBxndhRY4N72KNYW7I/edit#heading=h.pj1v0yj093wj)


## Disclaimer! Before you run anything:
- **Test in a VM or snapshot-able environment first.** These scripts change
  SSH config, firewall behavior, and user accounts  mistakes can lock you
  out.
- **Run the Timeshift snapshot step before anything else** so you have a
  known good rollback point.
- **Edit the variables at the top of each script** (port, allowed users,
  retry limits, etc.) to match your environment before running it.
- Scripts must be run with `sudo` / as root.

## Structure:
```
linux-hardening-toolkit/
├── scripts/
│   ├── 01_ssh_hardening.sh        # Port change, key-only auth, AllowUsers, etc.
│   ├── 02_fail2ban_setup.sh       # Installs + configures Fail2Ban for sshd
│   ├── 03_user_access_control.sh  # Create admin user, disable accounts, set perms
│   ├── 04_wazuh_setup.sh          # Docker + Wazuh single-node deployment
│   ├── 05_rollback_recovery.sh    # Timeshift snapshot / list / restore
│   └── run_all.sh                 # Interactive menu to run steps in order
└── configs/
    ├── sshd_config.template       # Reference values applied by 01_ssh_hardening.sh
    └── jail.local.template        # Reference values applied by 02_fail2ban_setup.sh
```

## Usage:
```bash
chmod +x scripts/*.sh
sudo ./scripts/run_all.sh
```

Or run a step directly, e.g.:

```bash
sudo ./scripts/05_rollback_recovery.sh snapshot "pre-hardening"
sudo ./scripts/01_ssh_hardening.sh
sudo ./scripts/02_fail2ban_setup.sh
sudo ./scripts/03_user_access_control.sh create-admin secadmin
sudo ./scripts/03_user_access_control.sh disable-user lina
sudo ./scripts/03_user_access_control.sh set-perms
```

## What each step does:
| Step | Action |
|---|---|
| **SSH hardening** | Backs up `sshd_config`, moves SSH to a non-default port, disables root login, caps auth retries, restricts login to an allow-list, enforces key-based auth, disables X11 forwarding. Validates config syntax before restarting the service. |
| **Fail2Ban** | Installs Fail2Ban, writes `jail.local` to watch `/var/log/auth.log` for the sshd filter, bans an IP after N failed attempts within a time window. |
| **User access control** | Creates a dedicated sudo-capable admin account (separate from root/personal accounts), locks unused accounts, applies tiered directory permissions (`700` admin-only, `755` shared, `750` logs). |
| **Wazuh** | Installs Docker, deploys the Wazuh single-node stack for dashboarded log analysis and agent-based monitoring. |
| **Rollback/recovery** | Wraps Timeshift to snapshot before each change and restore if something breaks. |

## Rollback:
- SSH config: `sudo cp /etc/ssh/sshd_config.bak.<timestamp> /etc/ssh/sshd_config && sudo systemctl restart ssh`
- Full system: `sudo ./scripts/05_rollback_recovery.sh restore '<snapshot-name>'`


## The command.sh script:
This is just to show all the plain commands we have ran during our project. The other scripts is to automate each process rather than running each command one by one.

## To confirm system hardening improvements:
Start with a baseline assessment. Before making any changes, the server is scanned using Lynis, which gives a hardening score that shows how secure the system currently is. Nmap is also used to check which ports are open and what services are exposed. We note down these results so that we can compare them later after hardening is done. Once all the hardening is done, run Lynis again to get a new hardening index score. The new index is compared to the original one to see how much the security improved. The Nmap results are also compared to check that fewer ports and services are exposed than before. 


