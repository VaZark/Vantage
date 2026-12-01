# The effect loads cleanly and registers every shortcut.
case_name "effect is loaded"
assert_eq "$(effects org.kde.kwin.Effects.isEffectLoaded vantage)" true "isEffectLoaded"

case_name "starts hidden"
expect_idle "nothing showing after start"

case_name "no QML errors on load"
if grep -i -E 'qml|TypeError|ReferenceError|is not a type|Cannot assign|unavailable' "$KWIN_LOG" | grep -v -i -E 'plasma|portal|dbus'; then
    fail "KWin log has QML errors (above)"
else
    pass "KWin log is clean"
fi

case_name "shortcuts are registered"
names="$(qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.shortcutNames)"
for n in VantageOverview VantageOverviewOpen VantageGrid VantageGridOpen VantageLauncherActivate; do
    assert_contains "$names" "$n" "$n"
done

case_name "script is loaded"
assert_eq "$(qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.isScriptLoaded vantage-script)" true "vantage-script"
