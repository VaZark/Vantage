# Native launcher experiment

Install the effect as usual, then run:

```sh
scripts/install.sh --disable-super
scripts/install.sh
scripts/install.sh --install-launcher
```

Disable OverviewUseSuper in Vantage settings if enabled. Reload the effect so the new shortcut handler is registered. Replace Kickoff with Vantage Launcher using Show Alternatives (or add it manually). Keep the original launcher available for rollback.

Test panel click, bare Super from the desktop, a second Super in overview, a third in the grid, Escape, and Super+Space if manually assigned to Activate Vantage Launcher. The existing Super action settings determine the transitions. Check whether activation reaches Plasma while the KWin effect grabs keyboard input. If not, investigate handling Meta release inside the effect without double dispatch. No internal key handling is added in this experiment.

Rollback: switch back to Kickoff, remove the experimental widget, and return to the original branch. The legacy takeover remains available but is not required by the new launcher.

This experiment has not been runtime-tested.
