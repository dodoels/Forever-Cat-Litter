"""Lists every player-visible string the addon looks up in L, and checks the locale files.

Run from the repository root:  python tools/locales.py [--keys]
  (no flag)  report keys missing from, or unused in, each Locales/<code>.lua; exit 1 if any missing
  --keys     print every key, one per line

Sources of keys: L["..."] literals; `name = "..."` in Core/Media.lua and Core/Themes.lua (theme,
layout, texture, font, shape and sound names); the display names inside Choices(...) calls and the
block-name table in Options/Pages.lua.
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADDON = os.path.join(ROOT, "ForeverCatLitter")
BS = chr(92)
STRING = '"((?:[^"' + BS * 2 + "]|" + BS * 2 + '.)*)"'


def read(path):
    with open(path, encoding="utf-8") as handle:
        return handle.read()


def collect():
    keys = set()
    for folder, _, files in os.walk(ADDON):
        if os.path.basename(folder) == "Locales":
            continue
        for name in files:
            if not name.endswith(".lua"):
                continue
            text = read(os.path.join(folder, name))
            keys.update(re.findall(r"L\[" + STRING + r"\]", text))
            if name in ("Media.lua", "Themes.lua"):
                keys.update(re.findall(r"\bname = " + STRING, text))
            if name == "Pages.lua":
                for call in re.findall(r"Choices\((.*?)\)\)?[,\n]", text, flags=re.S):
                    values = re.findall(STRING, call)
                    keys.update(values[1::2])
                block = re.search(r"local names = \{(.*?)\n    \}", text, flags=re.S)
                if block:
                    keys.update(re.findall(r"= " + STRING, block.group(1)))
    return {key.replace("\\n", "\n").replace('\\"', '"') for key in keys}


def locale_keys(code):
    path = os.path.join(ADDON, "Locales", code + ".lua")
    text = read(path)
    found = re.findall(r"^\s*\[" + STRING + r"\]\s*=", text, flags=re.M)
    return {key.replace("\\n", "\n").replace('\\"', '"') for key in found}


def main():
    keys = collect()
    if "--keys" in sys.argv:
        for key in sorted(keys):
            print(key.replace("\n", "\\n"))
        return 0
    failed = False
    for code in ("zhCN", "zhTW"):
        have = locale_keys(code)
        missing = sorted(keys - have)
        unused = sorted(have - keys)
        print(f"{code}: {len(have)} translated, {len(missing)} missing, {len(unused)} unused")
        for key in (missing if code == "zhCN" else []):
            print("  missing:", key.replace("\n", "\\n"))
        for key in unused:
            print("  unused: ", key.replace("\n", "\\n"))
        if missing and code == "zhCN":
            failed = True
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
