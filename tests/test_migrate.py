"""Moving over from the old names: settings, all keys, old script off.

  python3 test_migrate.py                 every case, each in its own process
  python3 test_migrate.py <case>          one case"""
import os, subprocess, sys

CASES = ("ksnapunity", "kdesnaplayout", "both", "fresh", "resume")
if len(sys.argv) < 2:
    passed = total = 0
    for case in CASES:
        out = subprocess.run([sys.executable, os.path.abspath(__file__), case],
                             capture_output=True, text=True, encoding="utf-8")
        for line in out.stdout.split("\n"):
            if line.startswith(("PASS", "FAIL")):
                print(line[:5] + case + ": " + line[5:])
        last = [l for l in out.stdout.split("\n") if "/" in l and l.endswith("checks passed")]
        if not last:
            print("FAIL " + case + ": crashed", out.stdout[-500:], out.stderr[-1500:])
            total += 1
            continue
        p, t = last[-1].split(" ")[0].split("/")
        passed += int(p); total += int(t)
    print("%d/%d checks passed" % (passed, total))
    sys.exit(0 if passed == total else 1)

CASE = sys.argv[1]
from PySide6.QtCore import QTimer, QEventLoop, QUrl
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickItem, QQuickWindow
from kwinsim import workspace_first

HERE = os.path.dirname(os.path.abspath(__file__))
CFG = os.environ["XDG_CONFIG_HOME"]
CTRL_ALT = 0x04000000 | 0x08000000
LEFT = 0x01000012
key = lambda ch: CTRL_ALT | ord(ch)

for f in ("kwinmanager.ini", "ksnapunity.ini", "kde-snaplayout.ini"):
    if os.path.exists(CFG + "/" + f): os.remove(CFG + "/" + f)
rc = CFG + "/kwinrc"
before = open(rc).read() if os.path.exists(rc) else ""
base = before.split("\n[Plugins]")[0]
plugins = {"ksnapunity": "ksnapunityEnabled=true\n", "resume": "",
           "kdesnaplayout": "kdesnaplayoutEnabled=true\n", "fresh": "",
           "both": "ksnapunityEnabled=true\nkdesnaplayoutEnabled=true\n"}[CASE]
open(rc, "w").write(base + "\n[Plugins]\n" + plugins)
LAYOUT = '[{\\"uid\\":\\"lown\\",\\"name\\":\\"Mine\\",\\"shown\\":true,\\"tree\\":\\"{}\\"}]'
if CASE in ("ksnapunity", "both"):
    open(CFG + "/ksnapunity.ini", "w").write(
        "[%General]\nsnapEnabled=false\nwindowGap=12\ntileLayout=columns\nlastQuick=old\n"
        "keysVersion=2\ntuneVersion=4\nmigrateVersion=2\noldKeysMoved=true\nlayoutsJson=\"" + LAYOUT + "\"\n")
if CASE in ("kdesnaplayout", "both"):
    open(CFG + "/kde-snaplayout.ini", "w").write(
        "[%General]\nsnapEnabled=false\nwindowGap=7\nkeysVersion=2\n")

app = QGuiApplication(sys.argv)
eng = QQmlApplicationEngine()
eng.addImportPath(os.path.join(HERE, "mock"))
errs = []
eng.warnings.connect(lambda ws: [errs.append(w.toString()) for w in ws])

results = []
def check(name, ok, info=""):
    results.append(bool(ok))
    print(("PASS " if ok else "FAIL ") + name + ("  " + str(info) if info != "" and not ok else ""))
def wait(ms):
    loop = QEventLoop(); QTimer.singleShot(ms, loop.quit); loop.exec()

