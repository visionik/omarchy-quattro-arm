#!/usr/bin/env bash
# Create a sudo user and re-exec boot.sh as that user.
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "user-setup.sh is meant to run as root."
  exit 1
fi

read -r -p "Username [${OMARCHY_USER:-viz}]: " u
u=${u:-${OMARCHY_USER:-viz}}

if ! id -u "$u" >/dev/null 2>&1; then
  useradd -m -G wheel -s /bin/bash "$u"
  echo "Set a password for $u"
  passwd "$u"
fi

echo "$u ALL=(ALL) NOPASSWD: ALL" > "/etc/sudoers.d/99-omarchy-install-$u"
chmod 440 "/etc/sudoers.d/99-omarchy-install-$u"

boot=""
if [[ -n "${OVERLAY_ROOT:-}" && -f "${OVERLAY_ROOT}/boot.sh" ]]; then
  dest="/home/$u/omarchy-quattro-arm"
  rm -rf "$dest"
  cp -a "$OVERLAY_ROOT" "$dest"
  chown -R "$u:$u" "$dest"
  boot="$dest/boot.sh"
else
  install -d -o "$u" -g "$u" "/home/$u/omarchy-quattro-arm"
  curl -fsSL "https://raw.githubusercontent.com/${OVERLAY_REPO:-visionik/omarchy-quattro-arm}/${OVERLAY_REF:-main}/boot.sh" \
    -o "/home/$u/omarchy-quattro-arm/boot.sh"
  chown "$u:$u" "/home/$u/omarchy-quattro-arm/boot.sh"
  boot="/home/$u/omarchy-quattro-arm/boot.sh"
fi

chmod +x "$boot"
echo "Re-running install as $u"
exec su - "$u" -c "bash '$boot'"
