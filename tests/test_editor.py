"""Settings editor checks: opening through the quick menu flag in kwinrc,
every page renders, layout drag & drop, custom color picker, quick-menu
color scheme. Saves screenshots to tests/shots."""
import os, sys, time
from PySide6.QtCore import QTimer, QPoint, QEventLoop, QUrl, Qt, QPointF
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickWindow, QQuickItem
from PySide6.QtTest import QTest

HERE = os.path.dirname(os.path.abspath(__file__))
UI = os.path.join(HERE, "..", "package", "contents", "ui", "main.qml")
MOCK = os.path.join(HERE, "mock")
OUT = os.environ.get("SHOTS", os.path.join(HERE, "shots"))
CFG = os.environ["XDG_CONFIG_HOME"]
os.makedirs(OUT, exist_ok=True)

def write_kwinrc(open_flag, theme=0, extra=""):
    with open(CFG + "/kwinrc", "w") as f:
        f.write("[org.kde.kdecoration2]\nButtonsOnLeft=%s\nButtonsOnRight=%s\n\n"
                % (os.environ.get("BL", "MS"), os.environ.get("BR", "HIAX")))
        f.write("[Script-kwinmanager]\nOpenCounter=%d\nThemeMode=%d\n%s" % (open_flag, theme, extra))

write_kwinrc(0)
try: os.remove(CFG + "/kwinmanager.ini")
except FileNotFoundError: pass

app = QGuiApplication(sys.argv)
if os.environ.get("DARK"):
    from PySide6.QtGui import QPalette, QColor
    pl = QPalette()
    for role, c in [(QPalette.Window, "#202326"), (QPalette.WindowText, "#fcfcfc"), (QPalette.Base, "#141618"),
                    (QPalette.Text, "#fcfcfc"), (QPalette.Button, "#292c30"), (QPalette.ButtonText, "#fcfcfc"),
                    (QPalette.Highlight, "#3daee9"), (QPalette.HighlightedText, "#fcfcfc")]:
        pl.setColor(role, QColor(c))
    app.setPalette(pl)
eng = QQmlApplicationEngine()
eng.addImportPath(MOCK)
eng.warnings.connect(lambda ws: [print("QMLWARN", w.toString()) for w in ws if "kirigami" not in w.toString()])
eng.load(QUrl.fromLocalFile(UI))
boot = eng.rootObjects()[0]; root = boot
from PySide6.QtQuick import QQuickItem as _QI
root = boot.findChild(_QI, "kwinmanager") or boot   # main.qml loads App.qml
J = eng.newQObject(root)
root.setProperty("kwinrcPollMs", 1000)   # tests: look at kwinrc every second

results = []
def check(name, ok, info=""):
    results.append(ok)
    print(("PASS " if ok else "FAIL ") + name + ("  " + str(info) if info else ""))
def wait(ms):
    loop = QEventLoop(); QTimer.singleShot(ms, loop.quit); loop.exec()
def cfg(k): return J.property("settings").property(k).toVariant()

editor = [w for w in root.findChildren(QQuickWindow) if w.title() == "KWin Manager – Settings editor"][0]
print("editor flags:", editor.flags())
wait(300)
check("editor closed at start", not editor.property("visible"))
check("D: the editor page is only built on first opening", not [c for c in editor.contentItem().findChildren(QQuickItem) if c.metaObject().className().startswith("SettingsPage")])

# quick menu button pressed + OK -> OpenSettings flips in kwinrc
write_kwinrc(1)
wait(1300)
check("editor opens after quick-menu OK", editor.property("visible"))
# second click flips back -> opens again after closing
E = J.property("editor"); E.property("closeSettings").callWithInstance(E, []); wait(150)
check("close button hides the editor", not editor.property("visible"))
write_kwinrc(2)
wait(1300)
check("editor opens again on next quick-menu OK", editor.property("visible"))



editor.resize(1200, 860)
wait(200)
pages = root.findChildren(QQuickItem, "pages")[0]
names = [c.property("objectName") for c in pages.childItems()]
# every sidebar entry names a page that exists, and every page has an entry
import re as _re
side = _re.findall(r'\bp: "(\w+)"', open(os.path.join(HERE, "..", "package", "contents", "ui",
                                                  "settings", "PageTools.qml"), encoding="utf-8").read())
check("sidebar entries = pages, by name", sorted(side) == sorted(names) and len(set(names)) == len(names),
      (side, names))
for i, n in enumerate(names):
    pages.setProperty("currentIndex", i)
    wait(250)
    editor.grabWindow().save("%s/editor_%d_%s.png" % (OUT, i, n))
    # and the end of long pages
    page = [c for c in pages.childItems() if c.property("visible")]
    flick = page[0].property("contentItem") if page else None
    if flick is not None and flick.property("contentHeight") and flick.property("contentHeight") > flick.property("height"):
        flick.setProperty("contentY", flick.property("contentHeight") - flick.property("height")); wait(150)
        editor.grabWindow().save("%s/editor_%d_%s_end.png" % (OUT, i, n))
        flick.setProperty("contentY", 0)
