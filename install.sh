#!/usr/bin/env bash
# Installs a LaunchDaemon that restarts powerd whenever it jams and refuses power assertions.
set -euo pipefail

label="com.${SUDO_USER:-$(whoami)}.powerd-watchdog"
plist="/Library/LaunchDaemons/$label.plist"

sed "s/LABEL_PLACEHOLDER/$label/" <<'EOF' | sudo tee "$plist" >/dev/null
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<!--
    Restarts powerd when it refuses every new power assertion with kIOReturnNoMemory (0xe00002bd) even though only a
    handful are held. While it is jammed, key presses cannot wake the displays. launchd starts a new powerd right after
    the kill.

    The script is inline because this runs as root: a separate script in a user-writable folder could be edited to run
    anything as root. caffeinate exits 1 when its assertion is refused, so it is the probe. It probes twice so one
    refusal can't trigger a restart.
-->
<dict>
    <key>Label</key>
    <string>LABEL_PLACEHOLDER</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>-c</string>
        <string>
/usr/bin/caffeinate -i -t 1 2>/dev/null || {
    /bin/sleep 5
    /usr/bin/caffeinate -i -t 1 2>/dev/null
} || {
    pid=$(/usr/bin/pgrep -x -u root powerd) || exit 0
    /bin/kill "$pid"
    echo "$(/bin/date '+%F %T') restarted powerd $pid because it refused power assertions"
}
        </string>
    </array>
    <key>StartInterval</key>
    <integer>120</integer>
    <key>RunAtLoad</key>
    <true/>
    <key>StandardOutPath</key>
    <string>/var/log/powerd-watchdog.log</string>
    <key>StandardErrorPath</key>
    <string>/var/log/powerd-watchdog.log</string>
</dict>
</plist>
EOF

sudo chown root:wheel "$plist"
sudo chmod 644 "$plist"
sudo launchctl bootout "system/$label" 2>/dev/null || true
sudo launchctl bootstrap system "$plist"

echo "Installed $label. It checks powerd every 2 minutes and logs restarts to /var/log/powerd-watchdog.log."
