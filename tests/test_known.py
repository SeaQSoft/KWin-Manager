"""The problems found in the 2.4.5 analysis, each with a test that shows it.

A problem still in OPEN is expected to show up. Once it is fixed the test says
so and fails until its number is taken out of OPEN - from then on it guards the
fix like every other test. The numbers are those of the plan.
Not here: 15-17 (they go with the old settings menu), 18 (needs a real KWin)."""

import os, sys
from PySide6.QtCore import QTimer, QPoint, QEventLoop, QUrl, QRectF
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine, QJSValue

HERE = os.path.dirname(os.path.abspath(__file__))
UI = os.path.join(HERE, "..", "package", "contents", "ui", "main.qml")
MOCK = os.path.join(HERE, "mock")
CFG = os.environ["XDG_CONFIG_HOME"]
try: os.remove(CFG + "/kwinmanager.ini")
except FileNotFoundError: pass

app = QGuiApplication(sys.argv)
eng = QQmlApplicationEngine()
eng.addImportPath(MOCK)
errs = []
eng.warnings.connect(lambda ws: [errs.append(w.toString()) for w in ws])
eng.load(QUrl.fromLocalFile(UI))
boot = eng.rootObjects()[0]; root = boot
from PySide6.QtQuick import QQuickItem as _QI
root = boot.findChild(_QI, "kwinmanager") or boot   # main.qml loads App.qml
J = eng.newQObject(root)
root.setProperty("kwinrcPollMs", 1000)   # tests: look at kwinrc every second
def part_call(part, name, *args):
    o = J.property(part)
    return o.property(name).callWithInstance(o, list(args))
ws = eng.singletonInstance("org.kde.kwin", "Workspace")
A, B, C = ws.property("testWin"), ws.property("otherWin"), ws.property("thirdWin")

results = []
def check(name, ok, info=""):
    results.append(ok)
    print(("PASS " if ok else "FAIL ") + name + ("  " + str(info) if info and not ok else ""))
def wait(ms):
    loop = QEventLoop(); QTimer.singleShot(ms, loop.quit); loop.exec()
def cfg(k, v=None):
    s = J.property("settings")
    if v is None: return s.property(k).toVariant()
    s.setProperty(k, v)
def geo(w):
    g = w.property("frameGeometry"); return (round(g.x()), round(g.y()), round(g.width()), round(g.height()))
def setgeo(w, x, y, wd, h): w.setProperty("frameGeometry", QRectF(x, y, wd, h))
wait(300)
from kwinsim import Sim
from PySide6.QtQml import QJSValue as _QJ
sim = Sim(eng, ws, wait)
G = sim.geo
def phase(): return J.property("drag").property("phase").toString()
def path(a, b, n=25):
    return [(round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n)) for i in range(n + 1)]
def reset():
    J.property("drag").setProperty("pendingWin", _QJ(_QJ.SpecialValue.NullValue))
    wait(250)
    for w in (A, B, C): w.setProperty("maximized", False); w.setProperty("fullScreen", False)
    A.setProperty("minimized", False); B.setProperty("minimized", False); C.setProperty("minimized", True)
    part_call("snaps", "clear")
    sim.set_geo(A, 400, 300, 800, 500); sim.set_geo(B, 1500, 600, 300, 300); sim.set_geo(C, 1750, 950, 150, 100)
    ws.setProperty("stackingOrder", [C, B, A]); ws.setProperty("activeWindow", A)
    wait(80)

OPEN = {
}
seen = set()
def say(n, bug, info=""):
    num, title = n.split(" ", 1)
    seen.add(num)
    if num in OPEN and bug:
        print("OPEN " + num + " (" + OPEN[num] + "): " + title); results.append(True)
    elif num in OPEN:
        print("FAIL " + num + " works now, take it out of OPEN: " + title + "  " + str(info)); results.append(False)
    else:
        check(num + " fixed: " + title, not bug, info)

from PySide6.QtCore import QSizeF
for k, v in dict(windowGap=0, edgeMargin=0, tileEnabled=False, magnetEnabled=False, swapEnabled=False,
                 snapEnabled=False, edgeDelay=0, edgeFill=False).items(): cfg(k, v)

# 1 Esc at an edge
reset(); o=G(A); sim.press(A,700,318)
for p in path((700,318),(1,540)): sim.move(A,*p)
wait(150); sim.cancel(A,o); say("1 Esc at left edge still snaps",G(A)!=o,G(A))
# 2 Esc during linked resize
cfg("stickyEnabled",True); cfg("magnetEnabled",True); reset(); sim.set_geo(A,0,32,960,1048); sim.set_geo(B,960,32,960,1048); C.setProperty("minimized",True)
oa,ob=G(A),G(B); A.setProperty("resize",True); sim.cursor(960,500); A.interactiveMoveResizeStarted.emit(); wait(30)
for i in range(1,11):
    r=QRectF(0,32,960-20*i,1048); sim.cursor(960-20*i,500); A.setProperty("frameGeometry",r); A.interactiveMoveResizeStepped.emit(r); wait(20)
