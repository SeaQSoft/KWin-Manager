"""Drives package/contents/ui/main.qml against mocked KWin modules and checks
the snap bar behaviour step by step. Prints PASS/FAIL lines."""
import os, sys, json
from PySide6.QtCore import QTimer, QPoint, QPointF, QRectF, QEventLoop, QElapsedTimer, QUrl
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine

HERE = os.path.dirname(os.path.abspath(__file__))
UI = os.path.join(HERE, "..", "package", "contents", "ui", "main.qml")
MOCK = os.path.join(HERE, "mock")
OUT = os.environ.get("SHOTS", os.path.join(HERE, "shots"))
os.makedirs(OUT, exist_ok=True)

app = QGuiApplication(sys.argv)
eng = QQmlApplicationEngine()
eng.addImportPath(MOCK)
eng.warnings.connect(lambda ws: [print("QMLWARN", w.toString()) for w in ws])
eng.load(QUrl.fromLocalFile(UI))
if not eng.rootObjects():
    print("FAIL load"); sys.exit(1)
boot = eng.rootObjects()[0]; root = boot
from PySide6.QtQuick import QQuickItem as _QI
root = boot.findChild(_QI, "kwinmanager") or boot   # main.qml loads App.qml
J = eng.newQObject(root)
root.setProperty("kwinrcPollMs", 1000)   # tests: look at kwinrc every second
def part_call(part, name, *args):
    o = J.property(part)
    return o.property(name).callWithInstance(o, list(args))
ws = eng.singletonInstance("org.kde.kwin", "Workspace")
win = ws.property("testWin")

results = []
def check(name, ok, info=""):
    results.append((name, ok))
    print(("PASS " if ok else "FAIL ") + name + ("  " + str(info) if info else ""))

def wait(ms):
    loop = QEventLoop(); QTimer.singleShot(ms, loop.quit); loop.exec()

def find(obj_name):
    for o in [root] + root.findChildren(object):
        if o.objectName() == obj_name: return o
    return None

def cursor(x, y):
    ws.setProperty("cursorPos", QPoint(x, y))
    win.interactiveMoveResizeStepped.emit(win.property("frameGeometry"))

JSROOT = None
def cfg(k, v=None):
    global JSROOT
    if JSROOT is None: JSROOT = eng.newQObject(root)
    s = JSROOT.property("settings")
    if v is None: return s.property(k).toVariant()
    s.setProperty(k, v)

PARTS = ("bar", "edges", "swap", "magnet", "quick", "editor", "adapter", "layouts", "kde", "deco", "drag", "commands")
def prop(k):
    v = root.property(k)
    if v is not None:
        return v
    for p in PARTS:
        part = J.property(p)
        if part.isUndefined() or part.isNull():
            continue
        jv = part.property(k)
        if not jv.isUndefined():
            return jv.toVariant()
    return None

from PySide6.QtQuick import QQuickWindow, QQuickItem
overlay = None
for w in root.findChildren(QQuickWindow):
    if w.title() == "KWin Manager": overlay = w
print("overlay:", overlay)

bar = None
def get_bar():
    global bar
    if bar is None:
        for o in root.findChildren(QQuickItem, "snapBar"):
            bar = o
    return bar

def sample(ms, every=20):
    out = []
    t = QElapsedTimer(); t.start()
    while t.elapsed() < ms:
        b = get_bar()
        out.append((t.elapsed(), prop("barState"), round(b.property("y"), 1), round(b.property("opacity"), 2), b.property("width")))
        wait(every)
    return out

wait(300)
cfg("layoutsJson", "")  # fresh defaults
part_call("layouts", "loadLayouts")

from PySide6.QtCore import Qt
if os.environ.get("NOPOPUP"):
    overlay.setFlags(overlay.flags() & ~Qt.Popup)
# ---------------------------------------------------------------- 1. start drag
win.setProperty("move", True)
ws.setProperty("cursorPos", QPoint(960, 500))
win.interactiveMoveResizeStarted.emit()
wait(50)
check("overlay visible when drag starts", overlay.property("visible"))
check("bar hidden at start", prop("barState") == 0)

# move up into handle zone (peek distance 140 from area top at y=32)
cursor(960, 150)
wait(60)
check("handle shown inside peek distance", prop("barState") == 1, prop("barState"))
tl = sample(300)
check("handle slid down to slide distance", abs(tl[-1][2] - (0 + 12)) < 2 or abs(tl[-1][2] - (32 + 12)) < 2, tl[-1])

# reach trigger distance -> open after showDelay
cursor(960, 40)
tl = sample(400)
check("bar opens at top edge", prop("barState") == 2, prop("barState"))
widths = [t[4] for t in tl]
check("bar width animates (expands)", len(set(widths)) > 3, widths[:8])

