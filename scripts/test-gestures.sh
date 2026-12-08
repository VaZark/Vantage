#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Test the swipe gestures (GestureFingers) in the live session with a virtual touchpad.
# It plays 3-finger swipes through /dev/uinput (tests/hardware/vtouchpad.py) and checks, through
# KWin's active-effect list, that up opens Vantage, down closes it, and a horizontal or too short
# swipe does nothing. It loads a throwaway copy of the effect under its own id, so your Vantage
# settings and QML cache are untouched, and removes it afterwards. Your own Vantage effect is
# unloaded while it runs (two effects with the same swipe cancel each other) and loaded again. The app grid step is not
# asserted: the grid is not visible in the active-effect list.
# Needs: group `input` (write access to /dev/uinput), KWin running, Vantage installed.
# Close KWin's built-in Overview gestures first if you test 4 fingers (they use the same swipe).
# Usage: scripts/test-gestures.sh
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# A new id every run: KWin keeps the QML of an id for the life of the process, so a reused id would test old code.
id="vantagegesturetest$$"
dir="${XDG_DATA_HOME:-$HOME/.local/share}/kwin/effects/$id"
fingers=3
fails=0
fx=(qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects)

[[ -w /dev/uinput ]] || {
    echo "no write access to /dev/uinput: join the 'input' group and log in again" >&2
    exit 2
}

# The same swipe on two effects is ambiguous for KWin and neither runs, so step the real one aside.
was_loaded=false
if "${fx[@]}.isEffectLoaded" vantage 2>/dev/null | grep -q true; then
    was_loaded=true
fi

cleanup() {
    "${fx[@]}.unloadEffect" "$id" >/dev/null 2>&1 || true
    if [[ "$was_loaded" == true ]]; then "${fx[@]}.loadEffect" vantage >/dev/null 2>&1 || true; fi
    rm -rf "$dir"
    kwriteconfig6 --file kwinrc --group "Effect-$id" --key GestureFingers --delete
}
trap cleanup EXIT

[[ "$was_loaded" == false ]] || "${fx[@]}.unloadEffect" vantage >/dev/null
mkdir -p "$dir"
ln -sfn "$root/effect/contents" "$dir/contents"
sed "s/\"Id\": *\"vantage\"/\"Id\": \"$id\"/" "$root/effect/metadata.json" >"$dir/metadata.json"
kwriteconfig6 --file kwinrc --group "Effect-$id" --key GestureFingers "$fingers"
"${fx[@]}.loadEffect" "$id" >/dev/null
sleep 1
"${fx[@]}.isEffectLoaded" "$id" | grep -q true || {
    echo "the test effect did not load" >&2
    exit 1
}

shown() { "${fx[@]}.activeEffects" | grep -qx "$id" && echo open || echo closed; }

# expect NAME WANT STEP...: play the steps with the right number of fingers, compare the state.
expect() {
    local name="$1" want="$2" got
    shift 2
    python3 "$root/tests/hardware/vtouchpad.py" "$fingers" "$@"
    sleep 1
    got="$(shown)"
    if [[ "$got" == "$want" ]]; then
        printf 'PASS  %s\n' "$name"
    else
        printf 'FAIL  %s (wanted %s, got %s)\n' "$name" "$want" "$got"
        fails=$((fails + 1))
    fi
}

# Swipe lengths (device units, 10 = 1 mm): KWin reports a swipe as complete at about 270; the
# effect finishes one lifted past GestureCommitAt (default 50 %), so 200 counts and 100 does not.
expect "a short swipe springs back" closed up:100
expect "a horizontal swipe does nothing" closed left right

# Hold the fingers half way: the overview must already be on screen, following them.
python3 "$root/tests/hardware/vtouchpad.py" "$fingers" up:100:hold &
pad=$!
sleep 3
during="$(shown)"
wait "$pad"
sleep 1
if [[ "$during" == open && "$(shown)" == closed ]]; then
    echo "PASS  the overview follows fingers held half way, then springs back"
else
    echo "FAIL  fingers held half way (while held: $during, after lifting: $(shown); wanted open, then closed)"
    fails=$((fails + 1))
fi

expect "a swipe lifted past half way opens the overview" open up:200
expect "a complete swipe opens the app grid (still shown)" open up
expect "a swipe down goes back to the overview (still shown)" open down
expect "a swipe down closes" closed down
expect "a swipe down with nothing open stays closed" closed down

((fails == 0)) && echo "all gesture checks passed" || echo "$fails gesture check(s) failed"
exit $((fails > 0))
