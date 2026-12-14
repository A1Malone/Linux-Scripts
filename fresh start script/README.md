# Fresh start script

Script used for basic hardening of a new ubuntu server. Works with Ubuntu

## What this scripts does 
1. Creates an admin user with sudo privileges.
2. Unattended Upgrades: Enables automatic security updates.
3. AppArmor: Installs and enables mandatory access controls.
4. UFW: Configures a firewall with SSH access.
5. Lynis: Installs the Linux security auditing tool.
6. Fail2Ban: Protects SSH against repeated failed login attempts.
7. auditd: Enables Linux system auditing and basic security monitoring.

## Installation
paste or pull the script from github then run after a fresh install of ubuntu

```bash
chmod +x fresh-start-script.sh
sudo ./fresh-start-script.sh
```

