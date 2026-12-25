"""install.sh in a throw-away home with stand-ins for KDE's tools: the old
script goes only after the new one has taken everything over."""
import os, shutil, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
results = []
def check(name, ok, info=""):
    results.append(bool(ok))
    print(("PASS " if ok else "FAIL ") + name + ("  " + str(info) if not ok else ""))

PKG = """#!/bin/bash
echo "kpackagetool6 $*" >> "$HOME/log"
S="$HOME/.local/share/kwin/scripts"
[[ "$1 $2" == "--type KWin/Script" ]] || exit 0
[[ "$3" == --install ]] && mkdir -p "$S/kwinmanager"
[[ "$3" == --remove && -n "$4" ]] && rm -rf "$S/$4"
exit 0
"""
LOG = '#!/bin/bash\necho "$(basename "$0") $*" >> "$HOME/log"\n'

def run(ini, old=("ksnapunity",), args=()):
    home = tempfile.mkdtemp()
    os.makedirs(home + "/bin"); os.makedirs(home + "/.config")
    for tool, text in (("kpackagetool6", PKG), ("kwriteconfig6", LOG), ("qdbus6", LOG),
                       ("systemctl", LOG), ("sleep", "#!/bin/bash\n")):
        with open(home + "/bin/" + tool, "w") as f: f.write(text)
        os.chmod(home + "/bin/" + tool, 0o755)
    for o in old:
        os.makedirs(home + "/.local/share/kwin/scripts/" + o)
        open(home + "/.config/" + o + ".ini", "w").write("[%General]\nwindowGap=12\n")
    if ini: open(home + "/.config/kwinmanager.ini", "w").write("[%General]\n" + ini)
    p = subprocess.run(["bash", os.path.join(HERE, "..", "install.sh"), *args], capture_output=True, text=True,
                       env={"HOME": home, "PATH": home + "/bin:/usr/bin:/bin", "LANG": "C.UTF-8"})
    left = sorted(os.listdir(home + "/.local/share/kwin/scripts"))
    keeps = all(os.path.exists(home + "/.config/" + o + ".ini") for o in old)
    log = open(home + "/log").read()
    shutil.rmtree(home)
    return p, left, keeps, log

DONE = "migrateVersion=2\nmovedFrom=ksnapunity\noldKeysMoved=true\n"
p, left, keeps, log = run(DONE)
check("everything taken over: the old script is removed", p.returncode == 0 and left == ["kwinmanager"], (left, p.stderr))
check("its settings file stays", keeps)
check("the settings files are never written by kwriteconfig6", ".ini" not in log, log)
p, left, _, _ = run("migrateVersion=2\nmovedFrom=ksnapunity\n")
check("keys not moved yet: the old script stays", left == ["ksnapunity", "kwinmanager"] and "not removed yet" in p.stdout, (left, p.stdout))
p, left, _, _ = run("")
check("the new script never ran: the old one stays", "ksnapunity" in left, left)
p, left, _, _ = run("migrateVersion=2\n")
check("old script there but never used: removed", left == ["kwinmanager"], left)
p, left, _, _ = run(DONE, old=("ksnapunity", "kdesnaplayout"))
check("both old scripts are removed", left == ["kwinmanager"], left)
p, left, _, _ = run("migrateVersion=2\n", old=())
check("first installation", p.returncode == 0 and left == ["kwinmanager"], (left, p.stderr))
p, left, _, _ = run("", args=("--uninstall",))
check("--uninstall removes every name", p.returncode == 0 and left == [], (left, p.stderr))
p, left, _, log = run("migrateVersion=2\n", old=())
check("Glide is installed as a KWin effect", "--type KWin/Effect --install" in log, log)
check("Glide is not switched on without asking", "kwinmanager_glideEnabled true" not in log, log)
p, left, _, log = run("migrateVersion=2\n", old=(), args=("--glide-on",))
check("--glide-on switches Glide on", "kwinmanager_glideEnabled true" in log, log)
p, left, _, log = run("", args=("--uninstall",))
check("--uninstall removes Glide too", "--type KWin/Effect --remove kwinmanager_glide" in log, log)
print("%d/%d checks passed" % (sum(results), len(results)))
sys.exit(0 if all(results) else 1)
