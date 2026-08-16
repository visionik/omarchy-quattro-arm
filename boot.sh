#!/usr/bin/env bash
# Omarchy 4 Quattro ARM bootstrap for Parallels / Arch Linux ARM.
# Run as root on a fresh aarch64 Arch VM. Do not use on x86.
set -euo pipefail

OVERLAY_REPO="${OVERLAY_REPO:-visionik/omarchy-quattro-arm}"
OVERLAY_REF="${OVERLAY_REF:-main}"
OMARCHY_UPSTREAM_REPO="${OMARCHY_UPSTREAM_REPO:-basecamp/omarchy}"
OMARCHY_UPSTREAM_REF="${OMARCHY_UPSTREAM_REF:-v4.0.0}"

export OMARCHY_ONLINE_INSTALL=true
export OMARCHY_ARM=true
export OMARCHY_QUATTRO_ARM=true

arch=$(uname -m)
if [[ "$arch" != "aarch64" && "$arch" != "arm64" ]]; then
  echo "This installer is aarch64 only (got $arch). Official Omarchy ISO is the x86 path."
  exit 1
fi

if [[ ! -f /etc/arch-release ]]; then
  echo "Need vanilla Arch Linux ARM (or Asahi ALARM). /etc/arch-release missing."
  exit 1
fi

virt="none"
if command -v systemd-detect-virt >/dev/null 2>&1; then
  virt=$(systemd-detect-virt || echo none)
fi
export OMARCHY_VIRT="$virt"
if [[ "$virt" != "none" ]]; then
  export OMARCHY_VIRTUALIZATION=true
fi

# Piped `curl | bash` has no BASH_SOURCE; treat that as a remote run.
if [[ -n "${BASH_SOURCE[0]:-}" ]]; then
  here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
else
  here=""
fi
if [[ -n "$here" && -f "$here/overlay/pacman.conf.arm" ]]; then
  OVERLAY_ROOT="$here"
else
  OVERLAY_ROOT=""
fi

echo
echo "omarchy-quattro-arm"
echo "  arch=$arch virt=$virt"
echo "  upstream=${OMARCHY_UPSTREAM_REPO}@${OMARCHY_UPSTREAM_REF}"
echo

if [[ $EUID -eq 0 ]]; then
  echo "Root: creating a non-root user, then re-running as that user."
  if [[ -n "$OVERLAY_ROOT" && -f "$OVERLAY_ROOT/overlay/user-setup.sh" ]]; then
    OVERLAY_ROOT="$OVERLAY_ROOT" bash "$OVERLAY_ROOT/overlay/user-setup.sh"
  else
    curl -fsSL "https://raw.githubusercontent.com/${OVERLAY_REPO}/${OVERLAY_REF}/overlay/user-setup.sh" | bash
  fi
  exit 0
fi

if ! command -v sudo >/dev/null 2>&1; then
  echo "Need sudo as the non-root user."
  exit 1
fi

echo "Installing Arch Linux ARM mirrors (not pkgs.omarchy.org)."
tmp=$(mktemp -d)
if [[ -n "$OVERLAY_ROOT" ]]; then
  sudo cp -f "$OVERLAY_ROOT/overlay/mirrorlist.arm" /etc/pacman.d/mirrorlist
  sudo cp -f "$OVERLAY_ROOT/overlay/pacman.conf.arm" /etc/pacman.conf
else
  curl -fsSL "https://raw.githubusercontent.com/${OVERLAY_REPO}/${OVERLAY_REF}/overlay/mirrorlist.arm" -o "$tmp/mirrorlist.arm"
  curl -fsSL "https://raw.githubusercontent.com/${OVERLAY_REPO}/${OVERLAY_REF}/overlay/pacman.conf.arm" -o "$tmp/pacman.conf.arm"
  sudo cp -f "$tmp/mirrorlist.arm" /etc/pacman.d/mirrorlist
  sudo cp -f "$tmp/pacman.conf.arm" /etc/pacman.conf
fi
if [[ ! -f /etc/pacman.d/mirrorlist.asahi-alarm ]]; then
  echo "# no asahi mirrors on a Parallels VM" | sudo tee /etc/pacman.d/mirrorlist.asahi-alarm >/dev/null
fi

echo "pacman -Syu"
sudo pacman -Syu --noconfirm
sudo pacman -S --noconfirm --needed git curl sudo base-devel

export OMARCHY_PATH="$HOME/.local/share/omarchy"
export OMARCHY_OVERLAY="$HOME/.local/share/omarchy-quattro-arm"
rm -rf "$OMARCHY_PATH" "$OMARCHY_OVERLAY"
echo "Cloning official Omarchy ${OMARCHY_UPSTREAM_REF} (configs + package lists)."
git clone --depth 1 --branch "$OMARCHY_UPSTREAM_REF" \
  "https://github.com/${OMARCHY_UPSTREAM_REPO}.git" "$OMARCHY_PATH"

if [[ -n "$OVERLAY_ROOT" ]]; then
  mkdir -p "$OMARCHY_OVERLAY"
  cp -a "$OVERLAY_ROOT/." "$OMARCHY_OVERLAY/"
else
  git clone --depth 1 --branch "$OVERLAY_REF" \
    "https://github.com/${OVERLAY_REPO}.git" "$OMARCHY_OVERLAY"
fi

echo "Starting ARM install pass."
bash "$OMARCHY_OVERLAY/install-arm.sh"
