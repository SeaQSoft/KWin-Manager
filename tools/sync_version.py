"""The version lives in package/metadata.json only. This copies it into
ui/App.qml (shown in the editor). build.sh runs it before packing."""
import json, os, re
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "package")
v = json.load(open(os.path.join(ROOT, "metadata.json"), encoding="utf-8"))["KPlugin"]["Version"]
p = os.path.join(ROOT, "contents", "ui", "App.qml")
s = open(p, encoding="utf-8").read()
s2 = re.sub(r'(readonly property string version: )"[^"]*"', r'\1"%s"' % v, s)
if s2 != s:
    open(p, "w", encoding="utf-8").write(s2)
print("version", v)
