"""Window Picker: after a snap the free room offers the other windows. A click
fills the room, a part (half of it) can be chosen by dragging; one window left
fills the rest by itself, two or more are offered again."""
import os, sys
from PySide6.QtCore import QTimer, QEventLoop, QUrl, QRectF
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine

HERE = os.path.dirname(os.path.abspath(__file__))
UI = os.path.join(HERE, "..", "package", "contents", "ui", "main.qml")
CFG = os.environ["XDG_CONFIG_HOME"]
try: os.remove(CFG + "/kwinmanager.ini")
except FileNotFoundError: pass
app = QGuiApplication(sys.argv)
eng = QQmlApplicationEngine()
eng.addImportPath(os.path.join(HERE, "mock"))
eng.load(QUrl.fromLocalFile(UI))
from PySide6.QtQuick import QQuickItem as _QI
boot = eng.rootObjects()[0]; root = boot.findChild(_QI, "kwinmanager") or boot
J = eng.newQObject(root)
ws = eng.singletonInstance("org.kde.kwin", "Workspace")
A, B, C, D = ws.property("testWin"), ws.property("otherWin"), ws.property("thirdWin"), ws.property("fourthWin")
results = []
def check(name, ok, info=""):
    results.append(bool(ok)); print(("PASS " if ok else "FAIL ") + name + ("  " + str(info) if not ok else ""))
def wait(ms):
    loop = QEventLoop(); QTimer.singleShot(ms, loop.quit); loop.exec()
def cfg(k, v): J.property("settings").setProperty(k, v)
def geo(w):
    r = w.property("frameGeometry"); return (round(r.x()), round(r.y()), round(r.width()), round(r.height()))
S = J.property("drag").property("syncTiles")
KT = J.property("tiler").property("kwin")
def cmd(w, action):
    ws.setProperty("activeWindow", w)
    c = J.property("commands"); c.property("runAction").callWithInstance(c, [action]); wait(150)
def root_kids():
    r = ws.property("rootTile").call([eng.newQObject(A.property("output")), 1]) if False else None
    return KT.property("rootOf").callWithInstance(KT, [eng.toScriptValue(A.property("output"))]).property("tiles").toVariant()
def begin(w):
    w.setProperty("resize", True); w.interactiveMoveResizeStarted.emit(); wait(40)
def finish(w):
    w.setProperty("resize", False); w.interactiveMoveResizeFinished.emit(); wait(300)
def reset():
    wait(600)
    J.property("snaps").property("clear").callWithInstance(J.property("snaps"), [])
    for w, g in zip((A, B, C, D), ((400, 300, 800, 500), (100, 100, 600, 400), (1300, 800, 500, 200), (200, 200, 700, 500))):
        w.setProperty("maximized", False); w.setProperty("minimized", False); w.setProperty("closed", False)
        w.setProperty("frameGeometry", QRectF(*g))
    ws.setProperty("stackingOrder", [D, C, B, A]); wait(80)
for k, v in dict(windowGap=0, edgeMargin=0, tileEnabled=False, magnetEnabled=False, swapEnabled=False,
                 pickerEnabled=False, stickyEnabled=True, stickySync=True, stickyShake=False).items(): cfg(k, v)
wait(400)

reset()
cmd(A, "KWinManagerLeft"); cmd(B, "KWinManagerTopRight"); cmd(C, "KWinManagerBottomRight"); wait(500)
begin(A)
check("resize begins: KWin's tiles take over", S.property("busy").toBool())
check("... every snapped window sits in a tile", all(w.property("tile") is not None for w in (A, B, C)))
check("... and keeps its place", geo(A) == (0, 32, 960, 1048) and geo(B) == (960, 32, 960, 524), (geo(A), geo(B)))
t = A.property("tile")
t.property("resizeByPixels").call([200, 2]) if False else None
JT = eng.newQObject(t) if hasattr(t, "metaObject") else None
tile = eng.toScriptValue(A.property("tile"))
ws.setProperty("raised", [])
tile.property("resizeByPixels").callWithInstance(tile, [200, 0x4])     # KWin: the edge moves
A.interactiveMoveResizeStepped.emit(A.property("frameGeometry")); wait(30)
rs = ws.property("raised").toVariant()
check("the growing window comes to the front (covers the slow app's old picture)", len(rs) == 1 and rs[0] is A, rs)
A.interactiveMoveResizeStepped.emit(A.property("frameGeometry")); wait(30)
check("... only once, not on every step", len(ws.property("raised").toVariant()) == 1)
check("KWin moves the neighbours with it (same frame)", geo(A)[2] == 1160 and geo(B)[0] == 1160 and geo(C)[0] == 1160, (geo(A), geo(B), geo(C)))
B.setProperty("frameGeometry", QRectF(1174, 32, 746, 524)); wait(700)   # an app lags behind
check("an app lagging behind while dragging does not switch the tiles off", S.property("busy").toBool() and not KT.property("failed").toBool())
tile.property("resizeByPixels").callWithInstance(tile, [0, 0x4]); wait(30)
finish(A)
check("let go: out of the tiles", not S.property("busy").toBool() and all(w.property("tile") is None for w in (A, B, C)))
check("... the new places stay", geo(A) == (0, 32, 1160, 1048) and geo(B) == (1160, 32, 760, 524) and geo(C) == (1160, 556, 760, 524), (geo(A), geo(B), geo(C)))
rec = J.property("snaps").property("get").callWithInstance(J.property("snaps"), [eng.newQObject(B)]).toVariant()
check("... and count as snapped there", rec and rec["rect"]["x"] == 1160 and rec["rect"]["width"] == 760, rec)
check("... the user's own tile layout is back (no tiles)", not root_kids(), root_kids())

# Esc: everything back
begin(A); tile = eng.toScriptValue(A.property("tile"))
tile.property("resizeByPixels").callWithInstance(tile, [-300, 0x4]); wait(30)
J.property("drag").property("resizer").property("end").callWithInstance(J.property("drag").property("resizer"), [True]); A.setProperty("resize", False); wait(300)
check("Esc: all windows back where they were", geo(A) == (0, 32, 1160, 1048) and geo(B)[0] == 1160, (geo(A), geo(B)))

# not possible: margin differs from half the gap -> the old way
cfg("windowGap", 8); cfg("edgeMargin", 0)
reset(); cmd(A, "KWinManagerLeft"); cmd(B, "KWinManagerRight"); wait(500)
begin(A)
check("outer margin not half the gap: no KWin tiles, old way", not S.property("busy").toBool() and A.property("tile") is None)
finish(A)
cfg("windowGap", 8); cfg("edgeMargin", 4)
reset(); cmd(A, "KWinManagerLeft"); cmd(B, "KWinManagerRight"); wait(500)
begin(A)
check("gap 8 and margin 4: KWin tiles with padding 4", S.property("busy").toBool() and geo(A) == (4, 36, 952, 1040), geo(A))
finish(A)
cfg("windowGap", 0); cfg("edgeMargin", 0)

# switched off -> old way
cfg("stickySync", False)
reset(); cmd(A, "KWinManagerLeft"); cmd(B, "KWinManagerRight"); wait(500)
begin(A)
check("'Fully in sync' off: no KWin tiles", not S.property("busy").toBool())
finish(A); cfg("stickySync", True)

# a window alone: nothing to do
reset(); cmd(A, "KWinManagerLeft"); wait(500)
begin(A)
check("only one snapped window: no tiles", not S.property("busy").toBool())
finish(A)
print("%d/%d checks passed" % (sum(results), len(results)))
