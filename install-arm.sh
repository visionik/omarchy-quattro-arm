#!/usr/bin/env bash
# Package + config pass for Omarchy 4 on aarch64.
set -euo pipefail

OMARCHY_PATH="${OMARCHY_PATH:-$HOME/.local/share/omarchy}"
OMARCHY_OVERLAY="${OMARCHY_OVERLAY:-$HOME/.local/share/omarchy-quattro-arm}"
export PATH="$OMARCHY_PATH/bin:$PATH"

if [[ ! -d "$OMARCHY_PATH" || ! -d "$OMARCHY_OVERLAY" ]]; then
  echo "Missing $OMARCHY_PATH or $OMARCHY_OVERLAY. Run boot.sh first."
  exit 1
fi

if [[ $EUID -eq 0 ]]; then
  echo "install-arm.sh must run as the non-root user (with sudo)."
  exit 1
fi

have() { pacman -Si "$1" >/dev/null 2>&1; }
installed() { pacman -Q "$1" >/dev/null 2>&1; }

echo "==> yay"
if ! command -v yay >/dev/null 2>&1; then
  work=$(mktemp -d)
  git clone --depth 1 https://aur.archlinux.org/yay.git "$work/yay"
  (cd "$work/yay" && makepkg -si --noconfirm)
fi

echo "==> core packages from ALARM (skip missing)"
mapfile -t core < <(grep -vE '^\s*(#|$)' "$OMARCHY_OVERLAY/overlay/packages-core.txt")
ok=()
miss=()
for p in "${core[@]}"; do
  if have "$p"; then
    ok+=("$p")
  else
    miss+=("$p")
  fi
done
if ((${#ok[@]})); then
  sudo pacman -S --noconfirm --needed "${ok[@]}"
fi
if ((${#miss[@]})); then
  printf 'ALARM missing (%d): %s\n' "${#miss[@]}" "${miss[*]}"
fi

echo "==> AUR / build (best effort)"
mapfile -t aur < <(grep -vE '^\s*(#|$)' "$OMARCHY_OVERLAY/overlay/packages-aur.txt")
for p in "${aur[@]}"; do
  if installed "$p"; then
    echo "have $p"
    continue
  fi
  echo "yay -S $p"
  yay -S --noconfirm --needed "$p" || echo "WARN: failed $p (continuing)"
done

echo "==> Parallels Tools"
if [[ "${OMARCHY_VIRT:-}" == "parallels" ]] || systemd-detect-virt 2>/dev/null | grep -qi parallels; then
  bash "$OMARCHY_OVERLAY/overlay/parallels-tools.sh" || echo "WARN: Parallels Tools failed. Mount the ISO via Actions → Install Parallels Tools and re-run this script."
fi

echo "==> Hyprland VM rendering + official configs"
mkdir -p "$HOME/.config/hypr"
cp -f "$OMARCHY_OVERLAY/overlay/hypr/vm-rendering.conf" "$HOME/.config/hypr/vm-rendering.conf"
if [[ -d "$OMARCHY_PATH/config" ]]; then
  mkdir -p "$HOME/.config"
  cp -an "$OMARCHY_PATH/config/." "$HOME/.config/" || true
fi
if [[ -d "$OMARCHY_PATH/default/hypr" ]]; then
  mkdir -p "$HOME/.config/hypr"
  cp -an "$OMARCHY_PATH/default/hypr/." "$HOME/.config/hypr/" || true
fi
if [[ -d "$OMARCHY_PATH/shell" ]]; then
  mkdir -p "$HOME/.config/omarchy"
  ln -sfn "$OMARCHY_PATH/shell" "$HOME/.config/omarchy/shell" || true
fi
# source VM rendering from hyprland.conf if present
if [[ -f "$HOME/.config/hypr/hyprland.conf" ]] && ! grep -q vm-rendering.conf "$HOME/.config/hypr/hyprland.conf"; then
  printf '\nsource = ~/.config/hypr/vm-rendering.conf\n' >> "$HOME/.config/hypr/hyprland.conf"
fi

echo "==> Limine ARM (Parallels)"
if [[ -f "$OMARCHY_OVERLAY/overlay/limine-arm64.sh" ]]; then
  export OMARCHY_ARM=true
  bash "$OMARCHY_OVERLAY/overlay/limine-arm64.sh" || echo "WARN: Limine ARM setup failed. You can still boot via the archboot EFI entry."
fi

echo "==> services"
sudo systemctl enable --now NetworkManager.service 2>/dev/null || true
if command -v sddm >/dev/null 2>&1; then
  sudo systemctl enable sddm.service || true
fi

echo
echo "ARM install pass finished."
echo "Reboot, then if the display is the wrong size: Super+Esc → relaunch."
echo "Skipped ISO-only packages are listed in overlay/packages-skip.txt."
