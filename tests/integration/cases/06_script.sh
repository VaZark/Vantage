# The KWin script: dynamic workspaces and the empty-workspace overview.
reset_state
command -v konsole >/dev/null 2>&1 || {
    case_name "script"
    skip "konsole not installed"
    return 0
}

case_name "dynamic workspaces add an empty one"
cfg_set DynamicWorkspaces true Script-vantage-script
kw /KWin reconfigure >/dev/null
sleep 1
assert_eq "$(desktop_count)" 1 "one desktop to begin with"
start_window
if until_true 20 desktops_are 2; then pass "a second desktop appears when the first has a window"; else fail "desktop count is $(desktop_count), want 2"; fi
stop_window
if until_true 10 desktops_are 1; then pass "it is removed when the window closes"; else fail "desktop count is $(desktop_count), want 1"; fi
cfg_set DynamicWorkspaces false Script-vantage-script

case_name "fixed workspaces stay fixed"
kw /KWin reconfigure >/dev/null
sleep 1
start_window
sleep 4
assert_eq "$(desktop_count)" 1 "no desktop is added when DynamicWorkspaces is off"
stop_window

case_name "overview opens when the last window closes"
cfg_set EmptyWorkspaceOverview true Script-vantage-script
kw /KWin reconfigure >/dev/null
sleep 1
start_window
sleep 4
reset_state
stop_window
expect_showing overview "closing the last window opens the overview"
reset_state
cfg_set EmptyWorkspaceOverview false Script-vantage-script
kw /KWin reconfigure >/dev/null
