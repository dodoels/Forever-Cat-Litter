"""Static checks on the addon's structure. Exits 1 on any problem.

    python tools/check.py [--tag v0.2.0]

  * every .lua file in the addon folder is listed in the .toc, and every listed file exists
  * every file except Core/Init.lua starts its code with the class gate
    (`if not ns.isDruid then return end`), so nothing runs on other classes
  * no Lua file has a texture path with a single backslash (an invalid escape in Lua)
  * every texture and font referenced under Media/ exists
  * with --tag: the tag matches `## Version` in the .toc
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADDON = "ForeverCatLitter"
BASE = os.path.join(ROOT, ADDON)
BS = chr(92)


def read(path):
    with open(path, encoding="utf-8") as handle:
        return handle.read()


def main():
    problems = []
    toc = read(os.path.join(BASE, ADDON + ".toc"))
    listed = [line.strip().replace(BS, "/") for line in toc.splitlines()
              if line.strip() and not line.startswith("#")]
    on_disk = []
    for folder, _, files in os.walk(BASE):
        for name in files:
            if name.endswith(".lua"):
                on_disk.append(os.path.relpath(os.path.join(folder, name), BASE).replace(os.sep, "/"))

    for path in listed:
        if not os.path.isfile(os.path.join(BASE, path)):
            problems.append("listed in the .toc but missing: " + path)
    for path in sorted(on_disk):
        if path not in listed:
            problems.append("not listed in the .toc (it would never load): " + path)
    if len(listed) != len(set(listed)):
        problems.append("a file is listed twice in the .toc")

    gate = re.compile(r"local ADDON, ns = \.\.\.\s*\nif not ns\.isDruid then\s*\n\s*return\s*\nend")
    for path in sorted(on_disk):
        text = read(os.path.join(BASE, path))
        if path != "Core/Init.lua" and not gate.search(text):
            problems.append("no class gate at the top: " + path)
        # "Interface\Buttons" with one backslash is an invalid escape; paths need two.
        for number, line in enumerate(text.splitlines(), 1):
            code = line.split("--", 1)[0]
            if re.search(r'"[^"]*[A-Za-z]' + BS * 2 + r'(?!' + BS * 2 + r'|n|"|t|[0-9])[A-Za-z]', code):
                problems.append("single backslash in a string: %s:%d" % (path, number))
        for match in re.finditer(r'(?:TEX|FONT) \.\. "([A-Za-z0-9_\-]+(?:\.[a-z]+)?)"', text):
            name = match.group(1)
            folder = "Textures" if "TEX .." in match.group(0) else "Fonts"
            candidates = [name] if "." in name else [name + ".tga", name + ".blp"]
            if not any(os.path.isfile(os.path.join(BASE, "Media", folder, c)) for c in candidates):
                problems.append("media file missing: Media/%s/%s (%s)" % (folder, name, path))

    # Calls that change things outside this addon. The owner's first rule: never break the player's
    # game setup. Each is allowed only where it is reviewed and tested (Options/Onboarding.lua: on
    # the player's choice, this character only, put back where possible); the rest never.
    allowed = {
        # Spell queue window (owner, 2026-12-07): SpellQueueWindow only, put back when switched
        # off and at logout (see SpellQueue.lua).
        "SetCVar": {"Options/Onboarding.lua", "Modules/SpellQueue.lua"},
        "DisableAddOn": {"Options/Onboarding.lua"},
        "EnableAddOn": {"Options/Onboarding.lua"},
        "SaveAddOns": {"Options/Onboarding.lua"},
        "ReloadUI": {"Options/Onboarding.lua", "Options/Pages.lua"},
        # The only Blizzard frame this addon touches: its cast events (see CastBar.lua).
        "PlayerCastingBarFrame": {"Modules/CastBar.lua"},
        # Shapeshift fix (owner, 2026-12-07): override bindings on its own hidden buttons only,
        # from secure snippets; never the player's saved bindings (see ShiftFix.lua).
        "SetBindingClick": {"Modules/ShiftFix.lua"},
        "ClearBindings": {"Modules/ShiftFix.lua"},
    }
    never = ["SetBinding(", "SetBindings", "SetOverrideBinding", "SaveBindings", "C_EditMode.", "ConsoleExec", "SetCVarBitfield", "SendChatMessage",
             "PickupAction", "PlaceAction", "Settings.SetValue", "DisableAllAddOns", "ResetCVars",
             # The game's own Cooldown Manager objects rebuild themselves when asked, tainted
             # (NativeCDM.lua, "The copy").
             "GetCooldownIDs", "GetDataProvider", "GetLayoutManager"]
    for path in sorted(on_disk):
        for number, line in enumerate(read(os.path.join(BASE, path)).splitlines(), 1):
            code = line.split("--", 1)[0]
            for name, files in allowed.items():
                if re.search(r"\b" + re.escape(name) + r"\b", code) and path not in files:
                    problems.append("%s outside its reviewed place: %s:%d" % (name, path, number))
            for name in never:
                if name in code:
                    problems.append("%s is never used (it changes the player's setup): %s:%d" % (name, path, number))

    # The licence notice on every Lua file (owner, 2026-11-25; tools/notice.py).
    import notice
    for path in notice.files():
        if not open(path, encoding="utf-8").read().startswith(notice.NOTICE):
            problems.append("no licence notice (run python tools/notice.py): " + os.path.relpath(path, BASE))

    version = re.search(r"^## Version: (.+)$", toc, flags=re.M)
    if not version:
        problems.append("no ## Version in the .toc")
    elif "--tag" in sys.argv:
        tag = sys.argv[sys.argv.index("--tag") + 1]
        if tag.lstrip("v") != version.group(1).strip():
            problems.append("tag %s does not match the .toc version %s" % (tag, version.group(1).strip()))

    for problem in problems:
        print("PROBLEM:", problem)
    print("%d files in the .toc, %d Lua files, %d problems" % (len(listed), len(on_disk), len(problems)))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
