#!/bin/sh
# Installs automount for the current user (no root needed) and starts it.
# Plain POSIX sh, so it also runs on busybox/musl systems such as Alpine.
#   - copies the script to ~/.local/bin/automount
#   - systemd: a user service tied to the graphical session
#   - OpenRC (0.62.6+ with user services): a user service in the default runlevel
#   - every system: an XDG autostart entry (desktops and most session managers)
#   - bare window managers: prints the one line to add to your WM config
# Only one copy ever works at a time, however many of these start it.
set -e
here=$(cd "$(dirname "$0")" && pwd)
bin=$HOME/.local/bin/automount
cfg=${XDG_CONFIG_HOME:-$HOME/.config}
started=""

if ! command -v bash >/dev/null 2>&1; then
    echo "automount needs bash. Install it first (Alpine: doas apk add bash), then re-run this." >&2
    exit 1
fi

mkdir -p "$HOME/.local/bin" "$cfg/autostart"
cp "$here/automount" "$bin"
chmod 755 "$bin"
echo "Installed $bin"

# Autostart entry: GNOME, KDE, XFCE, COSMIC, LXQt, MATE, Cinnamon, and WMs using dex.
cat > "$cfg/autostart/automount.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Automount
Comment=Open plugged-in drives, cards, discs, phones and cameras automatically
Exec=$bin
Terminal=false
NoDisplay=true
X-GNOME-Autostart-enabled=true
EOF
echo "Added autostart entry $cfg/autostart/automount.desktop"

stop_loose_copies() {
    # Copies started outside a service manager (autostart, an earlier install).
    pkill -u "$(id -u)" -f "^/bin/bash $bin\$" 2>/dev/null || true
    pkill -u "$(id -u)" -f "^bash $bin\$" 2>/dev/null || true
}

# --- systemd -----------------------------------------------------------------
if command -v systemctl >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1; then
    mkdir -p "$cfg/systemd/user"
    systemctl --user disable automount.service >/dev/null 2>&1 || true
    cat > "$cfg/systemd/user/automount.service" <<EOF
[Unit]
Description=Open plugged-in drives, cards, discs, phones and cameras automatically
PartOf=graphical-session.target
After=graphical-session.target

[Service]
ExecStart=$bin
Restart=on-failure
RestartSec=5

[Install]
WantedBy=graphical-session.target
EOF
    systemctl --user daemon-reload
    systemctl --user enable automount.service >/dev/null
    echo "Enabled systemd user service automount.service"
    if systemctl --user is-active -q graphical-session.target; then
        stop_loose_copies
        systemctl --user restart automount.service
        sleep 2
        systemctl --user is-active -q automount.service && started="systemd"
    fi

# --- OpenRC (user services: OpenRC 0.62.6+, started at login by pam_openrc) ---
elif command -v rc-update >/dev/null 2>&1 && rc-update --user show >/dev/null 2>&1; then
    mkdir -p "$cfg/rc/init.d" "$HOME/.local/state"
    cat > "$cfg/rc/init.d/automount" <<EOF
#!/sbin/openrc-run
description="Open plugged-in drives, cards, discs, phones and cameras automatically"
supervisor=supervise-daemon
command="$bin"
output_log="$HOME/.local/state/automount.log"
error_log="$HOME/.local/state/automount.log"
respawn_delay=5
EOF
    chmod 755 "$cfg/rc/init.d/automount"
    rc-update --user add automount default >/dev/null 2>&1 || true
    echo "Added OpenRC user service 'automount' to your default runlevel"
    stop_loose_copies
    rc-service --user automount restart >/dev/null 2>&1 \
        || rc-service --user automount start >/dev/null 2>&1 || true
    sleep 2
    rc-service --user automount status >/dev/null 2>&1 && started="OpenRC"
fi

# If no service manager started it, start it now in the background.
if [ -z "$started" ]; then
    if ! pgrep -u "$(id -u)" -f "$bin" >/dev/null 2>&1; then
        nohup "$bin" >/dev/null 2>&1 &
    fi
    started="in the background; from now on it starts with your desktop"
fi
echo "Started it ($started)."

echo
echo "On a bare window manager with no autostart support (i3, sway, dwm, river, ...),"
echo "add this to its startup config:   exec $bin"
echo
"$bin" --check
