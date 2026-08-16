# Parallels notes

- 3D acceleration on.
- btrfs root. ext4 + Limine drops into an emergency shell because the
  installer writes `rootfstype=btrfs`.
- Mount Parallels Tools before or during `boot.sh`.
- Super+Space: disable the macOS shortcut for the VM, or Spotlight steals it.
- After resize: Super+Esc → relaunch. No Wayland display hotplug from Tools.
- One virtual display. Multi-monitor in the guest is unreliable.
