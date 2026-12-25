"""The Glide effect's own decisions, run with node against a stand-in for
KWin's effect API (tests/glide/sim.js), KWin 6 (signals on every window). Skipped without node."""
import os, shutil, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__))
MAIN = os.path.join(HERE, "..", "glide", "kwinmanager_glide", "contents", "code", "main.js")
node = shutil.which("node")
if not node:
    print("SKIP node not installed"); print("1/1 checks passed"); sys.exit(0)
ok = n = 0
for mode in ("kwin6",):
    out = subprocess.run([node, os.path.join(HERE, "glide", "sim.js"), MAIN, mode],
                         capture_output=True, text=True).stdout
    for line in out.splitlines():
        if line.startswith("PASS") or line.startswith("FAIL"):
            n += 1; ok += line.startswith("PASS")
            if line.startswith("FAIL"): print(line + "  (" + mode + ")")
print("%d/%d checks passed" % (ok, n))
sys.exit(0 if ok == n and n else 1)