shown_y = get_bar().property("y")
check("bar sits below the top panel + slide distance", abs(shown_y - (32 + 12)) < 1.5, shown_y)
overlay.contentItem().grabToImage if False else None
img = overlay.grabWindow() if hasattr(overlay, "grabWindow") else None
if img: img.copy(560, 0, 800, 220).save(OUT + "/1_open.png")

# hover over layout 0 zone 1 (right half of "Halves")
b = get_bar()
bx = b.property("x"); by = b.property("y")
pad = 12; tw = 72
th = round(tw * 1080 / 1920)
zx = int(bx + pad + tw * 0.75); zy = int(by + pad + th / 2)
cursor(zx, zy)
wait(80)
check("hover finds layout 0 / zone 1", (prop("hoverLayout"), prop("hoverZone")) == (0, 1), (prop("hoverLayout"), prop("hoverZone"), zx, zy))
check("target preview visible", prop("previewVisible"))
if img is not None:
    overlay.grabWindow().save(OUT + "/2_hover_full.png")

# drop
win.setProperty("move", False)
win.interactiveMoveResizeFinished.emit()
wait(100)
g = win.property("frameGeometry")
check("window snapped to right half", (round(g.x()), round(g.y()), round(g.width()), round(g.height())) == (960, 32, 960, 1048), g)
tl = sample(400)
check("bar slides away after drop", prop("barState") == 0 and tl[-1][2] < -20, tl[-1])
wait(200)
check("overlay hidden after slide out", not overlay.property("visible"))

# ------------------------------------------------- 2. drag out restores size
ws.setProperty("cursorPos", QPoint(1440, 50))
win.setProperty("move", True)
win.interactiveMoveResizeStarted.emit()
g = win.property("frameGeometry")
check("dragging out restores 800x500", (round(g.width()), round(g.height())) == (800, 500), g)
cursor(1440, 600)
win.setProperty("move", False)
win.interactiveMoveResizeFinished.emit()
g2 = win.property("frameGeometry")
check("no snap when dropped outside the bar", (round(g2.width()), round(g2.height())) == (800, 500), g2)
wait(400)

# ---------------------------------------------- 3. leaving the bar hides it
win.setProperty("move", True); ws.setProperty("cursorPos", QPoint(960, 500))
win.interactiveMoveResizeStarted.emit(); wait(30)
cursor(960, 40); wait(350)
check("open again", prop("barState") == 2)
cursor(960, 700)
tl = sample(cfg("hideDelay") + cfg("slideOutDuration") + 120)
check("bar hides after leaving the tolerance zone", prop("barState") == 0, tl[-1])
first_hide = next((t for t in tl if t[1] == 0), None)
check("hide waits for hideDelay", first_hide is not None and first_hide[0] >= cfg("hideDelay") - 30, first_hide)
win.setProperty("move", False); win.interactiveMoveResizeFinished.emit(); wait(300)

# ------------------------------------- 4. curves and durations really differ
def run_open(style, dur_in=400, dur_out=300):
    cfg("easingStyle", style); cfg("slideInDuration", dur_in); cfg("slideOutDuration", dur_out)
    cfg("twoStage", False)
    win.setProperty("move", True); ws.setProperty("cursorPos", QPoint(960, 500))
    win.interactiveMoveResizeStarted.emit(); wait(30)
    cursor(960, 30)
    tin = sample(dur_in + 150, 10)
    cursor(960, 800)
    tout = sample(cfg("hideDelay") + dur_out + 150, 10)
    win.setProperty("move", False); win.interactiveMoveResizeFinished.emit(); wait(250)
    return tin, tout

def y_at(tl, frac, dur, start_state_from):
    # time since the y value started moving
    moving = [t for t in tl if t[2] != tl[0][2]]
    if not moving: return None
    t0 = moving[0][0]
    target = t0 + dur * frac
    best = min(tl, key=lambda t: abs(t[0] - target))
    return best[2]

profiles = {}
for style, name in enumerate(["smooth", "quick", "bouncy", "dynamic", "soft", "linear"]):
    tin, tout = run_open(style)
    hid, shown = -tin[0][2] if tin[0][2] < 0 else 0, 44
    mid_in = y_at(tin, 0.35, 400, 0)
    mid_out = y_at(tout, 0.5, 300, 2)
    peak = max(t[2] for t in tin)
    profiles[name] = (mid_in, mid_out, peak)
print("curve profile (y at 35% of slide-in, y at 50% of slide-out, max y):")
for k, v in profiles.items(): print("   ", k, v)
check("curves give different motion", len(set(round(v[0] or 0) for v in profiles.values())) >= 4, profiles)
check("bouncy curve overshoots", profiles["bouncy"][2] > 44.5, profiles["bouncy"])
check("linear is not overshooting", profiles["linear"][2] <= 44.5, profiles["linear"])

