"""Puts every text the code shows (I.tr("...")) into i18n/master.txt and all
language files, and fills in the translations from tools/tr/<lang>.json
({ English: translation }). A text without a translation stays English
(check.py wants no empty lines); a translation given later replaces it.
  python3 tools/merge_tr.py"""
import glob, json, os, re
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
I18N = os.path.join(ROOT, "i18n")
# new texts that mean the same as an older one: its translation is taken over
SAME = {"Screen Edges": "Screen edges", "Swap Windows": "Swap windows",
        "Drop a window onto another one.": "Drop a window onto another one",
        "Window Magnet": "Window magnet", "Snap Bar": "Snap bar",
        "Test on Screen": "Test on screen", "Main Window": "Main window"}

def lines(p): return open(p, encoding="utf-8").read().rstrip("\n").split("\n")
def code_texts():
    out = []
    files = sorted(glob.glob(os.path.join(ROOT, "package/contents/**/*.qml"), recursive=True) +
                   glob.glob(os.path.join(ROOT, "package/contents/**/*.js"), recursive=True))
    for p in files:
        for m in re.finditer(r'I\.tr\("((?:[^"\\]|\\.)*)"', open(p, encoding="utf-8").read()):
            t = m.group(1).replace('\\"', '"')
            if t not in out: out.append(t)
    return out

master_p = os.path.join(I18N, "master.txt")
master = lines(master_p)
new = [t for t in code_texts() if t not in master]
master += new
open(master_p, "w", encoding="utf-8").write("\n".join(master) + "\n")
idx = {t: i for i, t in enumerate(master)}
done = 0
for path in sorted(glob.glob(os.path.join(I18N, "*.txt"))):
    lang = os.path.basename(path)[:-4]
    if lang == "master": continue
    cur = lines(path)
    while len(cur) < len(master): cur.append(master[len(cur)])
    tp = os.path.join(ROOT, "tools", "tr", lang + ".json")
    tr = json.load(open(tp, encoding="utf-8")) if os.path.exists(tp) else {}
    for en, old in SAME.items():
        if en in idx and old in idx and cur[idx[en]] == en and cur[idx[old]] != old:
            cur[idx[en]] = cur[idx[old]]
    for en, t in tr.items():
        if en in idx and t and cur[idx[en]] == en:
            cur[idx[en]] = t; done += 1
    open(path, "w", encoding="utf-8").write("\n".join(cur) + "\n")
print("%d new texts, %d translations filled in" % (len(new), done))
