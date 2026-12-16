#!/bin/bash
# Builds the Debian 13 template that create.yml clones. Run once, from this folder:
#   ssh root@<proxmox-ip> 'bash -s' < make-template.sh
set -euo pipefail

ID=9000
IMAGE=debian-13-generic-amd64.qcow2
URL=https://cloud.debian.org/images/cloud/trixie/latest

cd /var/lib/vz/template
wget -nv -O "$IMAGE" "$URL/$IMAGE"
wget -qO- "$URL/SHA512SUMS" | grep " $IMAGE\$" | sha512sum -c -

# scsi0 is the system disk, scsi1 is the drive cloud-init reads its settings from.
qm create $ID --name debian-13-cloud --ostype l26 \
  --machine q35 --bios ovmf --efidisk0 local-lvm:1,efitype=4m,pre-enrolled-keys=0 \
  --cpu host --cores 2 --memory 2048 --balloon 0 --agent enabled=1 \
  --net0 virtio,bridge=vmbr0 --scsihw virtio-scsi-single \
  --scsi0 "local-lvm:0,import-from=$PWD/$IMAGE,discard=on,ssd=1,iothread=1" \
  --scsi1 local-lvm:cloudinit --boot order=scsi0 --serial0 socket
qm template $ID
rm "$IMAGE"
