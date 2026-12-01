#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Lint everything: qmllint, QML/JS line width (140), then ruff, shellcheck and shfmt via pre-commit.
# Usage: scripts/lint.sh            all checks on the whole tree
#        scripts/lint.sh --qml [F]  qmllint only (files, or every QML file)
#        scripts/lint.sh --width [F] line width only
# Format: ruff format and shfmt run through `pre-commit run --all-files`. QML has no formatter:
# qmlformat moves comments away from the properties they describe (docs/decisions/0034).
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
max=140

files() { if (($# > 0)); then printf '%s\n' "$@"; else git ls-files "$pattern"; fi; }

qml() {
    pattern='*.qml'
    local bad=0 f
    while read -r f; do
        # qmllint exits non-zero for warnings Plasma's private modules always raise; fail on errors only.
        if qmllint "$f" 2>&1 | grep -i -B1 -A3 'error'; then bad=1; fi
    done < <(files "$@")
    return $bad
}

width() {
    pattern='*.qml'
    local out
    out="$(files "$@" | xargs awk -v m="$max" 'length > m { print FILENAME ":" FNR ": " length " columns" }')"
    [[ -z "$out" ]] || {
        echo "$out"
        return 1
    }
}

case "${1:-}" in
    --qml)
        shift
        qml "$@"
        ;;
    --width)
        shift
        width "$@"
        ;;
    "")
        qml
        width
        pre-commit run --all-files
        ;;
    *)
        echo "usage: $0 [--qml|--width] [files]" >&2
        exit 2
        ;;
esac
