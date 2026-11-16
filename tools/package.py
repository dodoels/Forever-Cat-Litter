"""Builds the release zip for CurseForge (or any manual install).

    python tools/package.py            build dist/MiaoLitter-<version>.zip
    python tools/package.py --notes    print this version's section of CHANGELOG.md (release notes)

The zip holds one folder, ForeverCatLitter/, ready to drop into Interface/AddOns. LICENSE and
NOTICE.md are copied into that folder inside the zip: the GPL asks for the licence to travel with
every copy. The version is read from the .toc.
"""
import os
import re
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADDON = "ForeverCatLitter"


def version():
    toc = open(os.path.join(ROOT, ADDON, ADDON + ".toc"), encoding="utf-8").read()
    return re.search(r"^## Version: (.+)$", toc, flags=re.M).group(1).strip()


def notes(current):
    """The CHANGELOG.md section whose heading starts with this version."""
    text = open(os.path.join(ROOT, "CHANGELOG.md"), encoding="utf-8").read()
    sections = re.split(r"(?m)^## ", text)
    for section in sections[1:]:
        heading, _, body = section.partition("\n")
        if heading.strip().split(" ")[0] == current:
            return body.strip() + "\n"
    return "Version %s.\n" % current


def main():
    current = version()
    if "--notes" in sys.argv:
        sys.stdout.reconfigure(encoding="utf-8")
        sys.stdout.write(notes(current))
        return
    os.makedirs(os.path.join(ROOT, "dist"), exist_ok=True)
    target = os.path.join(ROOT, "dist", "MiaoLitter-%s.zip" % current)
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
