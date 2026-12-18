#!/bin/sh
# Stops automount and removes everything install.sh added. Drives that are
# open stay open; eject them as usual. Plain POSIX sh (works on busybox/musl).
bin=$HOME/.local/bin/automount
cfg=${XDG_CONFIG_HOME:-$HOME/.config}

if command -v systemctl >/dev/null 2>&1; then
    systemctl --user disable --now automount.service >/dev/null 2>&1
    rm -f "$cfg/systemd/user/automount.service"
    systemctl --user daemon-reload >/dev/null 2>&1
fi
if command -v rc-update >/dev/null 2>&1; then
    rc-service --user automount stop >/dev/null 2>&1
    rc-update --user del automount default >/dev/null 2>&1
    rm -f "$cfg/rc/init.d/automount"
fi
pkill -u "$(id -u)" -f "$bin" 2>/dev/null
rm -f "$bin" "$cfg/autostart/automount.desktop"
echo "automount removed. If you added 'exec $bin' to a window manager config, remove that line too."
