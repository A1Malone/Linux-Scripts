# Fresh start script

Script used for basic hardening of a new ubuntu server. Works with Ubuntu

## What this scripts does 
1. Install the NFS client packages.
2. Create a local mount directory.
3. Mount the remote NFS share.
4. Configure persistent mounting through /etc/fstab.
5. Use systemd automount to avoid boot delays if the NFS server is offline.
6. Verify that the mount works.

## Variables that you need to edit
```bash
NFS_SERVER="192.168.1.100"
NFS_SHARE="/srv/nfs/shared"
MOUNT_POINT="/mnt/nfs-share"
```

## Installation
paste or pull the script from github then run 
```bash
chmod +x mount-nfs-script.sh
sudo ./mount-nfs-script.sh
```