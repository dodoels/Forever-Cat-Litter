"""Brings the addon up to date with the game client and with wowsims Forever.

    python tools/sync_wowsims.py --sims "<path to a wowsims Forever checkout>"
                                 [--game "<World of Warcraft folder>"] [--check]

--game defaults to the WOW_DIR environment variable; without either the interface step is skipped.

What it does:
  1. Game version. Reads the launcher's .build.info (product "wowf"), turns the client version
     (1.60.1) into the interface number (16001 = major * 10000 + minor * 100 + patch) and writes
     it to the .toc and to the places that quote it (READMEs).
  2. Game data. Writes ForeverCatLitter/Core/GameData.lua from the sim:
       - spell rank IDs (sim/druid/spell_data_auto_gen.go) for every spell the hints use;
       - rotation numbers from the three APLs, looked up by the APL's own variable names
         (MAPPING below), so a renamed or removed variable fails loudly instead of drifting.
  3. Forms. Re-runs tools/gen_stances.py (Core/Stances.lua) on the same sim checkout.

With --check nothing is written; it exits 1 if anything would change (for a quick "are we behind?").
Prints a summary of what changed. The generated files carry the sim's commit, not a date, so a
re-run with no upstream change leaves git clean.
"""
import argparse
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADDON = os.path.join(ROOT, "ForeverCatLitter")
TOC = os.path.join(ADDON, "ForeverCatLitter.toc")
GAMEDATA = os.path.join(ADDON, "Core", "GameData.lua")
QUOTES = [  # files that quote the interface number, with the pattern around it
    (os.path.join(ROOT, "README.md"), r"(interface )(\d{5})"),
    (os.path.join(ROOT, "README.zh-CN.md"), r"(接口 )(\d{5})"),
]

# Spells the hints need, by their name in spell_data_auto_gen.go.
SPELLS = [
    "Rip", "Rake", "FerociousBite", "Shred", "Lacerate", "FaerieFire", "DemoralizingRoar",
    "Maul", "PrimalBite", "Enrage", "Barkskin", "FrenziedRegeneration", "Moonfire",
    "InsectSwarm", "Starfire", "Innervate", "EclipseTriggered", "NaturesGraceTriggered", "Pounce", "PounceBleed",
]

# Rotation numbers: (APL file, variable name in the APL) per addon setting. Seconds and percent
# signs are stripped. These names are the wowsims author's; when one disappears the run stops and
# the mapping must be revisited by hand against the new APL (see docs/game-data.md).
CAT = "ui/specs/druid/feralcat/apls/adaptive.apl.siml"
BEAR = "ui/specs/druid/feralbear/apls/adaptive.apl.siml"
BALANCE = "ui/specs/druid/balance/defaults.siml"
# The APLs are siml text since wowsims moved off JSON (2026-11): `var ${Name} = value` lines, then
# the priority list. The cat APL branches on Blood Frenzy (16958), which the addon can't read
# (passive talent, docs/api-notes.md). The two presets stay keyed on Shredding Attacks, which it can
# read, and take the numbers of the sim's two default builds (feralcat/presets.ts):
#   Cat / Shred    = "Cat" talents: Shredding Attacks 3, Blood Frenzy 2
#   Hybrid / Claw  = "Hybrid" talents: neither
#   Bite needs: CP >= minimum (4 with Blood Frenzy, 5 without), Rip >= its minimum, and energy
#   >= 45 with Clearcasting, else >= the target for the Blood Frenzy rank (75 / 85 / 65 at 0 / 1 /
#   2 points), or >= 60 ("Reduced") at 5 CP.
MAPPING = {
    "cat.shred.biteMinPoints": (CAT, "Bite minimum CP with Blood Frenzy"),
    "cat.shred.bite4": (CAT, "Bite energy target with two Blood Frenzy points"),
    "cat.shred.bite4cc": (CAT, "Bite energy target with Clearcasting"),
    "cat.shred.bite5": (CAT, "Reduced Bite energy target"),
    "cat.shred.bite5cc": (CAT, "Bite energy target with Clearcasting"),
    "cat.shred.power": (CAT, "Shifting Power energy ceiling"),
    "cat.shred.ripWindow": (CAT, "Bite minimum Rip remaining with Blood Frenzy"),
    "cat.claw.biteMinPoints": (CAT, "Bite minimum CP without Blood Frenzy"),
    "cat.claw.bite4": (CAT, "Bite energy target"),  # unused while biteMinPoints is 5
    "cat.claw.bite4cc": (CAT, "Bite energy target with Clearcasting"),
    "cat.claw.bite5": (CAT, "Reduced Bite energy target"),
    "cat.claw.bite5cc": (CAT, "Bite energy target with Clearcasting"),
    "cat.claw.power": (CAT, "Shifting Power energy ceiling"),
    "cat.claw.ripWindow": (CAT, "Bite minimum Rip remaining without Blood Frenzy"),
    "bear.barkskinHealth": (BEAR, "Barkskin health threshold"),
}
# Literals inside a priority line: (key, file, the action the line starts with, the comparison).
# The first match after the action is taken; a changed operator fails loudly, since the hint's
# band ("below" / "at or below") depends on it.
LITERALS = [
    ("bear.frenziedHealth", BEAR, "cast frenzied_regeneration", r"current_health_percent <= (\d+)%"),
    ("moonkin.innervateMana", BALANCE, "cast innervate", r"current_mana_percent < (\d+)%"),
]


