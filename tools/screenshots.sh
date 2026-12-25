#!/usr/bin/env bash
# Screenshots of the settings editor -> docs/images/screens/<lang>-<light|dark>/
# Needs PySide6. Default settings, as a new user sees them. See tools/screenshots.py.
set -euo pipefail
cd "$(dirname "$0")/.."
shoot() {   # $1 language, $2 light|dark
    local home; home="$(mktemp -d)"
    cp -r tests/fixtures/cfghome "$home/cfg"
    cp -r tests/fixtures/datahome "$home/data"
    rm -f "$home/cfg/kwinmanager.ini"
    LANGUAGE="$1" LC_ALL="$( [[ $1 == de ]] && echo de_DE.UTF-8 || echo C.UTF-8 )" \
        DARK="$( [[ $2 == dark ]] && echo 1 || true )" \
        XDG_CONFIG_HOME="$home/cfg" XDG_DATA_HOME="$home/data" QT_QPA_PLATFORM=offscreen QT_SCALE_FACTOR=1.5 \
        python3 tools/screenshots.py "docs/images/screens/$1-$2" 2>/dev/null
    rm -rf "$home"
}
for lang in en de; do for look in light dark; do shoot "$lang" "$look"; done; done
