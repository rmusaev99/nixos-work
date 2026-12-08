#!/usr/bin/env bash
set -e

EXTRA="--extra-experimental-features 'nix-command flakes'"

echo "Building VM..."
nix build --extra-experimental-features "nix-command flakes" \
  .#nixosConfigurations.nixos.config.system.build.vm

echo ""
echo "Done! Run the VM with:"
echo "  ./result/bin/run-nixos-vm"
echo ""
echo "Login: rm / nixos"
echo "After login on tty1, sway starts automatically."
