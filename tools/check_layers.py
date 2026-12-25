"""R3: every part gets only what it needs - no all-purpose `app`.

  python3 tools/check_layers.py           report (exit 0)
  python3 tools/check_layers.py --strict  exit 1 when a rule is broken

Layers (a part may only depend on parts of its own layer or below):
  0 base      KWin, kwinrc, settings, screen state, holding windows, colors
  1 features  magnet, screen edges, snap bar, swapping, automatic tiling
  2 control   drag machine, window hooks, keys, editor window, quick menu, migration
  3 root      App.qml - only puts the parts together, no logic of its own

Rules:
  - a part declares what it needs as `required property <type> <name>`
  - those names must belong to the same layer or a lower one (DEPS below)
  - a part in DONE has no `app` any more (no `required property var app`, no `app.`)
  - nobody sets another part's properties (`x.y.z = ...` on another part)
  - no rings: A needs B needs ... needs A (by the types of `required property`)
  - no part needs a view (ui/view/)
DONE grows step by step (R3.2 base, R3.3 features, R3.4 tiling, R3.5 control).
"""
import glob, os, re, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "package", "contents", "ui")

# file -> layer
LAYER = {
    "SettingsStore": 0, "KwinConfig": 0, "KWinAdapter": 0, "ScreenState": 0, "WindowHolder": 0,
    "ColorScheme": 0, "DecorationReader": 0, "KdeOptions": 0, "LayoutStore": 0,
    "ShortcutService": 0, "SnapMemory": 0, "PlasmaScript": 0, "Modes": 0, "DragContext": 0,
    "PreviewState": 0, "Snapper": 0, "GlideLink": 0,
    "MagnetController": 1, "EdgeController": 1, "SnapBarController": 1, "SwapController": 1,
    "Tiler": 1, "TileLayouts": 1, "TileActions": 1, "TileResize": 1, "TileAnimator": 1,
    "KwinTiles": 1, "TileWatch": 1, "SwapByKey": 1, "TileFloating": 1, "PickerController": 1,
    "SnapTiles": 1,
    "DragMachine": 2, "WindowHooks": 2, "CommandRouter": 2, "EditorWindow": 2,
    "QuickSettingsSync": 2, "Migration": 2, "KeyMigration": 2, "ResizeFlow": 2,
}
# dependency name (as used in `required property ... <name>`) -> layer it lives in
DEPS = {
    "configHome": 0, "dataHome": 0, "settings": 0, "kwinrc": 0, "adapter": 0, "screen": 0, "holder": 0, "colors": 0,
    "deco": 0, "kde": 0, "layouts": 0, "shortcuts": 0, "snaps": 0, "layoutModel": 0,
    "modes": 0, "dragInfo": 0, "preview": 0, "snapper": 0, "motion": 0, "glide": 0,
    "magnet": 1, "edges": 1, "bar": 1, "swap": 1, "tiling": 1, "tiler": 1, "picker": 1, "syncTiles": 1,
    "drag": 2, "commands": 2, "editor": 2, "quick": 2, "migration": 2, "keyMigration": 2, "dialog": 2,
    "app": 3,
}
# parts that are finished: no `app` any more
DONE = {"PlasmaScript", "SettingsStore", "WindowHolder", "TileAnimator", "ShortcutService", "ColorScheme",
        "KwinConfig", "KWinAdapter", "ScreenState", "SnapMemory", "DecorationReader", "KdeOptions",
        "LayoutStore", "Modes", "DragContext", "MagnetController", "EdgeController",
        "SwapController", "SnapBarController", "Tiler", "TileLayouts", "TileActions",
        "TileResize", "KwinTiles", "TileWatch", "SwapByKey", "TileFloating", "DragMachine", "WindowHooks", "CommandRouter",
        "EditorWindow", "QuickSettingsSync", "Migration", "KeyMigration", "PreviewState", "Snapper", "ResizeFlow", "GlideLink", "PickerController", "SnapTiles"}

REQ = re.compile(r"^\s*required property \S+ (\w+)", re.M)
APP_USE = re.compile(r"(?<!\w)app\.")       # also `tiler.app.` and the like
FOREIGN_SET = re.compile(r"(?<![\w.])(?:app\.)?(magnet|edges|bar|swap|drag|tiling|tiler|quick|commands"
                         r"|editor|adapter|holder|screen)\.(\w+)\s*=(?!=)")


