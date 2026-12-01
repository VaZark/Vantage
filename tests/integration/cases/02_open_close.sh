# Every way to open and close the overview and the application grid.
reset_state

case_name "overview opens and closes"
shortcut VantageOverviewOpen
expect_showing overview "OverviewOpen shows the overview"
shortcut VantageOverview
expect_idle "Overview toggles it closed"

case_name "overview toggle opens from idle"
shortcut VantageOverview
expect_showing overview "Overview toggle opens"
shortcut VantageOverview
expect_idle "and closes"

case_name "open-only shortcut never closes"
shortcut VantageOverviewOpen
expect_showing overview "first OverviewOpen"
shortcut VantageOverviewOpen
expect_showing overview "second OverviewOpen keeps it open"
shortcut VantageOverview
expect_idle "toggle closes"

case_name "grid opens and closes"
shortcut VantageGridOpen
expect_showing grid "GridOpen shows the grid"
shortcut VantageGrid
expect_idle "Grid toggles it closed"

case_name "grid toggle opens from idle"
shortcut VantageGrid
expect_showing grid "Grid toggle opens"
shortcut VantageGrid
expect_idle "and closes"

case_name "grid and overview switch without closing"
shortcut VantageOverviewOpen
expect_showing overview "overview"
shortcut VantageGridOpen
expect_showing grid "GridOpen from the overview"
shortcut VantageOverviewOpen
expect_showing overview "OverviewOpen from the grid goes back"
shortcut VantageOverview
expect_idle "closed"

case_name "reopens repeatedly"
for i in 1 2 3; do
    shortcut VantageOverviewOpen
    until_true 4 is_active && ok=1 || ok=0
    shortcut VantageOverview
    until_true 5 is_idle || ok=0
    ((ok)) && pass "round $i" || fail "round $i"
done
