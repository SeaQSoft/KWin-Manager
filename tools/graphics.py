"""Draws the graphics of the docs and the KDE Store page (needs PySide6 and the
screenshots from tools/screenshots.sh; font: Inter if installed).
  python3 tools/graphics.py
-> docs/images/banner-<lang>.png, features-<lang>.png, docs/images/store/<lang>/*.png
Texts come from i18n/ (the same words the script shows)."""
import glob, os, sys
from PySide6.QtCore import Qt, QRectF, QPointF
from PySide6.QtGui import (QGuiApplication, QImage, QPainter, QColor, QFont, QFontDatabase,
                           QLinearGradient, QPainterPath, QPen, QBrush, QFontMetricsF)
from PySide6.QtSvg import QSvgRenderer

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
IMG = os.path.join(ROOT, "docs", "images")
ICONS = os.path.join(ROOT, "tools", "shotkit", "light", "org", "kde", "kirigami", "icons")
APPICON = os.path.join(ROOT, "package", "contents", "icons", "kwinmanager.png")

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
app = QGuiApplication(sys.argv)
for f in glob.glob("/usr/share/fonts/opentype/inter/Inter*.otf") + \
         glob.glob("/usr/share/fonts/**/Inter*.[ot]tf", recursive=True):
    QFontDatabase.addApplicationFont(f)
FAMILY = "Inter" if "Inter" in QFontDatabase.families() else "Noto Sans"
DISPLAY = "Inter Display" if "Inter Display" in QFontDatabase.families() else FAMILY

MASTER = open(os.path.join(ROOT, "i18n", "master.txt"), encoding="utf-8").read().split("\n")
def tr(text, lang):
    if lang == "en": return text
    lines = open(os.path.join(ROOT, "i18n", lang + ".txt"), encoding="utf-8").read().split("\n")
    return lines[MASTER.index(text)] if text in MASTER else text

# texts that are only on the graphics (not in the script)
OWN = {
    "tagline": {"en": "Smart snapping and automatic tiling\nfor KDE Plasma 6.",
                "de": "Intelligentes Einrasten und automatisches\nAnordnen für KDE Plasma 6."},
    "chips": {"en": ["Plasma 6", "Wayland & X11", "62 languages", "GPL-3.0"],
              "de": ["Plasma 6", "Wayland & X11", "62 Sprachen", "GPL-3.0"]},
    "two": {"en": "Two modes. One script.", "de": "Zwei Modi. Ein Skript."},
    "switch": {"en": "Switch with Ctrl + Alt + A", "de": "Wechseln mit Strg + Alt + A"},
}

TINT = {"snapbar": "#2474d8", "edges": "#7a50cf", "picker": "#b83280", "tiling": "#1f8a55",
        "magnet": "#cc3d4a", "swap": "#c2620e", "shortcuts": "#5f6b7a"}
ICON = {"snapbar": "preferences-system-windows", "edges": "transform-move",
        "picker": "window-duplicate", "tiling": "view-grid", "magnet": "snap-bounding-box",
        "swap": "exchange-positions", "shortcuts": "preferences-desktop-keyboard-shortcut"}
NAME = {"snapbar": "Snap Bar", "edges": "Screen Edges", "picker": "Window Picker",
        "tiling": "Tiling", "magnet": "Window Magnet", "swap": "Swap Windows",
        "shortcuts": "Shortcuts"}
DESC = {"snapbar": "Drag a window to the top and pick a spot.",
        "edges": "Push a window to an edge or corner.",
        "picker": "After a snap, fill the free room with your other windows.",
        "tiling": "Windows arrange themselves.",
        "magnet": "Windows stick to each other and to the screen.",
        "swap": "Two windows trade places.",
        "shortcuts": "Move and arrange windows with the keyboard."}

INK = QColor("#1b1e21"); SUB = QColor("#5a6169"); WHITE = QColor("#ffffff")
ACCENT = QColor("#3daee9")

def font(size, weight=QFont.Normal, display=False):
    f = QFont(DISPLAY if display else FAMILY); f.setPixelSize(int(size)); f.setWeight(weight)
    return f

