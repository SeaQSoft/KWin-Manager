"""Only the language in use is loaded (contents/lang/<lang>.qml) - before the app."""
import os, sys
os.environ["LANGUAGE"] = "de"; os.environ["LC_ALL"] = "de_DE.UTF-8"; os.environ["LANG"] = "de_DE.UTF-8"
from PySide6.QtCore import QUrl, QLocale, QTimer, QEventLoop
QLocale.setDefault(QLocale("de_DE"))
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickItem
HERE = os.path.dirname(os.path.abspath(__file__))
app = QGuiApplication(sys.argv)
eng = QQmlApplicationEngine(); eng.addImportPath(os.path.join(HERE, "mock"))
errs = []
eng.warnings.connect(lambda ws: [errs.append(w.toString()) for w in ws])
eng.load(QUrl.fromLocalFile(os.path.join(HERE, "..", "package", "contents", "ui", "main.qml")))
boot = eng.rootObjects()[0]
root = boot.findChild(QQuickItem, "kwinmanager")
J = eng.newQObject(root)
root.setProperty("kwinrcPollMs", 1000)   # tests: look at kwinrc every second
results = []
def check(name, ok, info=""):
    results.append(bool(ok)); print(("PASS " if ok else "FAIL ") + name + ("" if ok else "  " + str(info)))
l = QEventLoop(); QTimer.singleShot(300, l.quit); l.exec()
title = J.property("editorDialog").property("title").toString()
check("German is loaded before the app starts", title == "KWin Manager – Einstellungseditor", title)
check("no i18n error", not [e for e in errs if "i18n" in e or "/lang/" in e], errs[:3])
print("\n%d/%d checks passed" % (sum(results), len(results)))
