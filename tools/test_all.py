"""Everything to run before a push or a release, locally (owner, 2026-11-23: tests run here, not
on GitHub Actions, to save Actions minutes; the release workflow only packages and publishes).

    python tools/test_all.py            structure, translations, offline tests, every upgrade fixture
    python tools/test_all.py --save P   also upgrade a real saved-variables file (the owner's)
    python tools/test_all.py --jobs N   upgrade fixtures N at a time (default and at most 4)

The machine is shared, often with the game running (owner, 2026-12-24): everything runs at idle
priority, on the last four CPU threads only, one thread per test process. glua is a Go program and
would otherwise use every core for each process.

Needs glua (gopher-lua) on PATH. Exits non-zero if anything failed.
"""
import argparse
import concurrent.futures
import ctypes
import glob
import os
import re
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RESULT = re.compile(r"(\d+) passed, (\d+) failed")


THREADS = 4


def stay_light():
    """Idle priority and the last THREADS CPU threads; child processes inherit both."""
    os.environ["GOMAXPROCS"] = "1"
    cores = os.cpu_count() or 1
    keep = range(max(0, cores - THREADS), cores)
    if os.name == "nt":
        kernel = ctypes.WinDLL("kernel32", use_last_error=True)
        kernel.GetCurrentProcess.restype = ctypes.c_void_p
        kernel.SetPriorityClass.argtypes = [ctypes.c_void_p, ctypes.c_uint32]
        kernel.SetProcessAffinityMask.argtypes = [ctypes.c_void_p, ctypes.c_size_t]
        me = kernel.GetCurrentProcess()
        done = kernel.SetPriorityClass(me, 0x40) and kernel.SetProcessAffinityMask(me, sum(1 << c for c in keep))
        if not done:
            sys.exit("could not limit the CPU use; not running the tests")
    else:
        os.nice(19)
        if hasattr(os, "sched_setaffinity"):
            os.sched_setaffinity(0, keep)


def run(cmd):
    proc = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace")
    return proc.returncode, (proc.stdout or "") + (proc.stderr or "")


def failed(code, out):
    m = RESULT.findall(out)
    return code != 0 or any(int(f) > 0 for _, f in m)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--save", action="append", default=[], help="a real ForeverCatLitter.lua to upgrade")
    ap.add_argument("--jobs", type=int, default=THREADS)
    args = ap.parse_args()
    args.jobs = min(max(1, args.jobs), THREADS)
    stay_light()

    start = time.time()
    bad = []
    steps = [
        ("structure", [sys.executable, "tools/check.py"]),
        ("translations", [sys.executable, "tools/locales.py"]),
        ("offline tests", ["glua", "tests/run.lua"]),
        ("class gate", ["glua", "tests/run_other_class.lua"]),
    ]
    upgrades = sorted(glob.glob(os.path.join(ROOT, "tests", "fixtures", "sv_*.lua"))) + args.save
    # One pool for everything: the offline tests are the longest single run, so they start first.
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as pool:
        running = [(name, pool.submit(run, cmd)) for name, cmd in steps]
        upgrading = [(p, pool.submit(run, ["glua", "tests/run_upgrades.lua", p])) for p in upgrades]
        for name, job in running:
            code, out = job.result()
            last = out.strip().splitlines()[-1] if out.strip() else ""
            if failed(code, out) or (name == "translations" and not re.search(r"zhCN: \d+ translated, 0 missing", out)):
                bad.append(name)
                print("FAIL  %s\n%s" % (name, out), flush=True)
            else:
                print("ok    %-14s %s" % (name, last), flush=True)
        results = [(p, job.result()) for p, job in upgrading]
    for path, (code, out) in results:
        if failed(code, out):
            bad.append(os.path.basename(path))
            print("FAIL  upgrade %s\n%s" % (path, out))
    print("ok    upgrades       %d of %d files" % (len(upgrades) - sum(1 for p, r in results if failed(*r)), len(upgrades)))

    print("%s in %ds" % ("ALL PASSED" if not bad else "FAILED: " + ", ".join(bad), time.time() - start))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
