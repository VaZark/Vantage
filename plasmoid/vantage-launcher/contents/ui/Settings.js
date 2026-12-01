// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library

// The settings code lives in the repository, which the installed applet is a symlink into
// (scripts/install.sh --install-plasmoid), so the helper is found by following that link.
const helper = '"$(readlink -f "${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids/io.github.vazark.vantage.launcher")/../../'

function quote(text) {
    return "'" + String(text).replace(/'/g, "'\\''") + "'";
}

function config(args) {
    return "python3 " + helper + 'settings/vantage_config.py" ' + args.map(quote).join(" ");
}

function script(name, args) {
    return helper + 'scripts/' + name + '" ' + args.map(quote).join(" ");
}
