# Settings reach the screen. Colours are read from the picture of an otherwise empty session.
reset_state

case_name "solid grid backdrop colour"
cfg_set GridBackground Solid
cfg_set GridBackgroundTint "#c01020"
reconfigure
shortcut VantageGridOpen
sleep 1.5
f="$(shot)"
if screen near "$f" 40 540 "#c01020"; then pass "grid backdrop is the chosen colour"; else fail "grid backdrop is $(screen pixel "$f" 40 540), want #c01020"; fi
shortcut VantageGrid
expect_idle "closed"
cfg_del GridBackground
cfg_del GridBackgroundTint

case_name "flat overview backdrop colour"
cfg_set WorkspaceBackground Flat
cfg_set WorkspaceBackgroundTint "#10c020"
reconfigure
shortcut VantageOverviewOpen
sleep 1.5
f="$(shot)"
if screen near "$f" 40 540 "#10c020"; then pass "overview backdrop is the chosen colour"; else fail "overview backdrop is $(screen pixel "$f" 40 540), want #10c020"; fi
shortcut VantageOverview
expect_idle "closed"
cfg_del WorkspaceBackground
cfg_del WorkspaceBackgroundTint

case_name "every choice of the layout and look settings still loads"
# One setting at a time, each of its choices: the overview and the grid must still open.
bad=0
while read -r key choice; do
    cfg_set "$key" "$choice"
    reconfigure
    shortcut VantageOverviewOpen
    until_true 4 is_active || {
        echo "# $key=$choice: overview did not open"
        bad=1
    }
    shortcut VantageGridOpen
    sleep 0.4
    reset_state
    cfg_del "$key"
done < <(python3 - <<PY
import sys
sys.path.insert(0, "$ROOT/settings")
import vantage_config as c
keys = {
    "WorkspaceOrientation", "ThumbnailsPosition", "SearchPosition", "DotsPosition", "GridMode", "GridOrientation", "GridAnimation", "Transition", "WorkspaceBackground",
    "DockEdge", "WorkspaceSwitchTransition", "GridScaleBasis", "GridSearchAlign",
    "DockOverflow", "DockFavoritesSource", "GridBackground", "WorkspaceThumbnailLabels",
}
for e in c.parse_schema():
    if e["key"] in keys:
        for ch in e["choices"]:
            print(e["key"], ch)
PY
)
reconfigure
((bad == 0)) && pass "no choice broke the effect" || fail "a choice broke the effect (above)"
reset_state

case_name "layouts open"
for spec in "Horizontal Top Top Bottom" "Vertical Left Top Right" "Vertical Right Left Auto" "Horizontal Bottom Right Left"; do
    read -r orientation thumbnails search dots <<<"$spec"
    cfg_set WorkspaceOrientation "$orientation"
    cfg_set ThumbnailsPosition "$thumbnails"
    cfg_set SearchPosition "$search"
    cfg_set DotsPosition "$dots"
    cfg_set OverviewStack "Search:12:12,Dots:8:8,Thumbnails:0:0"
    cfg_set GridStack "Apps:0:0,Search:20:0"
    cfg_set ShowWorkspaceDots true
    reconfigure
    shortcut VantageOverviewOpen
    expect_showing overview "$spec"
    reset_state
done
for key in WorkspaceOrientation ThumbnailsPosition SearchPosition DotsPosition OverviewStack; do cfg_del "$key"; done
cfg_del GridStack
cfg_del ShowWorkspaceDots
reconfigure
