#!/usr/bin/env bash
# Install a systemd user timer that runs scripts/update-engines.sh once a day.
# Remove: systemctl --user disable --now mediagrab-engines.timer
set -euo pipefail
project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
units="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
mkdir -p "$units"

cat >"$units/mediagrab-engines.service" <<EOF
[Unit]
Description=Update MediaGrab download engines
Wants=network-online.target
After=network-online.target

[Service]
Type=oneshot
ExecStart="$project_dir/scripts/update-engines.sh"
Nice=10
EOF

cat >"$units/mediagrab-engines.timer" <<EOF
[Unit]
Description=Update MediaGrab download engines daily

[Timer]
OnCalendar=daily
RandomizedDelaySec=1h
Persistent=true

[Install]
WantedBy=timers.target
EOF

systemctl --user daemon-reload
systemctl --user enable --now mediagrab-engines.timer
