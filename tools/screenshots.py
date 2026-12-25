"""Screenshots of the settings editor for the docs (see tools/screenshots.sh).
Renders the real editor offscreen with the KWin mock from tests/ and a small
Kirigami stand-in (tools/shotkit) that draws the icons. One PNG per page.
  python3 tools/screenshots.py <folder>     DARK=1 for the dark palette"""
import os, sys
from PySide6.QtCore import QTimer, QEventLoop, QUrl
from PySide6.QtGui import QGuiApplication, QPalette, QColor
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickWindow, QQuickItem

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = sys.argv[1]
CFG = os.environ["XDG_CONFIG_HOME"]
DARK = bool(os.environ.get("DARK"))
os.makedirs(OUT, exist_ok=True)

def kwinrc(counter):
    with open(CFG + "/kwinrc", "w") as f:
        f.write("[org.kde.kdecoration2]\nButtonsOnLeft=\nButtonsOnRight=IAX\n\n"
                "[Script-kwinmanager]\nOpenCounter=%d\nThemeMode=%d\n" % (counter, 2 if DARK else 1))

def wait(ms):
    loop = QEventLoop(); QTimer.singleShot(ms, loop.quit); loop.exec()

PALETTE = {
    False: dict(Window="#eff0f1", WindowText="#232629", Base="#ffffff", Text="#232629",
                Button="#fcfcfc", ButtonText="#232629", Highlight="#3daee9",
                HighlightedText="#ffffff", Mid="#c9cdd0", AlternateBase="#f7f7f7"),
    True: dict(Window="#202326", WindowText="#fcfcfc", Base="#141618", Text="#fcfcfc",
               Button="#292c30", ButtonText="#fcfcfc", Highlight="#3daee9",
               HighlightedText="#fcfcfc", Mid="#3b4045", AlternateBase="#1d1f22"),
}

kwinrc(0)
app = QGuiApplication(sys.argv)
pal = QPalette()
for role, color in PALETTE[DARK].items():
    pal.setColor(getattr(QPalette, role), QColor(color))
app.setPalette(pal)
eng = QQmlApplicationEngine()
eng.addImportPath(os.path.join(ROOT, "tools", "shotkit", "dark" if DARK else "light"))
eng.addImportPath(os.path.join(ROOT, "tests", "mock"))
eng.load(QUrl.fromLocalFile(os.path.join(ROOT, "package", "contents", "ui", "main.qml")))
boot = eng.rootObjects()[0]
root = boot.findChild(QQuickItem, "kwinmanager") or boot
editor = [w for w in root.findChildren(QQuickWindow) if w.title().startswith("KWin Manager –")][0]
root.setProperty("kwinrcPollMs", 300)
wait(300)
kwinrc(1)                      # what the quick settings do: open the editor
wait(1600)
editor.resize(1200, 800)
wait(400)
pages = root.findChildren(QQuickItem, "pages")[0]
for i, page in enumerate(pages.childItems()):
    pages.setProperty("currentIndex", i)
    wait(1500)                 # the live previews get going
    editor.grabWindow().save(os.path.join(OUT, page.property("objectName") + ".png"))
