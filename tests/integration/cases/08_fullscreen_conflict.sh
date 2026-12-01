# KWin runs one full-screen effect at a time and refuses a second one silently. If Vantage remembers
# "open" for a screen that shows nothing, every later Super press is a no-op until something toggles it.
kwin_overview_up() { effects org.kde.kwin.Effects.activeEffects 2>/dev/null | grep -qx overview; }
kwin_overview_gone() { ! kwin_overview_up; }

case_name "Vantage is ignored while KWin's own overview is up"
shortcut "Grid View"
until_true 4 kwin_overview_up || skip "KWin's own overview did not start in this setup"
shortcut VantageOverviewOpen
sleep 1
expect_idle "Vantage did not open over KWin's overview"
shortcut VantageLauncherActivate
sleep 1
expect_idle "the launcher call did not open it either"

case_name "Vantage opens normally once the other effect is gone"
shortcut "Grid View"
until_true 5 kwin_overview_gone || fail "KWin's overview did not close"
shortcut VantageLauncherActivate
expect_active "Super opens Vantage after the conflict (not stuck)"
reset_state