# the old keys have to be there before the script starts
ws = workspace_first(eng)
def js(v): return v.toVariant() if hasattr(v, "toVariant") else v
def table(): return dict(js(ws.property("shortcutTable")))
def codes(action): return sorted(int(c) for c in (table().get("kwin/" + action) or []))
OLD = "KDESnapLayout" if CASE == "kdesnaplayout" else "KSnapUnity"
NAMES = """Left Right Top Bottom TopLeft TopRight BottomLeft BottomRight ThirdLeft ThirdCenter
ThirdRight TwoThirdsLeft TwoThirdsRight Maximize Center Restore Toggle ToggleEdges ToggleMagnet Demo
ModeSwitch SwapLeft SwapRight SwapUp SwapDown TileToggle TileCycle TileMain TileFloat TileGrow
TileShrink TileMoreMain TileLessMain TileForward TileBack""".split()
t = table()
if CASE != "fresh":
    for n in NAMES: t["kwin/" + OLD + n] = []
    t["kwin/" + OLD + "ModeSwitch"] = [key("Q"), key("5")]      # two keys on one action
    t["kwin/" + OLD + "Left"] = [CTRL_ALT | LEFT]               # still the default
    t["kwin/" + OLD + "TileCycle"] = [key("F")]                 # a stranger has it, too
    t["kwin/" + OLD + "Center"] = []                            # taken away on purpose
if CASE == "resume":
    # KWin ended in the middle: the keys are written down, "Left" is cleared already
    t["kwin/" + OLD + "Left"] = []
    open(CFG + "/kwinmanager.ini", "w").write(
        "[%General]\nmigrateVersion=2\nmovedFrom=ksnapunity\nkeysVersion=2\ntuneVersion=4\n"
        'oldKeys="{\\"KWinManagerLeft\\":[' + str(CTRL_ALT | LEFT) + ']}"\n')
stranger = list(t["plasmashell/Show Calendar"])
ws.setProperty("shortcutTable", t)
if CASE == "kdesnaplayout": ws.setProperty("refuseKeyFor", "kwin/KWinManagerModeSwitch")

eng.load(QUrl.fromLocalFile(os.path.join(HERE, "..", "package", "contents", "ui", "main.qml")))
boot = eng.rootObjects()[0]          # keep it: the engine would drop it
root = boot.findChild(QQuickItem, "kwinmanager")
J = eng.newQObject(root)
S = J.property("settings")
def cfg(k): return S.property(k).toVariant()
wait(300)
log = lambda: js(ws.property("otherLog"))
stopped = lambda p: any("unloadScript" in o and '"' + p + '"' in o for o in log())
off = lambda p: any("evaluateScript" in o and p + "Enabled" in o for o in log())

if CASE == "fresh":
    check("nothing to take over", cfg("movedFrom") == "" and cfg("movedNotice") is False)
    check("kwinrc and KWin left alone", not any("snap" in o.lower() and "unload" in o for o in log())
          and not off("ksnapunity"), log())
elif CASE != "resume":
    check("settings taken over", cfg("snapEnabled") is False
          and cfg("windowGap") == (7 if CASE == "kdesnaplayout" else 12), cfg("windowGap"))
    check("newest old script counts", cfg("movedFrom") ==
          ("kdesnaplayout" if CASE == "kdesnaplayout" else "ksnapunity"), cfg("movedFrom"))
    if CASE != "kdesnaplayout":
        check("own layouts taken over", '"lown"' in cfg("layoutsJson"), cfg("layoutsJson"))
        check("tiling layout taken over", cfg("tileLayout") == "columns")
    check("own bookkeeping not taken over", cfg("lastQuick") != "old")
    check("the editor will tell about it", cfg("movedNotice") is True)
    for p in ("ksnapunity", "kdesnaplayout"):
        if p + "Enabled" in plugins:
            check(p + " stopped right away", stopped(p), log())
            check(p + " off in kwinrc", off(p), log())
            check(p + ": old settings file kept", os.path.exists(
                CFG + ("/ksnapunity.ini" if p == "ksnapunity" else "/kde-snaplayout.ini")))
wait(4200)
quick = [o for o in log() if "Script-kwinmanager" in o]
if CASE not in ("fresh", "resume"):
    check("quick menu shows the old values", quick and 'SnapEnabled\\", \\"false' in quick[-1], quick[-1:])
