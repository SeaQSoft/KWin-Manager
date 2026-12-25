#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 SeaQ
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Builds the installable packages → dist/kwinmanager-<version>.kwinscript
#                                  dist/kwinmanager-glide-<version>.tar.gz (KWin effect)
set -euo pipefail
cd "$(dirname "$0")"

VERSION=$(python3 -c "import json;print(json.load(open('package/metadata.json'))['KPlugin']['Version'])")
OUT="dist/kwinmanager-${VERSION}.kwinscript"
GLIDE_OUT="dist/kwinmanager-glide-${VERSION}.tar.gz"

# the version is kept in package/metadata.json only
python3 tools/sync_version.py >/dev/null
# regenerate the language files and the .mo files from i18n/*.txt
python3 i18n/build.py >/dev/null

mkdir -p dist
rm -f "$OUT"
find package -name "__pycache__" -type d -prune -exec rm -rf {} +
(cd package && zip -qr "../$OUT" metadata.json contents -x '*.qmlc')
# Glide carries the same version as the script
python3 - "$VERSION" <<'PY'
import json, sys
p = "glide/kwinmanager_glide/metadata.json"
d = json.load(open(p, encoding="utf-8"))
d["KPlugin"]["Version"] = sys.argv[1]
open(p, "w", encoding="utf-8").write(json.dumps(d, indent=4, ensure_ascii=False) + "\n")
PY
rm -f "$GLIDE_OUT"
tar czf "$GLIDE_OUT" -C glide kwinmanager_glide

echo "✔ $OUT"
echo "✔ $GLIDE_OUT"
echo
echo "Install:"
echo "  kpackagetool6 --type KWin/Script --install $OUT    # first time"
echo "  kpackagetool6 --type KWin/Script --upgrade $OUT    # update"
echo "  kpackagetool6 --type KWin/Effect --install $GLIDE_OUT   # Glide, then switch it on in the editor"
echo "Then log out and back in once."