def canvas(w, h):
    im = QImage(w, h, QImage.Format_ARGB32_Premultiplied); im.fill(Qt.transparent)
    p = QPainter(im); p.setRenderHints(QPainter.Antialiasing | QPainter.TextAntialiasing |
                                      QPainter.SmoothPixmapTransform)
    return im, p

def rrect(p, r, radius, fill=None, pen=None):
    path = QPainterPath(); path.addRoundedRect(QRectF(r), radius, radius)
    p.setPen(pen if pen else Qt.NoPen); p.setBrush(fill if fill is not None else Qt.NoBrush)
    p.drawPath(path)
    return path

def shadow(p, r, radius, strength=1.0, spread=26):
    for i in range(spread, 0, -2):
        a = int(5 * strength * (1 - i / spread) + 1)
        rrect(p, QRectF(r).adjusted(-i, -i + spread * 0.45, i, i + spread * 0.45), radius + i,
              QColor(10, 20, 35, a))

def backdrop(p, w, h):
    g = QLinearGradient(0, 0, w, h)
    g.setColorAt(0, QColor("#0d2238")); g.setColorAt(0.55, QColor("#16486e"))
    g.setColorAt(1, QColor("#2a7aa6"))
    p.fillRect(0, 0, w, h, g)
    p.setPen(QPen(QColor(255, 255, 255, 14), 1))
    for x in range(0, w, 48): p.drawLine(x, 0, x, h)
    for y in range(0, h, 48): p.drawLine(0, y, w, y)

def tile(p, x, y, size, key):
    rrect(p, QRectF(x, y, size, size), size * 0.26, QColor(TINT[key]))
    s = size * 0.6
    QSvgRenderer(os.path.join(ICONS, "w-" + ICON[key] + ".svg")).render(
        p, QRectF(x + (size - s) / 2, y + (size - s) / 2, s, s))

def text(p, x, y, w, h, s, f, color, flags=Qt.AlignLeft | Qt.AlignTop | Qt.TextWordWrap):
    p.setFont(f); p.setPen(color); p.drawText(QRectF(x, y, w, h), flags, s)

def picture(p, path, r, radius=14, strength=1.0):
    im = QImage(path)
    shadow(p, r, radius, strength)
    clip = QPainterPath(); clip.addRoundedRect(QRectF(r), radius, radius)
    p.save(); p.setClipPath(clip)
    p.drawImage(QRectF(r), im)
    p.restore()
    rrect(p, r, radius, None, QPen(QColor(0, 0, 0, 40), 1))

# ---------- small screen illustrations ----------
SCREEN = QColor("#dfe6ee"); WIN = QColor("#ffffff"); WINLINE = QColor("#b8c2cc")
def screen(p, r):
    rrect(p, r, 10, QColor("#2b3a4a"))
    inner = QRectF(r).adjusted(6, 6, -6, -6)
    g = QLinearGradient(inner.topLeft(), inner.bottomRight())
    g.setColorAt(0, QColor("#1d4f78")); g.setColorAt(1, QColor("#3a8bb8"))
    rrect(p, inner, 6, g)
    return inner

def window(p, r, label="", tint=None, alpha=255):
    c = QColor(WIN); c.setAlpha(alpha)
    rrect(p, r, 5, c, QPen(QColor(0, 0, 0, 30), 1))
    bar = QRectF(r.x(), r.y(), r.width(), min(9, r.height() * 0.18))
    path = QPainterPath(); path.addRoundedRect(bar, 5, 5)
    p.fillPath(path, QColor(tint) if tint else QColor("#e3e8ee"))
    if label:
        text(p, r.x(), r.y(), r.width(), r.height(), label, font(14, QFont.DemiBold),
             QColor("#3d4650"), Qt.AlignCenter)

def zone(p, r, key):
    c = QColor(TINT[key]); c.setAlpha(110)
    rrect(p, r, 5, c, QPen(QColor(255, 255, 255, 200), 1.5))

