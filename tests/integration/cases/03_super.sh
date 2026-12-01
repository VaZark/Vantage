# The Super key flows (ADR 0026): VantageLauncherActivate is what the launcher applet calls.
reset_state
press() { shortcut VantageLauncherActivate; }

case_name "super defaults: overview, grid, close"
press
expect_showing overview "tap opens the overview"
press
expect_showing grid "second press goes to the grid"
press
expect_idle "third press closes"

# SuperTapAction SuperDoubleAction SuperInGridAction -> expected states after 1, 2, 3 presses
flow() { # tap double ingrid s1 s2 s3
    cfg_set SuperTapAction "$1"
    cfg_set SuperDoubleAction "$2"
    cfg_set SuperInGridAction "$3"
    reconfigure
    case_name "super flow $1/$2/$3"
    local s
    for s in "$4" "$5" "$6"; do
        press
        sleep 0.4
        expect_showing "$s" "press -> $s"
    done
    reset_state
}
flow Grid Grid Close grid idle grid
flow Grid Grid Overview grid overview grid
flow Overview Close Close overview idle overview
flow Overview None Close overview overview overview
flow None Grid Close idle idle idle

cfg_del SuperTapAction
cfg_del SuperDoubleAction
cfg_del SuperInGridAction
reconfigure
reset_state