check("all pages rendered", all(os.path.exists("%s/editor_%d_%s.png" % (OUT, i, n)) for i, n in enumerate(names)))

# layouts: drag first card onto third
pages.setProperty("currentIndex", names.index("layouts")); wait(300)
model = J.property("layoutModel")
def order():
    return [model.property("get").callWithInstance(model, [i]).property("name").toString() for i in range(model.property("count").toInt())]
before = order()
# card centers: sidebar 241 px, page x 28, grid row starts ~y
sx, sy = 271 + 28 + 110, 44 + 1 + 12 + 70 + 50 + 98
ex = sx + 2 * 290
QTest.mousePress(editor, Qt.LeftButton, Qt.NoModifier, QPoint(sx, sy))
for i in range(1, 26):
    QTest.mouseMove(editor, QPoint(int(sx + (ex - sx) * i / 25), sy), 12)
editor.grabWindow().save(OUT + "/editor_drag.png")
QTest.mouseRelease(editor, Qt.LeftButton, Qt.NoModifier, QPoint(ex, sy))
wait(300)
after = order()
check("drag & drop reorders layouts", after != before and after[2] == before[0], (before[:4], after[:4]))
saved = cfg("layoutsJson")
check("new order saved", isinstance(saved, str) and saved.find(before[0]) > saved.find(before[1]), "")

# appearance: open rainbow picker and pick a color
pages.setProperty("currentIndex", names.index("snapbar")); wait(300)
J.property("settings").setProperty("useSystemAccent", False)
wait(150)
editor.grabWindow().save(OUT + "/editor_accent.png")

# rainbow circle -> picker -> pick a color in the square
def centre(item):
    p = item.mapToScene(item.boundingRect().center()); return QPoint(int(p.x()), int(p.y()))
rb = root.findChildren(QQuickItem, "rainbowSwatch")[0]
QTest.mouseClick(editor, Qt.LeftButton, Qt.NoModifier, centre(rb)); wait(200)
cp = root.findChildren(QQuickItem, "colorPicker")[0]
cp0 = cp.mapToScene(cp.boundingRect().topLeft())
editor.grabWindow().save(OUT + "/editor_picker_open.png")
before = cfg("customAccent")
QTest.mousePress(editor, Qt.LeftButton, Qt.NoModifier, QPoint(int(cp0.x()) + 60, int(cp0.y()) + 60))
QTest.mouseMove(editor, QPoint(int(cp0.x()) + 110, int(cp0.y()) + 40), 20)
QTest.mouseRelease(editor, Qt.LeftButton, Qt.NoModifier, QPoint(int(cp0.x()) + 110, int(cp0.y()) + 40)); wait(200)
after = cfg("customAccent")
check("custom color picked from the square", after != before and after.startswith("#") and len(after) == 7, (before, after))
editor.grabWindow().save(OUT + "/editor_picker_used.png")

# dropdown lists: drawn in the window right below the box (no Qt popup)
root.findChildren(QQuickItem, "snapbarAdvanced")[0].setProperty("open", True); wait(300)
box = [c for c in root.findChildren(QQuickItem) if c.metaObject().className().startswith("SafeCombo") and c.isVisible()][0]
BJ = eng.newQObject(box)
BJ.property("openList").callWithInstance(BJ, []); wait(150)
lst = BJ.property("dropList")
bp = box.mapToScene(box.boundingRect().bottomLeft())
panel = [c for c in box.window().contentItem().findChildren(QQuickItem) if c.metaObject().className().startswith("QQuickRectangle") and (abs(c.mapToScene(c.boundingRect().topLeft()).y() - bp.y() - 2) < 1.5 or abs(c.mapToScene(c.boundingRect().bottomLeft()).y() - box.mapToScene(box.boundingRect().topLeft()).y() + 2) < 1.5) and abs(c.width() - box.width()) < 0.5]
check("dropdown: list opens right below (or above) the box, as wide as the box", not lst.isNull() and len(panel) >= 1, (lst.isNull(), len(panel)))
before = J.property("settings").property("easingStyle").toInt()
BJ.property("choose").callWithInstance(BJ, [2]); wait(100)
check("dropdown: choosing sets the value and closes the list", J.property("settings").property("easingStyle").toInt() == 2 and BJ.property("dropList").isNull())
J.property("settings").setProperty("easingStyle", before)
# Q10.1: the app picker (automatic tiling) opens its list
pick = root.findChildren(QQuickItem, "floatAppPick")
if pick:
    PJ = eng.newQObject(pick[0])
    PJ.property("openList").callWithInstance(PJ, []); wait(150)
    check("app picker: the list of open apps opens", not PJ.property("dropList").isNull() and
          PJ.property("count").toInt() > 0, PJ.property("count").toInt())
    PJ.property("closeList").callWithInstance(PJ, []); wait(50)
else:
    check("app picker: found", False)