def cursor(p, x, y):
    path = QPainterPath(QPointF(x, y))
    for dx, dy in ((0, 17), (4.5, 13), (8, 20), (10.5, 19), (7.2, 12.2), (13, 12.2)):
        path.lineTo(x + dx, y + dy)
    path.closeSubpath()
    p.setPen(QPen(QColor("#1b1e21"), 1.2)); p.setBrush(WHITE); p.drawPath(path)

def ill_snapbar(p, r):
    s = screen(p, r)
    bar = QRectF(s.center().x() - 70, s.y() + 8, 140, 26)
    rrect(p, bar, 7, QColor(255, 255, 255, 235))
    for i in range(4):
        z = QRectF(bar.x() + 8 + i * 33, bar.y() + 5, 28, 16)
        rrect(p, z, 3, QColor(TINT["snapbar"]) if i == 1 else QColor("#e1e5ea"),
              None if i == 1 else QPen(QColor("#98a1ab"), 1))
    zone(p, QRectF(s.x() + 6, s.y() + 42, s.width() * 0.6 - 9, s.height() - 48), "snapbar")
    window(p, QRectF(s.x() + s.width() * 0.34, s.y() + 46, s.width() * 0.38, s.height() * 0.4))
    cursor(p, s.x() + s.width() * 0.5, s.y() + 50)

def ill_edges(p, r):
    s = screen(p, r)
    zone(p, QRectF(s.x() + 5, s.y() + 5, s.width() / 2 - 8, s.height() - 10), "edges")
    window(p, QRectF(s.x() + 2, s.y() + s.height() * 0.3, s.width() * 0.34, s.height() * 0.4))
    cursor(p, s.x() + 6, s.y() + s.height() * 0.36)
    p.setPen(QPen(WHITE, 2.5, Qt.SolidLine, Qt.RoundCap))
    y = s.y() + s.height() * 0.5; x = s.x() + s.width() * 0.62
    p.drawLine(QPointF(x + 40, y), QPointF(x, y))
    p.drawLine(QPointF(x, y), QPointF(x + 9, y - 8)); p.drawLine(QPointF(x, y), QPointF(x + 9, y + 8))

def ill_picker(p, r):
    s = screen(p, r)
    window(p, QRectF(s.x() + 5, s.y() + 5, s.width() / 2 - 8, s.height() - 10), "A")
    room = QRectF(s.center().x() + 3, s.y() + 5, s.width() / 2 - 8, s.height() - 10)
    rrect(p, room, 6, QColor(184, 50, 128, 115), QPen(QColor(255, 255, 255, 180), 1.5))
    for i, lab in enumerate(("B", "C")):
        c = QRectF(room.x() + 10 + i * (room.width() / 2 - 5), room.center().y() - 26,
                   room.width() / 2 - 15, 52)
        window(p, c, lab)
    cursor(p, room.x() + room.width() * 0.3, room.center().y() + 8)

def ill_tiling(p, r):
    w = (r.width() - 3 * 14) / 4
    layouts = [
        [(0, 0, .5, 1), (.5, 0, .5, .5), (.5, .5, .5, .5)],
        [(0, 0, 1 / 3, 1), (1 / 3, 0, 1 / 3, 1), (2 / 3, 0, 1 / 3, 1)],
        [(0, 0, .5, .5), (.5, 0, .5, .5), (0, .5, .5, .5), (.5, .5, .5, .5)],
        [(0, 0, .5, 1), (.5, 0, .5, .5), (.5, .5, .25, .5), (.75, .5, .25, .5)],
    ]
    for i, lay in enumerate(layouts):
        s = screen(p, QRectF(r.x() + i * (w + 14), r.y(), w, r.height()))
        for j, (x, y, ww, hh) in enumerate(lay):
            cell = QRectF(s.x() + 4 + x * (s.width() - 8), s.y() + 4 + y * (s.height() - 8),
                          ww * (s.width() - 8), hh * (s.height() - 8)).adjusted(2, 2, -2, -2)
            window(p, cell, str(j + 1), TINT["tiling"] if j == 0 else None)

