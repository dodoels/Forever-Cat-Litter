"""Builds the release zip for CurseForge (or any manual install).

    python tools/package.py

Writes dist/MiaoLitter-<version>.zip holding one folder, ForeverCatLitter/, ready to drop into
Interface/AddOns. LICENSE and NOTICE.md are copied into that folder inside the zip: the GPL asks
for the licence to travel with every copy. The version is read from the .toc.
"""
import os
import re
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADDON = "ForeverCatLitter"


def main():
    toc = open(os.path.join(ROOT, ADDON, ADDON + ".toc"), encoding="utf-8").read()
    version = re.search(r"^## Version: (.+)$", toc, flags=re.M).group(1).strip()
    os.makedirs(os.path.join(ROOT, "dist"), exist_ok=True)
    target = os.path.join(ROOT, "dist", "MiaoLitter-%s.zip" % version)
    count = 0
    with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as archive:
        for folder, _, files in os.walk(os.path.join(ROOT, ADDON)):
            for name in sorted(files):
                path = os.path.join(folder, name)
                archive.write(path, os.path.relpath(path, ROOT).replace(os.sep, "/"))
                count += 1
        for name in ("LICENSE", "NOTICE.md"):
            archive.write(os.path.join(ROOT, name), ADDON + "/" + name)
            count += 1
    print("wrote %s (%d files, %.1f MB)" % (target, count, os.path.getsize(target) / 1e6))


if __name__ == "__main__":
    main()
