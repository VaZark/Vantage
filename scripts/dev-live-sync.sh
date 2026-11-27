#!/usr/bin/env bash
# Development helper: mirror [Effect-vantage] of kwinrc into the settings group of a test copy of
# the effect and tell KWin to re-read it, so changes made in System Settings show up in a session
# whose loaded effect is a copy (KWin keeps the QML of an effect id it has already loaded, so a
# fresh copy needs a fresh id, and a fresh id has its own settings group).
# Usage: scripts/dev-live-sync.sh <copy-id> [seconds]    (stop with Ctrl+C or kill)
set -euo pipefail
copy="${1:?copy id, e.g. gnomlive123}"
every="${2:-1}"
dump() { python3 "$(dirname "${BASH_SOURCE[0]}")/dump-config.py" --current 2>/dev/null | grep -v '^#' || true; }
last=""
while true; do
    now="$(dump)"
    if [[ "$now" != "$last" ]]; then
        while IFS='=' read -r key value; do
            [[ -z "$key" ]] && continue
            kwriteconfig6 --file kwinrc --group "Effect-$copy" --key "$key" -- "$value"
        done <<<"$now"
        qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect "$copy" >/dev/null 2>&1 || true
        last="$now"
    fi
    sleep "$every"
done
