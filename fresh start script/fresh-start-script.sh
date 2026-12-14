#!/bin/bash
set -Eeuo pipefail

# ==========================================
# Ubuntu Server Security Hardening
# ==========================================

if [[ $EUID -ne 0 ]]; then
    echo "ERROR: Run this script with sudo."
    exit 1
fi

if [[ ! -f /etc/os-release ]]; then
    echo "ERROR: Cannot identify operating system."
    exit 1
fi

source /etc/os-release

if [[ "$ID" != "ubuntu" ]]; then
    echo "ERROR: This script is intended for Ubuntu."
    exit 1
fi

echo "===================================="
echo " Ubuntu Server Hardening"
echo "===================================="

# ------------------------------------------
# 1. Create Administrator
# ------------------------------------------

read -rp "Enter new admin username: " ADMIN_USER

if [[ ! "$ADMIN_USER" =~ ^[a-z_][a-z0-9_-]*$ ]]; then
    echo "ERROR: Invalid Linux username."
    exit 1
fi

if id "$ADMIN_USER" &>/dev/null; then
    echo "User already exists."
else
    adduser "$ADMIN_USER"
fi

usermod -aG sudo "$ADMIN_USER"

echo "[OK] Administrator configured."

# ------------------------------------------
# 2. Update System
# ------------------------------------------

apt-get update
DEBIAN_FRONTEND=noninteractive apt-get upgrade -y

# ------------------------------------------
# 3. Install Security Packages
# ------------------------------------------

DEBIAN_FRONTEND=noninteractive apt-get install -y \
    unattended-upgrades \
    apparmor \
    apparmor-utils \
    ufw \
    lynis \
    fail2ban \
    auditd \
    audispd-plugins

echo "[OK] Security packages installed."

# ------------------------------------------
# 4. Configure Automatic Updates
# ------------------------------------------

cat > /etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF

systemctl enable --now apt-daily.timer
systemctl enable --now apt-daily-upgrade.timer

echo "[OK] Automatic updates enabled."

# ------------------------------------------
# 5. Enable AppArmor
# ------------------------------------------

systemctl enable --now apparmor

echo "[OK] AppArmor enabled."

# ------------------------------------------
# 6. Configure UFW Firewall
# ------------------------------------------

# Detect SSH port from effective sshd config.
SSH_PORT=22

if command -v sshd >/dev/null 2>&1; then
    DETECTED_PORT=$(
        sshd -T 2>/dev/null |
        awk '$1 == "port" {print $2; exit}'
    )

    if [[ "$DETECTED_PORT" =~ ^[0-9]+$ ]]; then
        SSH_PORT="$DETECTED_PORT"
    fi
fi

ufw default deny incoming
ufw default allow outgoing

ufw allow "${SSH_PORT}/tcp" comment 'SSH Access'

ufw --force enable

echo "[OK] UFW enabled."
echo "SSH Port: $SSH_PORT"

# ------------------------------------------
# 7. Configure Fail2Ban
# ------------------------------------------

cat > /etc/fail2ban/jail.d/sshd.local <<EOF
[sshd]
enabled = true
port = ${SSH_PORT}
backend = systemd
maxretry = 5
findtime = 10m
bantime = 1h
EOF

systemctl enable fail2ban
systemctl restart fail2ban

echo "[OK] Fail2Ban configured."

# ------------------------------------------
# 8. Configure auditd
# ------------------------------------------

systemctl enable --now auditd

cat > /etc/audit/rules.d/50-homelab.rules <<'EOF'
# Monitor authentication and account changes
-w /etc/passwd -p wa -k identity
-w /etc/group -p wa -k identity
-w /etc/shadow -p wa -k identity
-w /etc/gshadow -p wa -k identity

# Monitor sudo configuration
-w /etc/sudoers -p wa -k sudo_changes
-w /etc/sudoers.d/ -p wa -k sudo_changes

# Monitor SSH configuration
-w /etc/ssh/sshd_config -p wa -k ssh_changes
-w /etc/ssh/sshd_config.d/ -p wa -k ssh_changes
EOF

augenrules --load

echo "[OK] Linux auditing enabled."

# ------------------------------------------
# 9. Run Lynis Security Audit
# ------------------------------------------

echo "Running initial Lynis audit..."

lynis audit system --quick \
    --logfile /var/log/lynis-hardening.log

echo "[OK] Lynis audit completed."

# ------------------------------------------
# 10. Display Status
# ------------------------------------------

echo
echo "===================================="
echo " HARDENING SUMMARY"
echo "===================================="

echo "Admin User: $ADMIN_USER"
echo "SSH Port: $SSH_PORT"

echo
echo "Firewall:"
ufw status verbose

echo
echo "Fail2Ban:"
fail2ban-client status sshd

echo
echo "AppArmor:"
aa-status --enabled && echo "Enabled"

echo
echo "Audit:"
auditctl -s

echo
echo "Lynis Report:"
echo "/var/log/lynis-report.dat"

echo
echo "===================================="
echo " Hardening Complete"
echo "===================================="