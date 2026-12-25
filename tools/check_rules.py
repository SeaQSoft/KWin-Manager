"""Checks the code rules of KWin Manager.

  python3 tools/check_rules.py           report only (exit 0)
  python3 tools/check_rules.py --strict  exit 1 when a rule is broken

Rules (hand-written code only; generated files are skipped):
  - QML file  <= 300 lines,  JS file <= 250 lines
  - function  <= 40 lines
  - line      <= 100 characters (a long text in quotes may go over)
  - KWin's Workspace is asked only in core/KWinAdapter.qml (its signals are
    followed in core/WindowHooks.qml)
  - no `var` in QML (const/let)
  - logging only through code/debug.js (D.error / D.info / D.quiet), no console.*;
    D.quiet always says why the error may be ignored
  - the names the script had before appear only in code/oldnames.js
  - every file says what it is for: a comment within its first 20 lines
  - no unused imports (`import "x.js" as X` / `.import ... as X` without any `X.`;
    a Qt/KDE module or folder none of whose types is used)
"""
import glob, os, re, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "package", "contents")
GENERATED = {"translations.js", "languages.js", "sources.js"}
MAX_FILE = {".qml": 300, ".js": 250}
MAX_FUNC, MAX_LINE = 40, 100
FUNC = re.compile(r"^\s*(?:function\s+(\w+)\s*\(|(\w+)\s*:\s*function\s*\(|on\w+\s*:\s*\{|(\w+)\s*\([^)]*\)\s*=>\s*\{)")


def functions(lines):
    """(name, first line, length) of every function, by brace counting."""
    out = []
    for i, line in enumerate(lines):
        m = FUNC.match(line)
        if not m or "{" not in line:
            continue
        name = next((g for g in m.groups() if g), line.strip().split(":")[0])
        depth, j = 0, i
        while j < len(lines):
            depth += lines[j].count("{") - lines[j].count("}")
            if depth <= 0 and j >= i:
                break
            j += 1
        out.append((name, i + 1, j - i + 1))
    return out


# the types each Qt/KDE module brings: an import none of them is used from is
# not needed (a folder import: none of the folder's own types is used)
MODULE_TYPES = {
    "QtQuick.Controls": r"\b(Label|Button|ToolButton|CheckBox|Switch|Slider|ComboBox|ScrollView|"
                        r"ScrollBar|TextField|TextArea|SpinBox|Popup|Menu|MenuItem|ItemDelegate|"
                        r"ToolTip|RadioButton|Frame|Pane|Control|AbstractButton|Dialog|Page|"
                        r"BusyIndicator|ProgressBar|Action|ButtonGroup|StackView|TabBar|TabButton|"
                        r"Drawer|Overlay|MenuSeparator|ToolBar|GroupBox|Container)\b",
    "QtQuick.Layouts": r"\b(RowLayout|ColumnLayout|GridLayout|StackLayout|Layout\.|LayoutMirroring)",
    "QtQml.Models": r"\b(ListModel|ListElement|ObjectModel|DelegateModel|Instantiator)\b",
    "QtCore": r"\b(Settings|StandardPaths)\b",
    "org.kde.kwin": r"\b(Workspace|KWin\.|ShortcutHandler|DBusCall|ScreenEdgeHandler|"
                    r"WindowThumbnail|DesktopThumbnail|Options|WindowFilterModel)\b",
    "QtQuick.Window": r"\b(Window|Screen)\b",
}


def unused_qml_imports(path, lines):
    body = re.sub(r"//[^\n]*", "", "\n".join(l for l in lines if not l.startswith("import ")))
    out = []
    for l in lines:
        m = re.match(r"^import ([\w.]+)(?: [\d.]+)?\s*$", l)
        if m and m.group(1) in MODULE_TYPES and not re.search(MODULE_TYPES[m.group(1)], body):
            out.append(m.group(1))
        m = re.match(r'^import "([^"]+)"\s*$', l)
        if m:
            folder = os.path.normpath(os.path.join(os.path.dirname(path), m.group(1)))
            types = [os.path.splitext(os.path.basename(f))[0] for f in glob.glob(folder + "/*.qml")]
            if os.path.isdir(folder) and not any(re.search(r"\b%s\b" % t, body) for t in types):
                out.append('"%s"' % m.group(1))
    return out