def ill_magnet(p, r):
    s = screen(p, r)
    a = QRectF(s.x() + 16, s.y() + 16, s.width() * 0.42, s.height() - 32)
    b = QRectF(a.right(), s.y() + 30, s.width() * 0.4, s.height() * 0.55)
    window(p, a, "A"); window(p, b, "B")
    p.setPen(QPen(QColor(TINT["magnet"]), 3.5, Qt.SolidLine, Qt.RoundCap))
    p.drawLine(QPointF(a.right(), b.top() + 4), QPointF(a.right(), b.bottom() - 4))

def ill_swap(p, r):
    s = screen(p, r)
    a = QRectF(s.x() + 5, s.y() + 5, s.width() / 2 - 8, s.height() - 10)
    b = QRectF(s.center().x() + 3, s.y() + 5, s.width() / 2 - 8, s.height() - 10)
    window(p, a, "B"); window(p, b, "A")
    p.setPen(QPen(QColor(TINT["swap"]), 3, Qt.SolidLine, Qt.RoundCap)); p.setBrush(Qt.NoBrush)
    cy = s.center().y(); cx = s.center().x()
    path = QPainterPath(QPointF(cx - 34, cy - 4)); path.cubicTo(cx - 20, cy - 30, cx + 20, cy - 30, cx + 34, cy - 4)
    p.drawPath(path); p.drawLine(QPointF(cx + 34, cy - 4), QPointF(cx + 24, cy - 8))
    p.drawLine(QPointF(cx + 34, cy - 4), QPointF(cx + 33, cy - 15))
    path = QPainterPath(QPointF(cx + 34, cy + 10)); path.cubicTo(cx + 20, cy + 36, cx - 20, cy + 36, cx - 34, cy + 10)
    p.drawPath(path); p.drawLine(QPointF(cx - 34, cy + 10), QPointF(cx - 24, cy + 14))
    p.drawLine(QPointF(cx - 34, cy + 10), QPointF(cx - 33, cy + 21))

def ill_shortcuts(p, r, lang):
    keys = ["Strg" if lang == "de" else "Ctrl", "Alt", "←"]
    kw = [86, 70, 64]; total = sum(kw) + 2 * 34
    x = r.center().x() - total / 2; y = r.center().y() - 30
    for i, k in enumerate(keys):
        cap = QRectF(x, y, kw[i], 60)
        rrect(p, cap.adjusted(0, 5, 0, 5), 10, QColor("#aeb7c1"))
        rrect(p, cap, 10, WHITE, QPen(QColor("#aeb7c1"), 1.2))
        text(p, cap.x(), cap.y(), cap.width(), cap.height(), k, font(22, QFont.DemiBold), INK,
             Qt.AlignCenter)
        x += kw[i]
        if i < 2:
            text(p, x, y, 34, 60, "+", font(24, QFont.Medium), SUB, Qt.AlignCenter); x += 34

ILL = {"snapbar": ill_snapbar, "edges": ill_edges, "picker": ill_picker, "tiling": ill_tiling,
       "magnet": ill_magnet, "swap": ill_swap}

def draw_ill(p, key, r, lang):
    if key == "shortcuts": ill_shortcuts(p, r, lang)
    else: ILL[key](p, r)

# ---------- banner ----------
def banner(lang):
    W, H = 1800, 620
    im, p = canvas(W, H); backdrop(p, W, H)
    shots = os.path.join(IMG, "screens")
    picture(p, os.path.join(shots, lang + "-dark", "tiling.png"), QRectF(1070, 70, 690, 460), 12, 1.4)
    picture(p, os.path.join(shots, lang + "-light", "overview.png"), QRectF(880, 150, 690, 460), 12, 1.6)
    p.drawImage(QRectF(100, 110, 128, 128), QImage(APPICON))
    text(p, 100, 262, 760, 110, "KWin Manager", font(92, QFont.Bold, True), WHITE)
    text(p, 100, 384, 780, 100, OWN["tagline"][lang], font(31, QFont.Normal), QColor(255, 255, 255, 220))
    x = 100
    for c in OWN["chips"][lang]:
        f = font(21, QFont.Medium); w = QFontMetricsF(f).horizontalAdvance(c) + 34
        rrect(p, QRectF(x, 500, w, 42), 21, QColor(255, 255, 255, 30), QPen(QColor(255, 255, 255, 70), 1))
        text(p, x, 500, w, 42, c, f, WHITE, Qt.AlignCenter); x += w + 12
    p.end(); im.save(os.path.join(IMG, "banner-%s.png" % lang))

