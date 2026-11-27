# 0025: Settings pages in System Settings

Status: accepted

KWin's generic configuration module (`kcm_kwin4_genericscripted`, the one the bundled scripted effects use) shows `contents/ui/config.ui` of an effect or script package and binds each `kcfg_<Key>` widget to the key of the same name in `contents/config/main.xml`. Both packages now name it in their metadata (`X-KDE-ConfigModule`), and `scripts/gen-config-ui.py` writes the two `config.ui` files from the schemas: one tab per group of `tweaks/groups.json`, a check box, spin box, combo box or line edit per key, the long schema label as tooltip. Settings the KWin script reads are shown on the script's page only (the effect group would not reach the script); lists and internal keys are left out.
Verified: System Settings > Desktop Effects lists the effect with a settings button, and the dialog shows the six tabs with native widgets (Overview tab seen). Not verified: that saved values from the dialog take effect without reloading the effect (it should: the effect is told to reconfigure), the script page, the other tabs. The metadata descriptions were made one-liners that name no other project.