def main():
    strict = "--strict" in sys.argv
    files = sorted(glob.glob(ROOT + "/ui/**/*.qml", recursive=True) + glob.glob(ROOT + "/code/**/*.js", recursive=True))
    broken = 0
    for path in files:
        if os.path.basename(path) in GENERATED:
            continue
        rel = os.path.relpath(path, ROOT)
        lines = open(path, encoding="utf-8").read().split("\n")
        limit = MAX_FILE[os.path.splitext(path)[1]]
        notes = []
        if len(lines) > limit:
            notes.append("%d lines (max %d)" % (len(lines), limit))
        # a line that is long only because of one long text (a string) is fine
        long_lines = [n + 1 for n, l in enumerate(lines) if len(l) > MAX_LINE
                      and not re.search(r'"[^"]{40,}"', l)]
        if long_lines:
            notes.append("%d lines over %d chars (first: %d)" % (len(long_lines), MAX_LINE, long_lines[0]))
        if not rel.endswith(("KWinAdapter.qml", "WindowHooks.qml")):
            ws = [n + 1 for n, l in enumerate(lines) if re.search(r"\bWorkspace\.\w", l)
                  and not l.strip().startswith("//")]
            if ws:
                notes.append("asks Workspace directly (use the adapter), line %d" % ws[0])
        if path.endswith(".qml"):
            vs = [n + 1 for n, l in enumerate(lines) if re.search(r"(^|[\s(;{])var\s+\w", l)
                  and not re.search(r"property\s+var\b|readonly\s+property|^\s*signal\b", l)
                  and not l.strip().startswith("//")]
            if vs:
                notes.append("`var` in QML, line %d" % vs[0])
        text = "\n".join(lines)
        for l in lines:
            m = re.match(r'^\.?import (?:"[^"]+"|[\w.]+) as (\w+)\s*$', l)
            if m and not re.search(r"\b%s\." % m.group(1), text.replace(l, "")):
                notes.append("unused import %s" % m.group(1))
                break
        if path.endswith(".qml"):
            notes += ["unused import %s" % i for i in unused_qml_imports(path, lines)]
        if not rel.endswith("oldnames.js"):
            old = [n + 1 for n, l in enumerate(lines) if re.search(r"ksnap_?unity|kde_?snap_?layout", l, re.I)]
            if old:
                notes.append("an old name of the script, line %d" % old[0])
        if not any(l.strip().startswith("//") for l in lines[:20]):
            notes.append("no header comment (what is this file for?)")
        if not rel.endswith("debug.js"):
            cs = [n + 1 for n, l in enumerate(lines) if re.search(r"\bconsole\.\w+\(", l)
                  and not l.strip().startswith("//")]
            if cs:
                notes.append("console.* instead of debug.js, line %d" % cs[0])
            # an ignored error says why it may be ignored: D.quiet(area, why, err)
            qs = [n + 1 for n, l in enumerate(lines) if re.search(r'\bD\.quiet\("[^"]*",\s*\w+\)', l)]
            if qs:
                notes.append("D.quiet without a reason, line %d" % qs[0])
        big = [(n, a, l) for n, a, l in functions(lines) if l > MAX_FUNC]
        if big:
            worst = max(big, key=lambda f: f[2])
            notes.append("%d functions over %d lines (longest: %s, %d lines at %d)" % (len(big), MAX_FUNC, worst[0], worst[2], worst[1]))
        if notes:
            broken += 1
            print("%-28s %s" % (rel, "; ".join(notes)))
    print("== %d of %d files break a rule" % (broken, len([f for f in files if os.path.basename(f) not in GENERATED])))
    sys.exit(1 if strict and broken else 0)


if __name__ == "__main__":
    main()
