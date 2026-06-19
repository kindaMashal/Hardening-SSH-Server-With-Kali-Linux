#!/usr/bin/env bash
#
# commands.sh
# The plain version of the hardening steps. Meaning no functions,
# no error handling, no prompts. Just the commands in order, the same way
# they'd be typed by hand. Read it top to bottom like a recipe.
#
# Edit the values (port, username, etc.) below before running.
# Run with: sudo bash commands.sh
# Or copy/paste sections into your terminal one at a time.

# Check SSH installed
ssh -V
sudo systemctl status ssh
sudo systemctl start ssh
sudo systemctl enable ssh


sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak #back-up SSH config


#  apply SSH the hardened settings
sudo sed -i 's/^#\?Port .*/Port 2222/' /etc/ssh/sshd_config
sudo sed -i 's/^#\?PermitRootLogin .*/PermitRootLogin no/' /etc/ssh/sshd_config
sudo sed -i 's/^#\?MaxAuthTries .*/MaxAuthTries 3/' /etc/ssh/sshd_config
sudo sed -i 's/^#\?PubkeyAuthentication .*/PubkeyAuthentication yes/' /etc/ssh/sshd_config
sudo sed -i 's/^#\?PasswordAuthentication .*/PasswordAuthentication no/' /etc/ssh/sshd_config
sudo sed -i 's/^#\?X11Forwarding .*/X11Forwarding no/' /etc/ssh/sshd_config
echo "AllowUsers kali" | sudo tee -a /etc/ssh/sshd_config



# Check on the config then restart SSH
sudo sshd -t
sudo systemctl restart ssh


sudo apt install fail2ban -y # Install Fail2Ban

# Fail2Ban Jail Config
sudo bash -c 'cat > /etc/fail2ban/jail.local' <<EOF
[sshd]
enabled  = true
port     = 2222
filter   = sshd
logpath  = /var/log/auth.log
maxretry = 3
bantime  = 3600
findtime = 600
EOF

# Enable Fail2Ban
sudo systemctl enable fail2ban
sudo systemctl restart fail2ban
sudo fail2ban-client status sshd

# User Access Control Settings
sudo adduser secadmin
sudo usermod -aG sudo secadmin

#sudo usermod -L lina          # example of disabling/locking an unwanted account

sudo mkdir -p /srv/seclab/admin /srv/seclab/shared /srv/seclab/logs
sudo chmod 700 /srv/seclab/admin    # owner only
sudo chmod 755 /srv/seclab/shared   # owner rw, everyone else read
sudo chmod 750 /srv/seclab/logs     # owner rw, group read, others none

# Rollback plan: take snapshot of the system settings 
sudo apt install timeshift -y
sudo timeshift --create --comments "pre-hardening"
sudo timeshift --list
# To restore later:
# sudo timeshift --restore --snapshot 'SNAPSHOT-NAME'
