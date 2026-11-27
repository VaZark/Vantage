# 0001: Build on a third-party QML SceneEffect, not a KWin script or fork

Status: accepted

## Context
KWin 6.8.3 compiles its Overview QML into the binary, so it can't be edited. KWin scripts have no rendering surface. A fork is costly to maintain.

## Decision
Ship a `KWin/Effect` package (`effect/`) written in QML, modelled on the Cube effect in `/usr/share/kwin/effects/cube`. Use a KWin script (`script/`) only for behaviour such as the empty-workspace trigger. Escalate to a C++ out-of-tree effect or a KWin patch only if a documented limit is hit.

## Evidence
- `/usr/share/kwin/effects/cube` is a working user-installable QML SceneEffect.
- The skeleton installs to `~/.local/share/kwin/effects/gnomify`; `isEffectLoaded gnomify` returns true and `invokeShortcut GnomifyOverview` raises no errors.

## Not yet verified
- Visual output of the overlay (checked by log only, not on screen).
- Bare Super tap and double-tap handling; this is the likeliest Tier 2 trigger.
