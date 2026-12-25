#!/usr/bin/env bash
# Runs all tests against a fake KWin (tests/mock) in an offscreen Qt window.
# Needs: python3 + PySide6 (pip install PySide6).
# Usage: bash tests/run.sh            -> all tests
#        bash tests/run.sh test_new    -> one test
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cp -r "$HERE/fixtures/cfghome" "$TMP/cfg"
cp -r "$HERE/fixtures/datahome" "$TMP/data"
export XDG_CONFIG_HOME="$TMP/cfg" XDG_DATA_HOME="$TMP/data" QT_QPA_PLATFORM=offscreen
export QML_IMPORT_PATH="$HERE/mock" SHOTS="$TMP/shots"
mkdir -p "$SHOTS"
tests=("$@"); [ ${#tests[@]} -eq 0 ] && tests=(test_logic test_units test_lang test_features test_snap test_new test_kwintiles test_editor test_migrate test_sim test_behaviour test_known test_install test_glide test_glide_effect test_picker test_sync)
fail=0; total=0; passed=0
for t in "${tests[@]}"; do
    out="$(timeout 300 python3 "$HERE/$t.py" 2>&1)"
    line="$(grep -E '^[0-9]+/[0-9]+ checks passed' <<<"$out" | tail -1)"
    echo "$out" | grep -E '^(FAIL|OPEN)' || true
    if [ -z "$line" ]; then echo "$t: CRASHED"; echo "$out" | tail -5; fail=1; continue; fi
    echo "$t: $line"
    p=${line%%/*}; rest=${line#*/}; n=${rest%% *}
    passed=$((passed + p)); total=$((total + n)); [ "$p" -eq "$n" ] || fail=1
done
echo "== $passed/$total checks passed"

# code rules, layers, references and translations (see tools/ and i18n/).
# The exit code of the check itself counts, not the one of `tail`.
tool() {
    local out
    if out="$(python3 "$@" 2>&1)"; then tail -1 <<<"$out"; else tail -15 <<<"$out"; fail=1; fi
}
tool "$HERE/../tools/check_rules.py" --strict
tool "$HERE/../tools/check_refs.py"
tool "$HERE/../tools/check_layers.py" --strict
tool "$HERE/../i18n/check.py"
[ "$fail" -eq 0 ] && echo "== all fine" || echo "== FAILED"
exit $fail