check("a stranger keeps its key", table()["plasmashell/Show Calendar"] == stranger)

if CASE in ("ksnapunity", "both"):
    check("both keys of an action moved", codes("KWinManagerModeSwitch") == sorted([key("Q"), key("5")]),
          codes("KWinManagerModeSwitch"))
    check("quick menu shows the moved key", quick and "Ctrl+Alt+Q" in quick[-1], quick[-1:])
    check("default key moved", codes("KWinManagerLeft") == [CTRL_ALT | LEFT], codes("KWinManagerLeft"))
    check("a key taken away stays away", codes("KWinManagerCenter") == [], codes("KWinManagerCenter"))
    check("a stranger's key is not taken", codes("KWinManagerTileCycle") == [], codes("KWinManagerTileCycle"))
if CASE == "kdesnaplayout":
    check("refused: the old action has its keys back", codes(OLD + "ModeSwitch") == sorted([key("Q"), key("5")]),
          codes(OLD + "ModeSwitch"))
    check("refused: not marked done", cfg("oldKeysMoved") is False)
    check("refused: only that one is left", list(__import__("json").loads(cfg("oldKeys"))) ==
          ["KWinManagerModeSwitch"], cfg("oldKeys"))
    # the user picks another key for a moved action; the next try must not undo it
    t = table(); t["kwin/KWinManagerLeft"] = [key("8")]; ws.setProperty("shortcutTable", t)
    ws.setProperty("refuseKeyFor", "")
    km = J.property("keyMigration")
    km.property("moveKeys").callWithInstance(km, [eng.evaluate("(function () {})")])
    wait(1500)
    check("next start: both keys moved", codes("KWinManagerModeSwitch") == sorted([key("Q"), key("5")]),
          codes("KWinManagerModeSwitch"))
    check("next start: a key chosen since then stays", codes("KWinManagerLeft") == [key("8")])
    check("an action the old script did not have keeps its default",
          codes("KWinManagerRight") == [CTRL_ALT | 0x01000014], codes("KWinManagerRight"))
if CASE == "resume":
    check("goes on from what was written down", codes("KWinManagerLeft") == [CTRL_ALT | LEFT],
          codes("KWinManagerLeft"))
if CASE != "fresh":
    check("done", cfg("oldKeysMoved") is True and cfg("oldKeys") == "", cfg("oldKeys"))
if CASE not in ("fresh", "resume"):
    left = [k for k in table() if k.startswith("kwin/" + OLD)]
    check("old actions gone", not left, left)

    # the note in the editor: there on the first opening, gone after closing
    e = J.property("editor")
    e.property("openSettings").callWithInstance(e, []); wait(700)
    old_name = "KDE Snap Layout" if CASE == "kdesnaplayout" else "KSnapUnity"
    def texts(item):
        if not item.isVisible(): return
        if item.property("text"): yield str(item.property("text"))
        for c in item.childItems(): yield from texts(c)
    notes = [t for w in root.findChildren(QQuickWindow) if w.isVisible()
             for t in texts(w.contentItem()) if old_name in t]
    check("note names the old script", notes, "no note")
    e.property("closeSettings").callWithInstance(e, []); wait(100)
    check("note shown once", cfg("movedNotice") is False)
    e.property("openSettings").callWithInstance(e, []); wait(300)
    check("not there the second time", not [t for w in root.findChildren(QQuickWindow) if w.isVisible()
          for t in texts(w.contentItem()) if old_name in t])
    e.property("closeSettings").callWithInstance(e, []); wait(100)
bad = [e for e in errs if "kirigami" not in e.lower() and "ksvg" not in e.lower()]
check("no QML warnings", not bad, bad[:3])
open(rc, "w").write(before)
for f in ("ksnapunity.ini", "kde-snaplayout.ini"):
    if os.path.exists(CFG + "/" + f): os.remove(CFG + "/" + f)
print("%d/%d checks passed" % (sum(results), len(results)))
sys.stdout.flush(); os._exit(0 if all(results) else 1)