# slide-in uses slideInDuration, slide-out uses slideOutDuration
cfg("easingStyle", 5)
tin, tout = run_open(5, dur_in=600, dur_out=200)
mv_in = [t for t in tin if -100 < t[2] < 43.5]
dur_in_meas = (mv_in[-1][0] - mv_in[0][0]) if mv_in else 0
hide_rows = [t for t in tout if t[1] == 0]
mv_out = [t for t in hide_rows if -94 < t[2] < 43.5]
dur_out_meas = (mv_out[-1][0] - mv_out[0][0]) if len(mv_out) > 1 else 0
check("slide-in takes ~600 ms", 450 < dur_in_meas < 700, dur_in_meas)
check("slide-out takes ~200 ms", 100 < dur_out_meas < 280, dur_out_meas)

# fade off: bar keeps opacity 1 while hidden
cfg("fadeEnabled", False)
tin, tout = run_open(0)
check("no fade: opacity stays 1", all(t[3] == 1 for t in tin + tout), set(t[3] for t in tin + tout))
cfg("fadeEnabled", True)

# activation width: 20 % -> no trigger near the corner
cfg("activationWidth", 20); cfg("twoStage", True)
win.setProperty("move", True); ws.setProperty("cursorPos", QPoint(100, 500))
win.interactiveMoveResizeStarted.emit(); wait(30)
cursor(100, 20); wait(300)
check("corner ignored with 20 % active width", prop("barState") == 0, prop("barState"))
cursor(960, 20); wait(300)
check("center still triggers", prop("barState") == 2, prop("barState"))
win.setProperty("move", False); win.interactiveMoveResizeFinished.emit(); wait(300)
cfg("activationWidth", 100)


# disabled
cfg("snapEnabled", False)
win.setProperty("move", True); win.interactiveMoveResizeStarted.emit(); wait(30)
cursor(960, 20); wait(300)
check("switched off: no bar", prop("barState") == 0)
win.setProperty("move", False); win.interactiveMoveResizeFinished.emit(); wait(100)
cfg("snapEnabled", True)

# gaps
cfg("windowGap", 10); cfg("edgeMargin", 8); cfg("twoStage", False)
win.setProperty("move", True); ws.setProperty("cursorPos", QPoint(960, 500))
win.interactiveMoveResizeStarted.emit(); wait(30)
cursor(960, 30); wait(cfg("showDelay") + cfg("slideInDuration") + 300)   # open and slid in
b = get_bar(); bx = b.property("x"); by = b.property("y")
cursor(int(bx + pad + tw * 0.25), int(by + pad + th / 2)); wait(60)
win.setProperty("move", False); win.interactiveMoveResizeFinished.emit(); wait(100)
g = win.property("frameGeometry")
check("gap + margin applied (left half)", (round(g.x()), round(g.y()), round(g.width()), round(g.height())) == (8, 40, 947, 1032), g)
cfg("windowGap", 0); cfg("edgeMargin", 0)
wait(300)

# demo
cfg("twoStage", True); cfg("slideInDuration", 220); cfg("slideOutDuration", 150); cfg("easingStyle", 0)
part_call("bar", "demoBar")
tl = sample(3200, 40)
states = []
for t in tl:
    if not states or states[-1] != t[1]: states.append(t[1])
check("demo runs handle -> open -> hidden", states[:4] == [0, 1, 2, 0] or states[:3] == [1, 2, 0], states)

# Q6: one-stage bar - while it slides in no zone counts; once the slide is
# over the zone under a resting cursor is found without moving
wait(600)
cfg("twoStage", False); cfg("slideInDuration", 400)
win.setProperty("move", True); ws.setProperty("cursorPos", QPoint(960, 500))
win.interactiveMoveResizeStarted.emit(); wait(30)
cursor(960, 40); wait(cfg("showDelay") + 40)
b = get_bar()
zx = int(960 - b.property("fullW") / 2 + b.property("pad") + b.property("tw") * 0.75)
zy = int(32 + 12 + b.property("pad") + b.property("th") / 2)
cursor(zx, zy); wait(60)
check("Q6: sliding in - no zone yet", prop("barState") == 2 and prop("hoverZone") == -1,
      (prop("barState"), prop("hoverZone")))
wait(450)
check("Q6: slide over - the zone under the resting cursor is found",
      (prop("hoverLayout"), prop("hoverZone")) == (0, 1), (prop("hoverLayout"), prop("hoverZone")))
win.setProperty("move", False); win.interactiveMoveResizeFinished.emit(); wait(400)
cfg("twoStage", True); cfg("slideInDuration", 220)

print("\n%d/%d checks passed" % (sum(ok for _, ok in results), len(results)))
app.quit()