# ---------- feature map ----------
def card(p, r, key, lang, wide=False):
    rrect(p, r, 18, WHITE, QPen(QColor("#dde3ea"), 1))
    tile(p, r.x() + 24, r.y() + 24, 44, key)
    text(p, r.x() + 82, r.y() + 22, r.width() - 100, 30, tr(NAME[key], lang), font(23, QFont.DemiBold), INK)
    text(p, r.x() + 82, r.y() + 52, r.width() - 100, 52, tr(DESC[key], lang), font(17), SUB)
    ill = QRectF(r.x() + 24, r.y() + 112, r.width() - 48, r.height() - 136)
    if not wide:
        side = min(ill.width(), ill.height() * 1.62)
        ill = QRectF(ill.center().x() - side / 2, ill.y(), side, ill.height())
    draw_ill(p, key, ill, lang)

def section(p, x, y, title, sub):
    text(p, x, y, 1200, 36, title, font(28, QFont.Bold, True), INK)
    f = font(28, QFont.Bold, True); w = QFontMetricsF(f).horizontalAdvance(title)
    text(p, x + w + 16, y + 6, 1200, 30, sub, font(19), SUB)

def features(lang):
    W, H = 1800, 1390
    im, p = canvas(W, H)
    rrect(p, QRectF(0, 0, W, H), 0, QColor("#f3f5f8"))
    text(p, 0, 52, W, 60, OWN["two"][lang], font(46, QFont.Bold, True), INK, Qt.AlignHCenter)
    text(p, 0, 114, W, 40, OWN["switch"][lang], font(22), SUB, Qt.AlignHCenter)
    m, gap, cw, ch = 80, 30, (1800 - 160 - 60) / 3, 300
    y = 190
    section(p, m, y, tr("Snapping", lang), tr("You place windows. They snap into position.", lang))
    for i, k in enumerate(("snapbar", "edges", "picker")):
        card(p, QRectF(m + i * (cw + gap), y + 52, cw, ch), k, lang)
    y += 52 + ch + 44
    section(p, m, y, tr("Tiling", lang), "")
    card(p, QRectF(m, y + 52, W - 2 * m, ch - 20), "tiling", lang, wide=True)
    y += 52 + ch - 20 + 44
    section(p, m, y, tr("Both Modes", lang), "")
    for i, k in enumerate(("magnet", "swap", "shortcuts")):
        card(p, QRectF(m + i * (cw + gap), y + 52, cw, ch), k, lang)
    p.end(); im.save(os.path.join(IMG, "features-%s.png" % lang))

# ---------- store screenshots (1920 x 1080) ----------
STORE = [  # file, page, look, caption
    ("01-features", None, None, None),
    ("02-overview", "overview", "light", "Two modes, every feature at a glance"),
    ("03-snap-bar", "snapbar", "light", "Snap Bar: drag to the top, drop on a zone"),
    ("04-screen-edges", "edges", "dark", "Screen Edges: halves, quarters and more"),
    ("05-window-picker", "picker", "light", "Window Picker: fill the free room"),
    ("06-tiling", "tiling", "dark", "Automatic tiling with eight layouts"),
    ("07-window-magnet", "magnet", "light", "Window Magnet: windows stick together"),
    ("08-swap-windows", "swap", "dark", "Swap Windows: drop one onto another"),
    ("09-shortcuts", "shortcuts", "light", "Every action on the keyboard"),
    ("10-layouts", "layouts", "dark", "Your own layouts"),
]
CAPTION_DE = {
    "Two modes, every feature at a glance": "Zwei Modi, alle Funktionen auf einen Blick",
    "Snap Bar: drag to the top, drop on a zone": "Snap-Leiste: nach oben ziehen, auf ein Feld fallen lassen",
    "Screen Edges: halves, quarters and more": "Bildschirmkanten: Hälften, Viertel und mehr",
    "Window Picker: fill the free room": "Fensterauswahl: den freien Platz füllen",
    "Automatic tiling with eight layouts": "Automatisches Anordnen mit acht Layouts",
    "Window Magnet: windows stick together": "Fenster-Magnet: Fenster haften aneinander",
    "Swap Windows: drop one onto another": "Fenster tauschen: eins auf das andere ziehen",
    "Every action on the keyboard": "Jede Aktion auf der Tastatur",
    "Your own layouts": "Eigene Layouts",
}

