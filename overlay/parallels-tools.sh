#!/usr/bin/env bash
# Install Parallels Tools from the mounted ISO.
set -euo pipefail

iso=""
for cand in /dev/sr0 /dev/cdrom /dev/sr1; do
  if [[ -b "$cand" ]]; then
    iso="$cand"
    break
  fi
done

mnt=/mnt/parallels-tools
sudo mkdir -p "$mnt"

if ! mountpoint -q "$mnt"; then
  if [[ -n "$iso" ]]; then
    sudo mount -o ro "$iso" "$mnt" || true
  fi
fi

if [[ ! -x "$mnt/install" && ! -x "$mnt/install.sh" ]]; then
  echo "Parallels Tools ISO is not mounted."
  echo "In Parallels: Actions → Install Parallels Tools, then re-run."
  exit 1
fi

installer="$mnt/install"
[[ -x "$mnt/install.sh" ]] && installer="$mnt/install.sh"
echo "Running $installer"
sudo "$installer" || true
echo "Parallels Tools installer finished (guest kernel may need a reboot)."
