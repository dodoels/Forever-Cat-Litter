"""Builds the upgrade-test fixtures: the saved variables each released version leaves behind.

    python tools/make_fixtures.py [tag ...]      (default: every v* tag)

For each tag it checks the release out into a temporary git worktree, loads that release's addon
on the current mock client (tests/make_fixtures.lua), changes a spread of settings and writes
tests/fixtures/sv_<tag>.lua. tests/run.lua loads every fixture and checks the upgrade keeps the
player's settings and runs without errors. Run it after each release.
"""
import os
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FIXTURES = os.path.join(ROOT, "tests", "fixtures")
GLUA = os.path.join(os.path.expanduser("~"), "go", "bin", "glua")


def git(*args, **kw):
    return subprocess.run(["git", "-C", ROOT] + list(args), check=True, capture_output=True, text=True, **kw).stdout


def main():
    tags = sys.argv[1:] or [t for t in git("tag", "--list", "v*", "--sort=v:refname").split() if t]
    os.makedirs(FIXTURES, exist_ok=True)
    for tag in tags:
        tmp = tempfile.mkdtemp(prefix="fcl_" + tag + "_")
        work = os.path.join(tmp, "wt")
        git("worktree", "add", "--detach", work, tag)
        try:
            out = os.path.join(FIXTURES, "sv_%s.lua" % tag)
            glua = GLUA if os.path.exists(GLUA) or os.path.exists(GLUA + ".exe") else "glua"
            subprocess.run([glua, "tests/make_fixtures.lua", os.path.join(work, "ForeverCatLitter"), out], cwd=ROOT, check=True)
        finally:
            git("worktree", "remove", "--force", work)
    print("fixtures:", ", ".join(tags))


if __name__ == "__main__":
    main()
