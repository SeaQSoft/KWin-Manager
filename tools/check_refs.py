"""Every `vm.<name>` in the editor views must exist on EditorModel.qml
(property, alias, function or signal) - QML would only notice at run time."""
import glob, os, re, sys
UI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "package", "contents", "ui")
model = open(os.path.join(UI, "EditorModel.qml"), encoding="utf-8").read()
have = set(re.findall(r"^    (?:readonly |required |default )*property \S+ (\w+)", model, re.M))
have |= set(re.findall(r"^    function (\w+)", model, re.M)) | set(re.findall(r"^    signal (\w+)", model, re.M))
bad = 0
for f in sorted(glob.glob(UI + "/**/*.qml", recursive=True)):
    if f.endswith("EditorModel.qml"):
        continue
    for n, line in enumerate(open(f, encoding="utf-8"), 1):
        code = line.split("//")[0] if not line.strip().startswith("//") else ""
        for m in re.finditer(r"(?<![\w.])vm\.(\w+)", code):
            if m.group(1) not in have:
                bad += 1
                print("%s:%d vm.%s" % (os.path.relpath(f, UI), n, m.group(1)))
print("== %d unknown vm references" % bad)
sys.exit(1 if bad else 0)
