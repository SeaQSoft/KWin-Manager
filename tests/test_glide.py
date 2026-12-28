"""KWin Manager Glide from the script's side: it is found over D-Bus, switched
on only by the button, gets "Animate windows" and "Duration", and while it
runs the script does not animate windows itself (no double motion)."""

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
boot = eng.rootObjects()[0]
from PySide6.QtQuick import QQuickItem as _QI
root = boot.findChild(_QI, "kwinmanager") or boot
J = eng.newQObject(root)
ws = eng.singletonInstance("org.kde.kwin", "Workspace")
WS = eng.newQObject(ws)
A, B = ws.property("testWin"), ws.property("otherWin")

results = []
def check(name, ok, info=""):
    results.append(bool(ok))
    print(("PASS " if ok else "FAIL ") + name + ("  " + str(info) if not ok else ""))
def wait(ms):
    loop = QEventLoop(); QTimer.singleShot(ms, loop.quit); loop.exec()
def cfg(k, v):
    J.property("settings").setProperty(k, v)
def glide(): return J.property("tiling").property("motion")
def g(name): return glide().property(name).toVariant()
def call(name, *args):
    o = glide(); return o.property(name).callWithInstance(o, list(args))
def log(): return [str(x) for x in WS.property("otherLog").toVariant()]
def geo(w):
    r = w.property("frameGeometry"); return (round(r.x()), round(r.y()), round(r.width()), round(r.height()))
wait(400)

check("Glide not installed: found as not installed, not running", g("installed") is False and g("loaded") is False,
      (g("installed"), g("loaded")))
check("KDE's own maximize effect is seen running", g("kdeMaximize") is True)
check("nothing is switched on by itself", not any("loadEffect" in l or "Plugins" in l for l in log()), log())

# the store page behind "Install Glide"
glide().setProperty("storeId", "")
check("no store number: no page, no button", g("storeUrl") == "", g("storeUrl"))
glide().setProperty("storeId", "1234567")
check("store number: its page in the KDE Store", g("storeUrl") == "https://store.kde.org/p/1234567", g("storeUrl"))

# installed, but off
known = eng.newObject(); known.setProperty("maximize", True); known.setProperty("kwinmanager_glide", True)
WS.setProperty("effectsKnown", known)
call("refresh"); wait(100)
check("installed but off: found", g("installed") is True and g("loaded") is False, (g("installed"), g("loaded")))
check("script animates itself while Glide is off", g("active") is False)

# the button
call("enable"); wait(200)
check("Enable Effect: switched on in kwinrc through Plasma",
      any("evaluateScript" in l and "kwinmanager_glideEnabled" in l and "true" in l for l in log()), log()[-3:])
check("Enable Effect: loaded at once, no logout", g("loaded") is True)
check("with Glide on and Animate windows on, the compositor animates", g("active") is True)

# settings go to the effect
cfg("tileAnimMs", 260); wait(900)
check("Duration goes to the effect's group in kwinrc",
      any("Effect-kwinmanager_glide" in l and "260" in l for l in log()), log()[-3:])
check("the effect is told to read it again", any("reconfigureEffect" in l for l in log()), log()[-3:])
cfg("motionCurve", 3); cfg("glideExclude", "krunner,kcalc"); wait(900)
check("curve and apps left out go to the effect",
      any("'Curve'" in l and "\"3\"" in l and "kcalc" in l for l in log()) or
      any("Curve" in l and "kcalc" in l for l in log()), log()[-2:])
cfg("tileAnimate", False); wait(900)
check("Animate windows off: the effect hears it", any("'Active'" in l and "false" in l for l in log()) or
      any("Active" in l and "false" in l for l in log()), log()[-2:])
check("Animate windows off: nothing animates", g("active") is False)
cfg("tileAnimate", True); wait(900)

# KDE's maximize effect: only the button hands it over
call("handOverMaximize"); wait(200)
check("button: KDE's maximize effect off in kwinrc",
      any("maximizeEnabled" in l and "false" in l for l in log()), log()[-3:])
check("button: KDE's maximize effect unloaded", g("kdeMaximize") is False)

# no double motion: with Glide on the script sets a swap at once
S = J.property("swap")
cfg("swapEnabled", True); cfg("tileAnimMs", 300)
A.setProperty("frameGeometry", QRectF(0, 32, 960, 1048)); B.setProperty("frameGeometry", QRectF(960, 32, 960, 1048))
wait(100)
S.property("swapPlaces").callWithInstance(S, [eng.newQObject(A), eng.newQObject(B),
        eng.toScriptValue({"x": 0, "y": 32, "width": 960, "height": 1048}), None])
wait(60)
check("Glide on: a swap is set at once, the compositor glides", geo(A)[0] == 960, geo(A))

print("%d/%d checks passed" % (sum(results), len(results)))
sys.stdout.flush(); os._exit(0 if all(results) else 1)