mid=G(B); sim.cancel(A,oa); say("2 Esc on resize leaves neighbour moved",G(B)!=ob,(oa,G(A),ob,mid,G(B)))
cfg("magnetEnabled",False); cfg("stickyEnabled",False)
# 3 smart fill on the second screen
sim.second_screen(); reset(); s1,s2=sim.screen(1),sim.screen(2); A.setProperty("output",s1); B.setProperty("output",s2)
sim.set_geo(B,1920,540,960,540); sim.press(A,700,318)
for p in path((700,318),(3839,540)): sim.move(A,*p)
for p in path((3839,540),(2400,1079)): sim.move(A,*p)
wait(150); A.setProperty("output",s2); sim.release(A,400); say("3 smart fill ignored on screen 2 (bottom edge, B sits bottom-left)",G(A)==(1920,540,1920,540),G(A))
reset(); sim.set_geo(B,0,556,960,524); B.setProperty("output",s1); A.setProperty("output",s1); sim.press(A,700,318)
for p in path((700,318),(1400,1079)): sim.move(A,*p)
wait(150); sim.release(A,400); check("3 control: works on the start screen",G(A)==(960,556,960,524),G(A))
sim.no_second_screen(); A.setProperty("output",None); B.setProperty("output",None)
# 4 maximized window dragged: KWin restores on the first step
reset(); A.setProperty("maximized",True); sim.set_geo(A,0,32,1920,1048); sim.press(A,960,45); A.setProperty("maximized",False); sim.set_geo(A,560,30,800,500); sim.grab=(400,15)
for p in path((960,45),(1,540)): sim.move(A,*p)
wait(150); sim.release(A,700); rec=J.property("snaps").property("byId").callWithInstance(J.property("snaps"),["{test-1}"]).toVariant(); say("4 free size remembered as maximized",rec and rec["w"]>=1900,(G(A),rec))
# 7 covered window counts
reset(); B.setProperty("maximized",False); sim.set_geo(B,0,556,960,524); C.setProperty("minimized",False); sim.set_geo(C,0,32,1920,1048); ws.setProperty("stackingOrder",[B,C,A]); sim.press(A,700,318)
for p in path((700,318),(1,540)): sim.move(A,*p)
wait(150); sim.release(A,400); say("7 fully covered window shrinks the half",G(A)==(0,32,960,524),G(A))
# 8 maximize right after snap
reset(); sim.press(A,700,318)
for p in path((700,318),(1,540)): sim.move(A,*p)
wait(100); sim.release(A,120)
A.setProperty("maximized",True); sim.set_geo(A,0,32,1920,1048); wait(700); say("8 maximize after snap pulled back",G(A)!=(0,32,1920,1048),(G(A),A.property("maximized")))
# 9 release while bar slides
cfg("snapEnabled",True);cfg("edgeEnabled",False);cfg("twoStage",False); cfg("showDelay",0); cfg("slideInDuration",220); reset(); sim.press(A,700,318)
bar=J.property("bar"); mt=bar.property("metrics").toVariant(); 
for p in path((700,318),(960,95),8): sim.move(A,*p,pause=16)
x=int(960-mt["fullW"]/2+mt["pad"]+10)
sim.cursor(960,50);sim.move(A,960,50,pause=40); st=bar.property("barState").toNumber(); sh=bar.property("drawnShift").toNumber(); sim.move(A,x,int(62+sh),pause=60); hov=bar.property("hoverZone").toNumber(); sim.release(A,400); say("9 drop on a zone where the sliding bar is drawn does nothing",st==2 and G(A)[2]==800,(st,sh,hov,G(A)))
cfg("snapEnabled",False);cfg("edgeEnabled",True)
# 10 maximize in tiling
cfg("tileEnabled",True); cfg("tileMode",True); cfg("tileAnimate",False); reset(); C.setProperty("minimized",True); wait(400); A.setProperty("maximized",True); sim.set_geo(A,0,32,1920,1048)
part_call("tiling","schedule"); wait(400); say("10 maximize in tiling undone",A.property("maximized") is False,(G(A),A.property("maximized")))
A.setProperty("maximized",False); part_call("tiling","schedule"); wait(400); check("10 restored again: back to its tile",G(A)[2]<1900,G(A))
cfg("tileMode",False); cfg("tileEnabled",False)
# 12 min size on right half
reset(); A.setProperty("minSize",QSizeF(1200,300)); part_call("commands","runAction","KWinManagerRight"); wait(100); say("12 request ignores min size",G(A)==(960,32,960,1048),G(A)); A.setProperty("minSize",QSizeF(0,0)); wait(600)
# 13 reset layouts ids
import json
ids=lambda:[l["uid"] for l in json.loads(cfg("layoutsJson"))]
part_call("layouts","resetLayouts"); a=ids(); cfg("tileRules", json.dumps([{"n": 3, "l": "zones:" + a[1]}]))
part_call("layouts","resetLayouts"); b=ids(); say("13 default layouts get new ids",a!=b,(a[0],b[0]))
check("13 a rule with a default layout survives restoring the defaults", ("zones:" + a[1]) in cfg("tileRules"), cfg("tileRules"))