# ---- the new menu: search, jump, reset with Undo, feature switch, tabs
sp = [c for c in root.findChildren(QQuickItem) if c.metaObject().className().startswith("SettingsPage")][0]
SP = eng.newQObject(sp)
def spc(name, *a): return SP.property(name).callWithInstance(SP, list(a))
res = spc("search", "corner radius").toVariant()
check("search: a setting deep in Advanced is found", res and res[0]["text"] == "Corner radius" and res[0]["page"] == "snapbar", [r["text"] for r in (res or [])][:3])
res = spc("search", "Ctrl+Alt+Left")
check("search: a shortcut is found by its keys", any(r["page"] == "shortcuts" for r in res.toVariant()))
res = spc("search", "edge delay")
spc("jump", res.property(0)); wait(400)
cur = [c for c in pages.childItems() if c.property("visible")][0]
check("jump: the page opens", cur.property("objectName") == "edges", cur.property("objectName"))
adv = [c for c in cur.findChildren(QQuickItem) if c.property("isAdvanced")]
check("jump: the folded Advanced part opens", adv and adv[0].property("open") is True)
row = [c for c in cur.findChildren(QQuickItem) if c.property("isSettingRow") and c.property("text") == "Edge delay"][0]
check("jump: the row lights up", row.property("flashing") is True)
# reset one setting, then Undo
S = J.property("settings"); S.setProperty("edgeDelay", 300); wait(50)
check("reset button shows while the value differs", row.property("changed") is True)
spc("resetOne", "edgeDelay", "Edge delay"); wait(50)
check("reset: back to the default", S.property("edgeDelay").toInt() == 60)
toast = root.findChildren(QQuickItem, "toast")[0]
check("reset: a message with Undo shows", toast.property("visible") is True)
TJ = eng.newQObject(toast); TJ.property("undo").call([]); wait(50)
check("Undo: the old value is back", S.property("edgeDelay").toInt() == 300)
spc("restoreKeys", eng.toScriptValue(["edgeDelay", "edgeSmart"])); wait(50)
check("Restore Defaults: the page's settings are back", S.property("edgeDelay").toInt() == 60)
# feature switch in the header and the note under it
S.setProperty("edgeEnabled", False); wait(100)
banner = [c for c in cur.findChildren(QQuickItem, "featureBanner")][0]
check("feature off: the note shows", banner.property("visible") is True)
S.setProperty("edgeEnabled", True); wait(100)
check("feature on: the note goes", banner.property("visible") is False)
check("sidebar: Tiling is 'paused' in Snapping mode", spc("pageStatus", "tiling").toString() == "paused")
# a shortcut on another tab: its tab opens
res = [r for r in spc("search", "next tiling layout").toVariant() if r["page"] == "shortcuts"]
spc("jump", spc("search", "next tiling layout").property(0)); wait(500)
kp = [c for c in pages.childItems() if c.property("objectName") == "shortcuts"][0]
check("jump to a shortcut: its tab is shown", kp.property("tab") == 2, kp.property("tab"))
# typing: the window gets no keys from KWin, a popup over the field does
sf = root.findChildren(QQuickItem, "searchField")[0]
sb = sf.parentItem().parentItem()
SB = eng.newQObject(sb); SB.property("focusSearch").callWithInstance(SB, []); wait(150)
pops = [w for w in root.findChildren(QQuickWindow) if w.flags() & Qt.Popup and w.isVisible() and w.findChild(QQuickItem, "entryField")]
check("search: a click opens the typing popup over the field", len(pops) == 1, len(pops))
if pops:
    ef = pops[0].findChild(QQuickItem, "entryField")
    p0 = ef.mapToGlobal(QPointF(0, 0)); p1 = sf.mapToGlobal(QPointF(0, 0))
    check("... exactly over the search field", abs(p0.x() - p1.x()) < 2 and abs(p0.y() - p1.y()) < 2, (p0, p1))
    for ch in "corner": QTest.keyClick(pops[0], ch)
    wait(150)
    check("... what is typed searches", sf.property("text") == "corner" and len(SB.property("results").toVariant()) > 0, sf.property("text"))
    QTest.keyClick(pops[0], Qt.Key_Escape); wait(150)
    check("... Esc clears and closes", sf.property("text") == "" and not pops[0].isVisible())
# "Install Glide" (General page): only with a store number and while Glide is missing
pages.setProperty("currentIndex", names.index("general")); wait(300)
gl = J.property("tiling").property("motion").toQObject()
def shown(text):
    return [c for c in root.findChildren(QQuickItem) if c.property("text") == text and
            c.inherits("QQuickAbstractButton") and c.isVisible()]
gl.setProperty("storeId", ""); wait(100)
check("Install Glide: hidden without a store number", not shown("Install Glide"))
gl.setProperty("storeId", "1234567"); wait(100)
check("Install Glide: shown while Glide is missing", len(shown("Install Glide")) == 1)
WSJ = eng.newQObject(eng.singletonInstance("org.kde.kwin", "Workspace"))
known = eng.newObject(); known.setProperty("maximize", True); known.setProperty("kwinmanager_glide", True)
WSJ.setProperty("effectsKnown", known); wait(2300)
check("Glide installed while the page is open: seen, Enable Effect offered",
      not shown("Install Glide") and len(shown("Enable Effect")) == 1)
print("\n%d/%d checks passed" % (sum(results), len(results)))
app.quit()