def check(path):
    name = os.path.splitext(os.path.basename(path))[0]
    src = open(path, encoding="utf-8").read()
    code = "\n".join(l for l in src.split("\n") if not l.strip().startswith("//"))
    notes = []
    layer = LAYER[name]
    own = set(re.findall(r"^\s*id: (\w+)", code, re.M))
    for dep in REQ.findall(code):
        if dep in ("modelData", "index"):           # a delegate's own data
            continue
        if dep not in DEPS:
            notes.append("unknown dependency '%s' (add it to DEPS)" % dep)
        elif DEPS[dep] > layer and not (dep == "app" and name not in DONE):
            notes.append("needs '%s' from a higher layer" % dep)
    if name in DONE:
        if re.search(r"required property var app\b", code) or APP_USE.search(code):
            notes.append("done, but still uses `app`")
    for dep in re.findall(r"required property var (\w+)", code):
        if dep not in ("modelData", "index"):
            notes.append("'%s' has no type (required property <Type> %s)" % (dep, dep))
    if name != "SnapMemory" and "snaps.records" in code:
        notes.append("uses snaps.records directly (use get/set/remove)")
    # `app` on its own (not only `app.`) - e.g. a leftover `if (!app)`
    bare = re.sub(r'"[^"\n]*"', '""', code)
    bare = re.sub(r"//[^\n]*", "", bare)                 # comments at the end of a line
    if name in DONE and re.search(r"(?<![\w.])app(?![\w:])", bare):
        notes.append("still mentions `app`")
    for m in FOREIGN_SET.finditer(code):
        if m.group(1) not in own:                   # its own properties are fine
            notes.append("sets another part's property %s.%s" % (m.group(1), m.group(2)))
    return name, notes, len(APP_USE.findall(code))


TYPED = re.compile(r"^\s*required property (\w+) \w+", re.M)


def part_graph(files):
    """part -> the parts it needs (by type)."""
    graph = {}
    for path in files:
        name = os.path.splitext(os.path.basename(path))[0]
        graph[name] = {t for t in TYPED.findall(open(path, encoding="utf-8").read())
                       if t in LAYER}
    return graph


def rings(graph):
    """every ring once, as 'A -> B -> A'."""
    found, seen = [], set()
    def walk(node, path):
        for nxt in sorted(graph.get(node, ())):
            if nxt in path:
                ring = path[path.index(nxt):]
                key = frozenset(ring)
                if key not in seen:
                    seen.add(key)
                    found.append(" -> ".join(ring + [nxt]))
            else:
                walk(nxt, path + [nxt])
    for start in sorted(graph):
        walk(start, [start])
    return found


def parts_with_views(files):
    views = {os.path.splitext(os.path.basename(p))[0]
             for p in glob.glob(ROOT + "/view/*.qml")}
    bad = []
    for path in files:
        name = os.path.splitext(os.path.basename(path))[0]
        used = set(TYPED.findall(open(path, encoding="utf-8").read())) & views
        if used and name != "EditorWindow":        # the editor window opens its dialog
            bad.append("%s needs the view %s" % (name, ", ".join(sorted(used))))
    return bad


def views_with_app():
    """Views get a view model (EditorModel) or typed parts - never `app`."""
    bad = []
    for path in sorted(glob.glob(ROOT + "/**/*.qml", recursive=True)):
        name = os.path.splitext(os.path.basename(path))[0]
        if name in LAYER or name in ("App", "main"):
            continue
        code = re.sub(r'"[^"\n]*"|//[^\n]*', "", open(path, encoding="utf-8").read())
        if re.search(r"(?<![\w.])app(?![\w:])|\bonAppChanged\b", code):
            bad.append(name)
    return bad


def main():
    strict = "--strict" in sys.argv
    files = [p for p in glob.glob(ROOT + "/**/*.qml", recursive=True)
             if os.path.splitext(os.path.basename(p))[0] in LAYER]
    broken, left, todo = 0, 0, []
    for path in sorted(files):
        name, notes, uses = check(path)
        if name not in DONE:
            left += uses
            if notes: todo.append("%s (%d)" % (name, len(notes)))
            continue
        if notes:                                   # finished parts must stay clean
            broken += 1
            print("%-22s %s" % (name, "; ".join(notes[:3])))
    for ring in rings(part_graph(files)):
        broken += 1
        print("ring: " + ring)
    for note in parts_with_views(files):
        broken += 1
        print(note)
    for name in views_with_app():
        broken += 1
        print("%-22s view still mentions `app`" % name)
    if "-v" in sys.argv and todo:
        print("still to do: " + ", ".join(todo))
    print("== %d of %d parts done, %d uses of `app` left, %d done parts break a rule"
          % (len(DONE), len(LAYER), left, broken))
    sys.exit(1 if strict and broken else 0)


if __name__ == "__main__":
    main()
