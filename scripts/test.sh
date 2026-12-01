#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Run the Vantage tests.
# Usage: scripts/test.sh              unit + QML tests, then the nested-KWin integration tests
#        scripts/test.sh --fast       unit + QML tests only (seconds, no KWin)
#        scripts/test.sh --unit       Python unit tests only
#        scripts/test.sh --qml        QML logic tests only
#        scripts/test.sh --integration  nested KWin tests only (about 2 minutes; needs kwin_wayland)
# Everything runs against throwaway config and state: nothing touches your session.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

unit() { python3 -m unittest discover -s tests/unit -t .; }

# Qt 6's runner (the plain `qmltestrunner` on some systems is Qt 5's).
qml_runner() {
    local c
    for c in qmltestrunner6 /usr/lib/qt6/bin/qmltestrunner /usr/lib64/qt6/bin/qmltestrunner; do
        if command -v "$c" >/dev/null 2>&1; then
            echo "$c"
            return 0
        fi
    done
    echo "no Qt 6 qmltestrunner found (qt6-declarative)" >&2
    return 1
}

qml() {
    [[ -d tests/qml ]] || return 0
    local runner out
    runner="$(qml_runner)"
    out="$(cd tests/qml && "$runner" -platform offscreen 2>&1)" || {
        echo "$out"
        return 1
    }
    echo "$out" | grep Totals
}

integration() { tests/integration/run.sh; }

case "${1:-all}" in
    --unit) unit ;;
    --qml) qml ;;
    --integration) integration ;;
    --fast)
        unit
        qml
        ;;
    all)
        unit
        qml
        integration
        ;;
    *)
        sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'
        exit 2
        ;;
esac
