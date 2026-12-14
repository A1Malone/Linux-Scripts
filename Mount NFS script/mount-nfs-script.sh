#!/bin/bash

set -euo pipefail

# ==========================================
# NFS Client Mount Configuration
# Ubuntu Server
# ==========================================

# EDIT THESE VARIABLES
NFS_SERVER="192.168.1.100"
NFS_SHARE="/srv/nfs/shared"
MOUNT_POINT="/mnt/nfs-share"

# NFS mount options
MOUNT_OPTIONS="rw,nfsvers=4,_netdev,nofail,x-systemd.automount"

# Check root privileges
if [[ $EUID -ne 0 ]]; then
    echo "Please run this script as root."
    exit 1
fi

echo "=================================="
echo " Configuring NFS Client Mount"
echo "=================================="

# Update package lists
echo "[1/6] Updating package lists..."
apt-get update

# Install NFS client
echo "[2/6] Installing NFS client..."
apt-get install -y nfs-common

# Create mount directory
echo "[3/6] Creating mount directory..."
mkdir -p "$MOUNT_POINT"

# Backup fstab
echo "[4/6] Backing up fstab..."
cp /etc/fstab "/etc/fstab.backup.$(date +%Y%m%d-%H%M%S)"

# Configure persistent NFS mount
echo "[5/6] Configuring persistent mount..."

FSTAB_ENTRY="$NFS_SERVER:$NFS_SHARE $MOUNT_POINT nfs $MOUNT_OPTIONS 0 0"

if ! awk -v mp="$MOUNT_POINT" '
    $1 !~ /^#/ && $2 == mp {found=1}
    END {exit !found}
' /etc/fstab; then
    echo "$FSTAB_ENTRY" >> /etc/fstab
    echo "NFS mount added to /etc/fstab."
else
    echo "Mount point already configured in /etc/fstab."
    echo "Review the existing entry before proceeding."
    exit 1
fi

# Reload systemd
systemctl daemon-reload

# Activate the automount unit
echo "[6/6] Activating NFS automount..."

MOUNT_UNIT=$(systemd-escape -p --suffix=automount "$MOUNT_POINT")

systemctl start "$MOUNT_UNIT"

# Trigger mount and verify
if timeout 15 ls "$MOUNT_POINT" >/dev/null 2>&1 &&
   findmnt -t nfs,nfs4 --target "$MOUNT_POINT" >/dev/null; then
    echo "NFS share mounted successfully!"
else
    echo "NFS mount verification failed."
    echo "Check server connectivity, exports, and permissions."
    exit 1
fi

echo ""
echo "=================================="
echo " NFS Configuration Complete"
echo "=================================="

findmnt "$MOUNT_POINT"