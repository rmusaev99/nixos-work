#!/usr/bin/env bash
set -e

DISK="${1:-}"

if [ -z "$DISK" ]; then
  echo "Usage: $0 /dev/sdX"
  echo ""
  lsblk -o NAME,SIZE,MODEL,TYPE | grep -v loop
  exit 1
fi

if [ ! -b "$DISK" ]; then
  echo "Error: $DISK is not a block device"
  exit 1
fi

echo "Target disk: $DISK"
lsblk "$DISK"
echo ""
echo "WARNING: This will ERASE all data on $DISK"
read -rp "Type 'yes' to continue: " confirm
[ "$confirm" = "yes" ] || exit 1

# Partition (GPT: 512MB EFI + rest for root)
echo "Partitioning..."
parted -s "$DISK" -- mklabel gpt
parted -s "$DISK" -- mkpart ESP fat32 1MB 512MB
parted -s "$DISK" -- set 1 esp on
parted -s "$DISK" -- mkpart primary ext4 512MB 100%

# Partition names (nvme uses p1/p2, everything else uses 1/2)
if [[ "$DISK" == *nvme* ]] || [[ "$DISK" == *mmcblk* ]]; then
  PART1="${DISK}p1"
  PART2="${DISK}p2"
else
  PART1="${DISK}1"
  PART2="${DISK}2"
fi

# Format
echo "Formatting..."
mkfs.fat -F 32 -n BOOT "$PART1"
mkfs.ext4 -L nixos "$PART2"

# Mount
echo "Mounting..."
mount /dev/disk/by-label/nixos /mnt
mkdir -p /mnt/boot
mount /dev/disk/by-label/BOOT /mnt/boot

# Install from local flake (same directory as this script)
FLAKE_DIR="$(cd "$(dirname "$0")" && pwd)"
echo "Installing NixOS from $FLAKE_DIR..."
nixos-install --no-root-passwd --flake "$FLAKE_DIR#nixos"

echo ""
echo "Done! Set a password for 'rm' with:"
echo "  nixos-enter --root /mnt -- passwd rm"
echo ""
echo "Then reboot and remove the USB."
