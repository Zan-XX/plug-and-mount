# plug-and-mount

Opens anything you plug in so it shows up in your file manager, for barebones
distros or desktops whose own automounting is missing or broken.

| Plugged in | Result |
|---|---|
| USB sticks, external drives, SD cards, data CDs/DVDs | opened under `/run/media/$USER` |
| Encrypted drives (LUKS, BitLocker) | password window, then opened |
| Music CDs | tracks under `/run/user/$UID/gvfs` |
| Android phones, cameras, iPhones/iPads | opened under `/run/user/$UID/gvfs` |
| Anything that can't be opened | desktop notification saying why |

Internal disks are never touched.

## Install

    ./install.sh          # no root needed
    automount --check     # shows what the system is missing

On a new distro, run `automount --check` and install what it lists, using
the distro's package names. The essentials are **udisks2** and **util-linux**.
For phones, cameras and music CDs you also need **gvfs** with its MTP, gphoto2,
AFC and CDDA backends, plus **gvfs-fuse**. Encrypted drives need a password
window program (**pinentry-qt**, zenity, kdialog or yad). Error messages need
**libnotify** and a notification daemon.

## Init systems and libc

Starting at login, in order of preference:

- **systemd**: user service tied to the graphical session
- **OpenRC 0.62.6+**: user service (`~/.config/rc/init.d/automount`, default
  user runlevel; needs `pam_openrc` enabled, which Gentoo does by default).
  Log: `~/.local/state/automount.log`
- **Anything else** (runit, s6, dinit, older OpenRC): the XDG autostart entry,
  or `exec ~/.local/bin/automount` in your window manager's config

Service managers that start it before the desktop exists are fine: it finds the
running Wayland/X session and session bus itself when it needs them.

Works on glibc and musl. On busybox systems such as Alpine you still need
`bash` and util-linux's `lsblk` (busybox doesn't provide them). Without
`udevadm`, as on mdev systems, it checks for devices every 2 seconds instead.

## Remove

    ./uninstall.sh

## Tips

- Phones: unlock and choose **File transfer** (Android) or **Trust** (iPhone).
- Eject in the file manager before unplugging.
- Logs: `journalctl --user -u automount` (systemd) or `~/.local/state/automount.log` (OpenRC).

## Credits

Designed and written by **Claude** (Opus 5.5, an AI model by Anthropic) in a
Claude Code session. It started as a fix for a camera that wouldn't show up in
a file manager on Gentoo, and grew into a general tool. [@Zan-XX](https://github.com/Zan-XX)
requested, tested and published it on real hardware.

## License

MIT. See [LICENSE](LICENSE).
