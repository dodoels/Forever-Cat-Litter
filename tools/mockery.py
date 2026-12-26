"""Runs the addon in Addon Mockery Forever, a fake Forever client checked against Blizzard's API docs.

    python tools/mockery.py [--tool <its folder>] [--page <file.html>] [--addon <folder>]

The tool (github.com/Mortarworks/AddonMockeryForever, MIT) is not part of this repository: clone it,
run `node src/addonmock.js update-docs` in it once, and pass its folder or set ADDON_MOCKERY.
Needs Node.js. Its generic game is a mage; tests/mockery/ adds the druid and plays the session.
Exits non-zero on any problem. Like test_all.py it runs at idle priority on four CPU threads.
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from test_all import ROOT, stay_light  # noqa: E402


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--tool", default=os.environ.get("ADDON_MOCKERY"))
    ap.add_argument("--page", help="also write the page of screens here")
    ap.add_argument("--addon", default=os.path.join(ROOT, "ForeverCatLitter"), help="another copy, e.g. an older version")
    args = ap.parse_args()
    if not args.tool or not os.path.isfile(os.path.join(args.tool, "src", "addonmock.js")):
        sys.exit("Addon Mockery Forever not found: pass --tool or set ADDON_MOCKERY")
    tool = os.path.abspath(args.tool)
    generic = os.path.join(tool, "src", "generic")
    ours = os.path.join(ROOT, "tests", "mockery")
    stay_light()
    with tempfile.TemporaryDirectory() as tmp:
        with open(os.path.join(generic, "addonmock.json"), encoding="utf-8") as f:
            config = json.load(f)
        for name in config["mocks"]:
            shutil.copy(os.path.join(generic, name), tmp)
        for name in ("druid.lua", "scenario.lua"):
            shutil.copy(os.path.join(ours, name), tmp)
        config["mocks"].append("druid.lua")
        config.update(scenario="scenario.lua", live="scenario.lua")
        with open(os.path.join(tmp, "addonmock.json"), "w", encoding="utf-8") as f:
            json.dump(config, f)
        page = os.path.abspath(args.page) if args.page else os.path.join(tmp, "page.html")
        code = subprocess.run(["node", os.path.join(tool, "src", "addonmock.js"), os.path.abspath(args.addon),
                               "--test", tmp, "--no-art", "--chat", "--out", page], cwd=tmp).returncode
    sys.exit(code)


if __name__ == "__main__":
    main()
