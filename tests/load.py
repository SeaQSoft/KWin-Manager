"""Loads main.qml in the fake KWin and prints every QML warning/error."""
import os, sys
from PySide6.QtCore import QUrl, QTimer
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
HERE = os.path.dirname(os.path.abspath(__file__))
app = QGuiApplication(sys.argv)
eng = QQmlApplicationEngine(); eng.addImportPath(os.path.join(HERE, "mock"))
eng.warnings.connect(lambda ws: [print("QML:", w.toString()) for w in ws])
eng.load(QUrl.fromLocalFile(os.path.join(HERE, "..", "package", "contents", "ui", "main.qml")))
print("loaded" if eng.rootObjects() else "FAILED")
QTimer.singleShot(1500, app.quit); app.exec()
