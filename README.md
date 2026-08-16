# omarchy-quattro-arm

Omarchy 4 (Quattro) overlay for **Apple Silicon + Parallels**.

Official Omarchy 4 ships an x86_64 ISO only. There is no `pkgs.omarchy.org/aarch64`.
DHH closed the aarch64 PR ([basecamp/omarchy#1897](https://github.com/basecamp/omarchy/pull/1897))
because it targeted pre-Quattro. This repo is the ARM path: Arch Linux ARM in a
Parallels VM, then official v4.0.0 configs plus the shims ARM still needs.

Status: **v0 bootstrap**. First goal is a bootable Hyprland + Quickshell session
on aarch64. Omarchy-branded packages that only exist on the x86 ISO
(`aether`, `omacalc`, `omarchy-nvim`, …) are skipped until they build.

## What you run (inside the VM, as root)

```bash
curl -fsSL https://raw.githubusercontent.com/visionik/omarchy-quattro-arm/main/boot.sh | bash
```

Until this is on GitHub, copy the folder onto the VM and run `sudo bash boot.sh`.

## Parallels VM (on the Mac)

1. Parallels → New → Linux → Other Linux ARM 64-bit.
2. 4+ CPUs, 8+ GB RAM, 64+ GB disk, **3D acceleration on**.
3. Boot [archboot aarch64](https://release.archboot.com/aarch64/latest/iso/).
4. Minimal Arch ARM install. **btrfs root**, not ext4.
5. Boot the VM. Actions → **Install Parallels Tools** (mount the ISO).
6. Log in as root and run `boot.sh`.
7. Parallels prefs: keep Super+Space inside the VM (not Spotlight).
8. After you resize the window: Super+Esc → relaunch. Tools are X11-only;
   Hyprland will not auto-resize.

Do **not** boot `https://iso.omarchy.org/omarchy-4.0.0.iso`. It is x86_64.
Do **not** run the official `boot.sh` from `basecamp/omarchy` master. It
rewrites pacman to `stable-mirror.omarchy.org` and aborts unless `uname -m`
is `x86_64`.

## Layout

```
boot.sh                 # one-liner entry
install-arm.sh          # package + config pass
overlay/
  pacman.conf.arm
  mirrorlist.arm
  packages-core.txt     # try from ALARM / extra
  packages-aur.txt      # AUR / build
  packages-skip.txt     # x86 / ISO-only
  hypr/vm-rendering.conf
  parallels-tools.sh
  limine-arm64.sh
  user-setup.sh
```

Upstream configs are cloned from `basecamp/omarchy` @ `v4.0.0`.
ARM pacman/Limine pieces started from [jondkinney/armarchy](https://github.com/jondkinney/armarchy)
`amarchy-3-x` (MIT), then cut down for Quattro (no Walker/Waybar/Mako).

## Known holes

- `quickshell-git` must come from AUR or a local PKGBUILD. That is the shell.
- No official Omarchy package repo on aarch64.
- Parallels display: relaunch Hyprland after resize.
- Single virtual monitor is the reliable setup.
