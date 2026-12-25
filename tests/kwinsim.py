"""Plays KWin event sequences against the script, the nice ones and the
awkward ones a real KWin produces. Used by the tests (never shipped).

    sim = Sim(eng, ws, wait)
    sim.drag(win, [(x, y), ...], grab=(300, 18))       # a whole drag
    sim.press(win, x, y); sim.move(win, x, y); sim.release(win)

Awkward cases:
    lag=True            KWin reports the step first, the window follows later
    sim.cancel(win, start)    Esc in the middle of a drag or resize
    sim.slow_app(win)         the app takes a new size late
    sim.cursor_only()   the cursor moves without a window step
    sim.step_twice()    the same step reported twice
    sim.close(win)      the window goes away (also in the middle of a drag)
    sim.wrapper(win)    a second object for the same window (same internalId)
    sim.second_screen() / sim.no_second_screen()
"""
from PySide6.QtCore import QPoint, QRectF, QUrl
from PySide6.QtQml import QQmlComponent



def workspace_first(eng):
    """KWin's (fake) Workspace before the script is loaded, to prepare it."""
    comp = QQmlComponent(eng)
    comp.setData(b"import org.kde.kwin; import QtQuick; QtObject { property var w: Workspace }", QUrl())
    eng._first = (comp, comp.create())
    return eng.singletonInstance("org.kde.kwin", "Workspace")


class Sim:
    def __init__(self, eng, ws, wait):
        self.eng, self.ws, self.wait = eng, ws, wait
        self.grab = (300, 18)
        self._wrappers = []

    # ------------------------------------------------------------ helpers
    @staticmethod
    def geo(w):
        g = w.property("frameGeometry")
        return (round(g.x()), round(g.y()), round(g.width()), round(g.height()))

    def set_geo(self, w, x, y, wd, h):
        w.setProperty("frameGeometry", QRectF(x, y, wd, h))

    def cursor(self, x, y):
        self.ws.setProperty("cursorPos", QPoint(x, y))

    # ------------------------------------------------------------ a drag
    def press(self, w, x, y, grab=None):
        self.grab = grab or self.grab
        w.setProperty("move", True)
        self.cursor(x, y)
        w.interactiveMoveResizeStarted.emit()
        self.wait(30)

    def move(self, w, x, y, lag=False, pause=30):
        """One mouse step. lag=True: KWin sends the step with the new
        geometry, but the window itself only gets there afterwards."""
        g = self.geo(w)
        new = QRectF(x - self.grab[0], y - self.grab[1], g[2], g[3])
        self.cursor(x, y)
        if not lag:
            w.setProperty("frameGeometry", new)
        w.interactiveMoveResizeStepped.emit(new)
        if lag:
            w.setProperty("frameGeometry", new)
        self.wait(pause)

    def release(self, w, settle=200):
        w.setProperty("move", False)
        w.interactiveMoveResizeFinished.emit()
        self.wait(settle)

    def cancel(self, w, start, settle=250):
        """Esc: KWin puts the window back to `start` and then sends the very
        same Finished signal as for a drop. The cursor stays where it is."""
        w.setProperty("move", False)
        w.setProperty("resize", False)
        self.set_geo(w, *start)
        w.interactiveMoveResizeFinished.emit()
        self.wait(settle)

    def slow_app(self, w, ms=120):
        """An app that takes its time: a size it is given arrives `ms` later,
        until then the window keeps the old one. Returns a function that ends it."""
        from PySide6.QtCore import QTimer
        state = {"rect": w.property("frameGeometry"), "own": False}

        def changed():
            if state["own"]:
                return
            want = w.property("frameGeometry")
            if want.size() == state["rect"].size():
                state["rect"] = want
                return
            state["own"] = True
            w.setProperty("frameGeometry", state["rect"])
            state["own"] = False

            def arrive():
                state["own"] = True
                state["rect"] = want
                w.setProperty("frameGeometry", want)
                state["own"] = False
            QTimer.singleShot(ms, arrive)
        w.frameGeometryChanged.connect(changed)
        return lambda: w.frameGeometryChanged.disconnect(changed)

    def drag(self, w, pts, grab=None, rest=60, lag=False, release=True):
        self.press(w, pts[0][0], pts[0][1], grab)
        for (x, y) in pts[1:]:
            self.move(w, x, y, lag=lag)
        self.wait(rest)
        if release:
            self.release(w)

    # ------------------------------------------------------------ awkward cases
    def cursor_only(self, x, y, pause=30):
        """The cursor moves, KWin sends no window step (yet)."""
        self.cursor(x, y)
        self.wait(pause)

    def step_twice(self, w, pause=30):
        """The last step reported once more, at the same place."""
        g = w.property("frameGeometry")
        w.interactiveMoveResizeStepped.emit(g)
        w.interactiveMoveResizeStepped.emit(g)
        self.wait(pause)

    def close(self, w, pause=60):
        """The window goes away (KWin keeps it in the stacking order during its
        close animation, as the real one does)."""
        self._call("closeWin", w)
        self.wait(pause)

    def reopen(self, w, pause=60):
        self._call("addWin", w)
        self.wait(pause)

    def wrapper(self, w):
        """A second object for the same window, like KWin sometimes hands out."""
        comp = QQmlComponent(self.eng)
        comp.setData(b'import org.kde.kwin; FakeWindow {}', QUrl())
        o = comp.create()
        from PySide6.QtQml import QQmlEngine
        QQmlEngine.setObjectOwnership(o, QQmlEngine.ObjectOwnership.CppOwnership)
        self._wrappers.append(comp)
        for p in ("internalId", "resourceClass", "caption", "frameGeometry", "output",
                  "normalWindow", "resizeable", "activities"):
            o.setProperty(p, w.property(p))
        self._wrappers.append(o)
        return o

    def second_screen(self, pause=60):
        self._call("addSecondScreen")
        self.wait(pause)

    def no_second_screen(self, pause=60):
        self._call("removeSecondScreen")
        self.wait(pause)

    def screen(self, n):
        return self.ws.property("scr" if n == 1 else "scr2")

    def _call(self, name, *args):
        from PySide6.QtCore import QObject
        J = self.eng.newQObject(self.ws)
        a = [self.eng.newQObject(x) if isinstance(x, QObject) else x for x in args]
        return J.property(name).callWithInstance(J, a)
