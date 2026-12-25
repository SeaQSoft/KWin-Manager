#!/usr/bin/env bash
# KWin Manager – KWin script for Plasma 6
#   bash install.sh                     install or update
#   bash install.sh --no-top-maximize   also turn off KDE's "maximize when dragged to the top"
#   bash install.sh --glide-on          also switch KWin Manager Glide on without asking
#   bash install.sh --uninstall         remove
# Without a terminal: System Settings → KWin Scripts → "Install from File…"
# and pick kwinmanager-<version>.kwinscript.
set -euo pipefail

ID="kwinmanager"
OLD_ID="win11snaplayouts"
# earlier ids - the script takes over their settings, layouts and keys itself
PREV_IDS=(ksnapunity kdesnaplayout)
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIR="$HERE/package"
# KWin Manager Glide: the effect that lets windows glide (a second package)
GLIDE_ID="kwinmanager_glide"
GLIDE_DIR="$HERE/glide/$GLIDE_ID"
QDBUS="$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus || true)"

remove_script() { kpackagetool6 --type KWin/Script --remove "$1" >/dev/null 2>&1 || true; }
has_script() { [[ -d "$HOME/.local/share/kwin/scripts/$1" ]]; }
# has the script taken everything over? (its settings file is only read here)
moved_over() {
    local ini="$HOME/.config/$ID.ini"
    grep -q '^migrateVersion=2' "$ini" 2>/dev/null || return 1
    ! grep -q '^movedFrom=.' "$ini" || grep -q '^oldKeysMoved=true' "$ini"
}
reload_kwin() { [[ -n "$QDBUS" ]] && "$QDBUS" org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true; }
effects() { [[ -n "$QDBUS" ]] && "$QDBUS" org.kde.KWin /Effects "org.kde.kwin.Effects.$1" "$2" >/dev/null 2>&1 || true; }
has_effect() { [[ -d "$HOME/.local/share/kwin/effects/$1" ]]; }
# installs or updates Glide; switching it on is your choice (asked, or --glide-on)
install_glide() {
    [[ -d "$GLIDE_DIR" ]] || return 0
    if has_effect "$GLIDE_ID"; then
        kpackagetool6 --type KWin/Effect --upgrade "$GLIDE_DIR" >/dev/null
    else
        kpackagetool6 --type KWin/Effect --install "$GLIDE_DIR" >/dev/null
    fi
    local on="n"
    if [[ " $* " == *" --glide-on "* ]]; then on="y"
    elif [[ -t 0 ]]; then
        read -r -p "Switch on KWin Manager Glide (windows glide and resize smoothly)? [Y/n] " on || on="n"
        [[ -z "$on" ]] && on="y"
    fi
    if [[ "$on" == [yYjJ]* ]]; then
        kwriteconfig6 --file kwinrc --group Plugins --key "${GLIDE_ID}Enabled" true
        effects unloadEffect "$GLIDE_ID"; effects loadEffect "$GLIDE_ID"
        echo "✓ KWin Manager Glide installed and on."
    else
        echo "✓ KWin Manager Glide installed (off). Switch it on in the editor: General → Motion."
    fi
}

# leftovers from the old "Win11 Snap-Layouts" versions
kwriteconfig6 --file kwinrc --group Plugins --key "${OLD_ID}Enabled" false
remove_script "$OLD_ID"
systemctl --user stop win11-snaplayouts-settings.service >/dev/null 2>&1 || true
rm -f "$HOME/.config/systemd/user/win11-snaplayouts-settings.service" \
      "$HOME/.local/bin/win11-snaplayouts-settings" \
      "$HOME/.local/share/applications/win11-snaplayouts-settings.desktop"
kpackagetool6 --type Plasma/Applet --remove org.seaq.win11snaplayouts.settings >/dev/null 2>&1 || true

if [[ "${1:-}" == "--uninstall" ]]; then
    kwriteconfig6 --file kwinrc --group Plugins --key "${ID}Enabled" false
    reload_kwin
    remove_script "$ID"
    kwriteconfig6 --file kwinrc --group Plugins --key "${GLIDE_ID}Enabled" false
    effects unloadEffect "$GLIDE_ID"
    kpackagetool6 --type KWin/Effect --remove "$GLIDE_ID" >/dev/null 2>&1 || true
    for prev in "${PREV_IDS[@]}"; do
        kwriteconfig6 --file kwinrc --group Plugins --key "${prev}Enabled" false
        remove_script "$prev"
    done
    rm -f "$HOME/.local/share/icons/hicolor/scalable/apps/kdesnaplayout.svg"   # left over from 1.6.1
    echo "Removed."
    exit 0
fi

# keep settings and layouts from the oldest name (newer ones are taken over by the script)
if [[ -f "$HOME/.config/win11-snaplayouts.ini" && ! -f "$HOME/.config/kde-snaplayout.ini" ]]; then
    cp "$HOME/.config/win11-snaplayouts.ini" "$HOME/.config/kde-snaplayout.ini"
fi

# clean reinstall: an upgrade sometimes leaves stale files behind
remove_script "$ID"
rm -rf "$HOME/.local/share/kwin/scripts/$ID"
kpackagetool6 --type KWin/Script --install "$DIR"

# KWin caches compiled QML; drop it so the new files are really used
rm -rf "$HOME/.cache/kwin/qmlcache" "$HOME/.cache/kwin_wayland/qmlcache" "$HOME/.cache/kwin_x11/qmlcache" 2>/dev/null || true

if [[ "${1:-}" == "--no-top-maximize" ]]; then
    kwriteconfig6 --file kwinrc --group Windows --key ElectricBorderMaximize false
fi

kwriteconfig6 --file kwinrc --group Plugins --key "${ID}Enabled" false
reload_kwin
sleep 1
kwriteconfig6 --file kwinrc --group Plugins --key "${ID}Enabled" true
reload_kwin

VER="$(grep -o '"Version": *"[^"]*"' "$DIR/metadata.json" | grep -o '[0-9.]*')"
echo "✓ KWin Manager $VER installed."
install_glide "$@"

# The old script goes once the new one has everything. If that takes too long
# (no Plasma session, script not running) it stays, switched off.
for prev in "${PREV_IDS[@]}"; do
    has_script "$prev" || continue
    for _ in {1..30}; do moved_over && break; sleep 1; done
    if moved_over; then
        kwriteconfig6 --file kwinrc --group Plugins --key "${prev}Enabled" false
        remove_script "$prev"
        echo "✓ $prev replaced and removed. Its settings file stays in ~/.config."
    else
        echo "! $prev is not removed yet: its settings and keys are not taken over so far."
        echo "  Log out and back in, then run this script again."
    fi
done
echo "  KWin keeps already loaded script files in memory – after an update log out and back in once."
echo "  Settings: System Settings → KWin Scripts → gear icon next to KWin Manager."