def git_head(path):
    try:
        return subprocess.run(["git", "-C", path, "log", "-1", "--format=%h"], capture_output=True,
                              text=True, check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return "unknown"


# --------------------------------------------------------------------------------------------------
# Game version
# --------------------------------------------------------------------------------------------------
def client_version(game):
    path = os.path.join(game, ".build.info")
    with open(path, encoding="utf-8") as handle:
        header = handle.readline().rstrip("\n").split("|")
        names = [h.split("!")[0] for h in header]
        for line in handle:
            row = dict(zip(names, line.rstrip("\n").split("|")))
            if row.get("Product") == "wowf" and row.get("Version"):
                return row["Version"]
    raise SystemExit("no WoW Forever (product wowf) entry in " + path)


def interface_number(version):
    major, minor, patch = (int(x) for x in version.split(".")[:3])
    return major * 10000 + minor * 100 + patch


def sync_interface(game, write):
    version = client_version(game)
    interface = interface_number(version)
    changes = []
    toc = open(TOC, encoding="utf-8").read()
    current = int(re.search(r"^## Interface: (\d+)", toc, re.M).group(1))
    if current != interface:
        changes.append("toc Interface %d -> %d (client %s)" % (current, interface, version))
        if write:
            toc = re.sub(r"^## Interface: \d+", "## Interface: %d" % interface, toc, flags=re.M)
            open(TOC, "w", encoding="utf-8", newline="\n").write(toc)
    for path, pattern in QUOTES:
        if not os.path.exists(path):  # a quoted file may be absent
            continue
        text = open(path, encoding="utf-8").read()
        new = re.sub(pattern, lambda m: m.group(1) + str(interface), text, count=1)
        if new != text:
            changes.append("%s quotes interface %d" % (os.path.relpath(path, ROOT), interface))
            if write:
                open(path, "w", encoding="utf-8", newline="\n").write(new)
    return version, interface, changes


# --------------------------------------------------------------------------------------------------
# Game data
# --------------------------------------------------------------------------------------------------
def spell_ranks(sims):
    path = os.path.join(sims, "sim", "druid", "spell_data_auto_gen.go")
    text = open(path, encoding="utf-8").read()
    ranks = {}
    for name in SPELLS:
        match = re.search(r"^\s*" + name + r":\s*spelldata\.Ranked\(([\d,\s]+)\)", text, re.M)
        if not match:
            raise SystemExit("spell %s not found as spelldata.Ranked in %s" % (name, path))
        ranks[name] = [int(x) for x in match.group(1).replace(" ", "").split(",") if x]
    return ranks


def number(text):
    text = str(text).strip().rstrip("%")
    if text.endswith("s"):
        text = text[:-1]
    value = float(text)
    return int(value) if value == int(value) else value


def apl_variables(path):
    """The numeric `var ${Name} = value` lines of a siml file."""
    out = {}
    for line in open(path, encoding="utf-8"):
        match = re.match(r"\s*var \$\{(.+?)\} = (\S+)\s*$", line)
        if match:
            try:
                out[match.group(1)] = number(match.group(2))
            except ValueError:
                pass
    return out


def apl_literal(path, action, pattern):
    """The number in the first `pattern` of the priority line that starts with `action`."""
    lines = open(path, encoding="utf-8").read().splitlines()
    for index, line in enumerate(lines):
        if line.strip().startswith(action):
            block = [line]
            for more in lines[index + 1:]:
                stripped = more.strip()
                if not stripped or stripped.startswith(("///", "cast ", "group ", "#")):
                    break
                block.append(more)
            match = re.search(pattern, " ".join(block))
            if match:
                return number(match.group(1))
    return None


def rotation_numbers(sims, apls):
    def path(rel):
        own = os.path.join(apls, rel) if apls else None
        return own if own and os.path.exists(own) else os.path.join(sims, rel)

    cache, out, missing = {}, {}, []
    for key, (rel, name) in MAPPING.items():
        if rel not in cache:
            cache[rel] = apl_variables(path(rel))
        if name not in cache[rel]:
            missing.append("%s: variable '%s' not in %s" % (key, name, rel))
            continue
        out[key] = cache[rel][name]
    for key, rel, action, pattern in LITERALS:
        value = apl_literal(path(rel), action, pattern)
        if value is None:
            missing.append("%s: no `%s ... %s` in %s" % (key, action, pattern, rel))
        else:
            out[key] = value
    if missing:
        raise SystemExit("The APLs changed shape; update MAPPING in tools/sync_wowsims.py:\n  " + "\n  ".join(missing))
    return out


def lua_value(value):
    if isinstance(value, list):
        return "{ " + ", ".join(str(v) for v in value) + " }"
    return str(value)


def render(source, ranks, numbers):
    nested = {}
    for key, value in numbers.items():
        node = nested
        parts = key.split(".")
        for part in parts[:-1]:
            node = node.setdefault(part, {})
        node[parts[-1]] = value

    from notice import NOTICE_LINES
    lines = NOTICE_LINES + [
        "-- Generated by tools/sync_wowsims.py from %s. Do not edit by hand:" % source,
        "-- re-run the tool. Spell rank IDs from sim/druid/spell_data_auto_gen.go; rotation",
        "-- numbers from the APL variables named in the tool's MAPPING.",
        "local ADDON, ns = ...",
        "if not ns.isDruid then",
        "    return",
        "end",
        "",
        "ns.GameData = {",
        '    source = "%s",' % source,
        "    ranks = {",
    ]
    for name in SPELLS:
        lines.append("        %s = %s," % (name, lua_value(ranks[name])))
    lines.append("    },")

    def emit(node, indent):
        for key in sorted(node):
            value = node[key]
            if isinstance(value, dict):
                lines.append("%s%s = {" % (" " * indent, key))
                emit(value, indent + 4)
                lines.append("%s}," % (" " * indent))
            else:
                lines.append("%s%s = %s," % (" " * indent, key, lua_value(value)))

    emit(nested, 4)
    lines.append("}")
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--sims", required=True, help="a wowsims Forever checkout")
    parser.add_argument("--game", default=os.environ.get("WOW_DIR", ""), help="the WoW folder holding .build.info (default: $WOW_DIR)")
    parser.add_argument("--check", action="store_true", help="report only; exit 1 if anything would change")
    parser.add_argument("--apls", help="a folder holding APL files at their repository paths, read before --sims "
                                       "(an unmerged upstream change, or upstream's balance file)")
    parser.add_argument("--apls-label", help="what --apls holds, for the source line")
    args = parser.parse_args()
    write = not args.check

    changes = []
    if os.path.exists(os.path.join(args.game, ".build.info")):
        version, interface, toc_changes = sync_interface(args.game, write)
        print("client %s -> interface %d" % (version, interface))
        changes += toc_changes
    else:
        print("no .build.info at %s: interface left as it is" % args.game)

    # Named after the checkout (wowsimscn-forever is the reference, with our own changes).
    source = os.path.basename(os.path.normpath(args.sims)) + " " + git_head(args.sims)
    if args.apls:
        source += "; " + (args.apls_label or "APLs from " + os.path.basename(os.path.normpath(args.apls)))
    text = render(source, spell_ranks(args.sims), rotation_numbers(args.sims, args.apls))
    old = open(GAMEDATA, encoding="utf-8").read() if os.path.exists(GAMEDATA) else ""
    # The source line changes with every upstream commit; only report real data changes.
    strip = lambda s: "\n".join(l for l in s.splitlines() if "source" not in l and "Generated by" not in l)
    if strip(old) != strip(text):
        changes.append("Core/GameData.lua: spell ranks or rotation numbers changed")
    if write and old != text:
        open(GAMEDATA, "w", encoding="utf-8", newline="\n").write(text)

    stances = os.path.join(ADDON, "Core", "Stances.lua")
    before = open(stances, encoding="utf-8").read()
    if write:
        subprocess.run([sys.executable, os.path.join(ROOT, "tools", "gen_stances.py"), args.sims], check=True,
                       stdout=subprocess.DEVNULL)
        if open(stances, encoding="utf-8").read() != before:
            changes.append("Core/Stances.lua: form usability changed")

    print("source: " + source)
    if changes:
        print("changes:\n  " + "\n  ".join(changes))
    else:
        print("no changes")
    return 1 if (args.check and changes) else 0


if __name__ == "__main__":
    sys.exit(main())
