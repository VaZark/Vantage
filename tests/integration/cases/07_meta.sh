# The Meta chain: Plasma "activate application launcher" -> Vantage Launcher applet -> the effect.
# Plasma has no priority order for launchers, so a second launcher on a panel is also tested.
reset_state
case_name "meta chain"
if [[ "${VANTAGE_IT_PLASMA:-1}" == 0 ]] || ! plasma_start; then
    skip "no Plasma shell in this session (plasmashell missing or VANTAGE_IT_PLASMA=0)"
    return 0
fi

case_name "the Vantage Launcher is the only launcher"
widgets="$(plasma_widgets)"
assert_contains "$widgets" "io.github.vazark.vantage.launcher" "applet loaded"
assert_eq "$(grep -c 'org.kde.plasma.kickoff' <<<"$widgets" || true)" 0 "no Kickoff on any panel"

case_name "meta opens the overview through the applet"
press_meta
expect_showing overview "Meta -> overview"
press_meta
expect_showing grid "Meta again -> grid"
press_meta
expect_idle "Meta again -> closed"

case_name "the applet's own entry point"
# What a click on the pill does: invokeShortcut VantageOverviewOpen (the applet's openOverview).
shortcut VantageOverviewOpen
expect_showing overview "pill click opens the overview"
reset_state

case_name "meta with Kickoff added to the panel"
plasma_eval 'panels()[0].addWidget("org.kde.plasma.kickoff");' >/dev/null
sleep 2
press_meta
sleep 2
if is_active; then
    echo "# note: with Kickoff added after it, the Vantage Launcher still gets Meta"
    reset_state
    pass "recorded: Vantage keeps Meta"
else
    echo "# note: with Kickoff added after it, Kickoff takes Meta (what breaks Meta on a real desktop)"
    pass "recorded: Kickoff takes Meta; scripts/vantage-doctor.sh flags this setup"
fi
reset_state

case_name "meta recovers after the other launcher is removed"
# Removes every non-Vantage launcher from every panel, as a user does after trying Kickoff.
plasma_eval 'var ps=panels();for(var i=0;i<ps.length;i++){var ws=ps[i].widgets();for(var j=0;j<ws.length;j++){if(ws[j].type!="io.github.vazark.vantage.launcher"&&/kickoff|kicker|simplemenu|launcher/.test(ws[j].type)){ws[j].remove();}}}' >/dev/null
sleep 2
widgets="$(plasma_widgets)"
assert_eq "$(grep -c -E 'org.kde.plasma.(kickoff|kicker|kickerdash|simplemenu)' <<<"$widgets" || true)" 0 "the other launcher is gone"
press_meta
expect_showing overview "Meta -> overview after Kickoff was removed"
press_meta
expect_showing grid "Meta again -> grid"
press_meta
expect_idle "Meta again -> closed"