# 5 since Plasma 6.7 a key somebody else has is given out twice
said = []
J.property("shortcuts").toQObject().conflict.connect(lambda a, c, o: said.append((a, c)))
META_LEFT = 0x10000000 | 0x01000012
ws.setProperty("keysExclusive", False)
part_call("shortcuts", "assign", "KWinManagerRestore", "x", META_LEFT); wait(200)
tbl = ws.property("shortcutTable"); tbl = tbl.toVariant() if hasattr(tbl, "toVariant") else tbl
both = META_LEFT in tbl["kwin/KWinManagerRestore"] and META_LEFT in tbl["kwin/Quick Tile Window to the Left"]
say("5 a taken key is given out twice, nobody is told", both and not said, (both, said))
part_call("shortcuts", "assign", "KWinManagerRestore", "x", 0); wait(200)
# 6 every screen may show its own desktop (since 6.7)
mk = eng.evaluate("(function (id) { return { id: id }; })")
d1, d2 = mk.call([QJSValue("d1")]), mk.call([QJSValue("d2")])
WS = eng.newQObject(ws)
WS.setProperty("currentDesktop", d1)
own = eng.newObject(); own.setProperty("DP-2", d2); WS.setProperty("desktopOf", own)
sim.second_screen(); WB = eng.newQObject(B)
B.setProperty("onAllDesktops", False); WB.setProperty("output", eng.newQObject(sim.screen(2)))
arr = eng.newArray(1); arr.setProperty(0, d2); WB.setProperty("desktops", arr)
ad = J.property("adapter")
say("6 a window on the desktop its own screen shows counts as hidden",
    not ad.property("onCurrentDesktop").callWithInstance(ad, [WB]).toBool())
B.setProperty("onAllDesktops", True); WS.setProperty("currentDesktop", QJSValue(QJSValue.SpecialValue.NullValue))
sim.no_second_screen(); B.setProperty("output", None)
# 11 "maximized" is guessed from the size
reset(); sim.set_geo(A, 0, 32, 1920, 1048)
area = ad.property("areaOf").callWithInstance(ad, [eng.newQObject(A)])
say("11 a window that merely has the size counts as maximized",
    ad.property("isMaximized").callWithInstance(ad, [eng.newQObject(A), area]).toBool())
# 14 the old way to KWin's tiles goes away after 6.8, rootTile() stays
old_way = WS.property("tilingForScreen")
WS.setProperty("tilingForScreen", QJSValue(QJSValue.SpecialValue.NullValue))
say("14 KWin's tiles are not found without tilingForScreen",
    not ad.property("tilingAvailable").callWithInstance(ad, []).toBool())
WS.setProperty("tilingForScreen", old_way)
# 19 changing the key scheme: our own old keys count as conflicts (up to 6.6)
from PySide6.QtQuick import QQuickItem
ws.setProperty("keysExclusive", True)
e = J.property("editor"); e.property("openSettings").callWithInstance(e, []); wait(900)
page = [i for i in root.findChildren(QQuickItem) if i.metaObject().indexOfProperty("editingAction") >= 0]
if not page:
    def walk(i):
        yield i
        for c in i.childItems(): yield from walk(c)
    from PySide6.QtQuick import QQuickWindow
    page = [i for w in root.findChildren(QQuickWindow) for i in walk(w.contentItem())
            if i.metaObject().indexOfProperty("editingAction") >= 0]
check("the editor page is there", page)
P = eng.newQObject(page[0])
def scheme(mods): return eng.evaluate("(function (m) { return { id: 'ctrlshiftalt', text: '', mods: m }; })").call([QJSValue(mods)])
P.property("applyScheme").callWithInstance(P, [scheme(0x04000000 | 0x02000000 | 0x08000000)]); wait(1200)
said = P.property("conflicts").toVariant()
# nobody else has these keys: our own action gave it up a moment later
ours = [c for c in said if all(o["id"][1].startswith("KWinManager") for o in c["owners"])]
say("19 changing the scheme reports our own keys as conflicts", ours, said)
e.property("closeSettings").callWithInstance(e, [])
# R a deleted layout stays in the tiling rules
uid = json.loads(cfg("layoutsJson"))[0]["uid"]
cfg("tileRules", json.dumps([{"n": 2, "l": "zones:" + uid}]))
lm = J.property("layoutModel"); lm.property("remove").callWithInstance(lm, [QJSValue(0)])
part_call("layouts", "saveLayouts"); wait(50)
say("R a deleted layout stays in the tiling rules", uid in cfg("tileRules"), cfg("tileRules"))

check("every open problem has its test", set(OPEN) <= seen, sorted(set(OPEN) - seen))
print("%d/%d checks passed" % (sum(bool(r) for r in results), len(results)))
sys.stdout.flush(); os._exit(0 if all(results) else 1)