def store(lang):
    out = os.path.join(IMG, "store", lang); os.makedirs(out, exist_ok=True)
    for name, page, look, cap in STORE:
        im, p = canvas(1920, 1080); backdrop(p, 1920, 1080)
        if page is None:
            f = QImage(os.path.join(IMG, "features-%s.png" % lang))
            r = QRectF(0, 0, 1080 * f.width() / f.height(), 1080)
            p.drawImage(QRectF(960 - r.width() / 2, 0, r.width(), 1080), f)
        else:
            c = cap if lang == "en" else CAPTION_DE[cap]
            text(p, 0, 46, 1920, 70, c, font(46, QFont.Bold, True), WHITE, Qt.AlignHCenter)
            picture(p, os.path.join(IMG, "screens", "%s-%s" % (lang, look), page + ".png"),
                    QRectF(960 - 660, 150, 1320, 880), 14, 1.6)
        p.end(); im.save(os.path.join(out, name + ".png"))

# ---------- KWin Manager Glide (its own store page) ----------
GLIDE = {"en": ("KWin Manager Glide", "Windows glide and resize smoothly when KWin Manager or KDE places them."),
         "de": ("KWin Manager Glide", "Fenster gleiten und ändern ihre Größe weich, wenn KWin Manager oder KDE sie platziert.")}

def glide_scene(p, s):
    """a window gliding from the middle into the left half, with its trail"""
    end = QRectF(s.x() + 8, s.y() + 8, s.width() / 2 - 12, s.height() - 16)
    start = QRectF(s.x() + s.width() * 0.62, s.y() + s.height() * 0.3,
                   s.width() * 0.28, s.height() * 0.4)
    zone(p, end, "snapbar")
    for i in range(5):
        t = i / 6.0
        r = QRectF(start.x() + (end.x() - start.x()) * t, start.y() + (end.y() - start.y()) * t,
                   start.width() + (end.width() - start.width()) * t,
                   start.height() + (end.height() - start.height()) * t)
        window(p, r, "", None, int(70 + 120 * t))
    window(p, end.adjusted(4, 4, -4, -4), "")

def glide_logo():
    im, p = canvas(512, 512)
    g = QLinearGradient(0, 0, 512, 512); g.setColorAt(0, QColor("#1d4f78")); g.setColorAt(1, QColor("#3daee9"))
    rrect(p, QRectF(16, 16, 480, 480), 112, g)
    for i, a in enumerate((50, 90, 140, 255)):
        x = 96 + i * 34; c = QColor(255, 255, 255, a)
        rrect(p, QRectF(x, 150 + i * 6, 220 - i * 6, 212 - i * 12), 26, c)
    p.end(); im.save(os.path.join(IMG, "store", "glide-logo.png"))

def glide(lang):
    out = os.path.join(IMG, "store", lang); os.makedirs(out, exist_ok=True)
    im, p = canvas(1920, 1080); backdrop(p, 1920, 1080)
    title, sub = GLIDE[lang]
    text(p, 0, 90, 1920, 90, title, font(72, QFont.Bold, True), WHITE, Qt.AlignHCenter)
    text(p, 0, 190, 1920, 60, sub, font(32), QColor(255, 255, 255, 220), Qt.AlignHCenter)
    glide_scene(p, screen(p, QRectF(410, 300, 1100, 680)))
    p.end(); im.save(os.path.join(out, "glide-01.png"))

for lang in ("en", "de"):
    banner(lang); features(lang); store(lang); glide(lang)
glide_logo()
print("done")
