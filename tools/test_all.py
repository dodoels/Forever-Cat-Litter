"""Everything to run before a push or a release, locally (owner, 2026-11-23: tests run here, not
on GitHub Actions, to save Actions minutes; the release workflow only packages and publishes).

    python tools/test_all.py            structure, translations, offline tests, every upgrade fixture
    python tools/test_all.py --save P   also upgrade a real saved-variables file (the owner's)
    python tools/test_all.py --jobs N   upgrade fixtures N at a time (default 2: the machine is shared)

Needs glua (gopher-lua) on PATH. Exits non-zero if anything failed.
"""
import argparse
import concurrent.futures
import glob
import os
import re
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RESULT = re.compile(r"(\d+) passed, (\d+) failed")


def run(cmd):
    proc = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace")
    return proc.returncode, (proc.stdout or "") + (proc.stderr or "")


def failed(code, out):
    m = RESULT.findall(out)
    return code != 0 or any(int(f) > 0 for _, f in m)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--save", action="append", default=[], help="a real ForeverCatLitter.lua to upgrade")
    ap.add_argument("--jobs", type=int, default=2)
    args = ap.parse_args()

    start = time.time()
    bad = []
    steps = [
        ("structure", [sys.executable, "tools/check.py"]),
        ("translations", [sys.executable, "tools/locales.py"]),
        ("offline tests", ["glua", "tests/run.lua"]),
        ("class gate", ["glua", "tests/run_other_class.lua"]),
    ]
    for name, cmd in steps:
        code, out = run(cmd)
        last = out.strip().splitlines()[-1] if out.strip() else ""
        if failed(code, out) or (name == "translations" and not re.search(r"zhCN: \d+ translated, 0 missing", out)):
            bad.append(name)
            print("FAIL  %s\n%s" % (name, out))
        else:
            print("ok    %-14s %s" % (name, last))

    upgrades = sorted(glob.glob(os.path.join(ROOT, "tests", "fixtures", "sv_*.lua"))) + args.save
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, args.jobs)) as pool:
        results = list(pool.map(lambda p: (p, run(["glua", "tests/run_upgrades.lua", p])), upgrades))
    for path, (code, out) in results:
        if failed(code, out):
            bad.append(os.path.basename(path))
            print("FAIL  upgrade %s\n%s" % (path, out))
    print("ok    upgrades       %d of %d files" % (len(upgrades) - sum(1 for p, r in results if failed(*r)), len(upgrades)))

    print("%s in %ds" % ("ALL PASSED" if not bad else "FAILED: " + ", ".join(bad), time.time() - start))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
