# Regression: after the effect was reloaded (or reconfigured) it stopped answering shortcuts.
reset_state

case_name "works after unload and load"
reload_effect
assert_eq "$(effects org.kde.kwin.Effects.isEffectLoaded vantage)" true "loaded again"
shortcut VantageOverviewOpen
expect_showing overview "opens after a reload"
shortcut VantageOverview
expect_idle "closes"

case_name "works after reconfigure"
reconfigure
shortcut VantageGridOpen
expect_showing grid "grid opens after reconfigure"
shortcut VantageGrid
expect_idle "closes"

case_name "reload while open does not wedge it"
shortcut VantageOverviewOpen
expect_showing overview "open"
reload_effect
reset_state
shortcut VantageOverviewOpen
expect_showing overview "opens again after reloading while open"
reset_state
