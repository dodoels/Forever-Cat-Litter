# Forever Cat Litter

<img src="docs/logo.png" width="96" alt="Forever Cat Litter" />

A Druid HUD for **WoW Forever** (interface 16001). Resource bars in every form, combo points, a
shapeshift counter, a Clearcasting alert, cat rotation hints and cooldown rows that replace the
game's Cooldown Manager display. English and 简体中文 built in. [中文说明](README.zh-CN.md)

> **Status: 0.1.0, not yet verified in game.** The code passes its offline tests (a mock client
> with secret values), but nothing here has run in the real client yet. `docs/verification.md` is
> the checklist for the first in-game session.

## For Kuron

The cat in the icon is for **Kuron**, a contributor to the Druid Discord community who passed away
a year ago. Thank you for everything you gave to druids.

![Themes](docs/mockup.png)

*The six themes in Cat Form with the Classic layout. A drawing from the addon's own numbers
(`tools/mockup.py`), not a screenshot: icons are placeholders.*

## What it does

| | |
|---|---|
| **Resource bars** | The main bar follows the form: energy (Cat), rage (Bear), mana (everything else). A thin mana bar shows mana in Cat and Bear Form; a thin *background energy* bar shows the Cat Form energy waiting for you in Bear and caster form (as its own line or drawn behind the main bar). |
| **Combo points** | Five segments (square, soft, circle, diamond or paw), per-target as Forever counts them. |
| **Shapeshift counter** | How many more shapeshifts your mana pays for, and how many Shifting Power casts (Cat Form). Live in combat. |
| **Clearcasting alert** | Pulsing glow around the bars, a flash, a timer line, a large icon, an optional sound. Works in combat with no Cooldown Manager setup. |
| **Cat rotation hints** | Five fixed slots that light up: Rip / Rake about to expire (or missing), Bite's energy requirement met at 4 or 5 points, Shifting Power at or below its energy ceiling, and "pool energy". Not a scrolling queue. Each has a switch; numbers come in *Cat / Shred* and *Hybrid / Claw* presets and are editable. |
| **Cooldown rows** | Icons above and below the bars. By default they mirror the game's Cooldown Manager (Essential on top, Utility below) and hide its bars, so you keep choosing cooldowns in the game's own settings. Or use your own list: spell IDs, trinket slots. |
| **Themes and layouts** | Six themes (Feral, Ellesmere, Blizzard, Midnight, Kitten, Mono) and five layouts (Classic, Compact, Wide, Stacked, Underlay); every value stays editable. Bar textures and fonts from LibSharedMedia are offered when present. |
| **EllesmereUI** | Follows its accent colour, adds a page to its options, registers the HUD in its unlock mode, and leaves the game's cooldown bars alone when EllesmereUI's Cooldown Manager owns them. Fully standalone without it. |
| **Profiles** | Per character, with copy, reset, and text export / import (parsed, never executed). |

## Install

Copy the `ForeverCatLitter` folder into `World of Warcraft/_forever_/Interface/AddOns/`, or from a
checkout on Windows:

```powershell
powershell -ExecutionPolicy Bypass -File tools\install.ps1 -Game "C:\Program Files (x86)\World of Warcraft\_forever_"
```

Then `/reload`. Open the settings with `/fcl`.

## Commands

| Command | |
|---|---|
| `/fcl` | Open the settings |
| `/fcl unlock`, `/fcl lock` | Move the HUD |
| `/fcl preview cat\|bear\|caster\|moonkin\|off` | Show the HUD as it looks in a form, with sample values |
| `/fcl reset` | Reset the position |
| `/fcl status` | What the addon detected (Cooldown Manager, EllesmereUI, curves, last error) |
| `/fcl debug` | Toggle debug messages |

## How it works in combat

Forever uses the modern addon API, where power, cooldown timings and auras are *secret* in combat:
an addon can display them but not compare them. Everything here is built on that rule. Bars take
the raw values; counts and thresholds are step curves the game engine evaluates; debuff timers are
AuraContainer buttons the engine drives. `docs/api-notes.md` has the details and what is still
unverified.

## Development

```bash
glua tests/run.lua          # offline tests (Lua 5.1; gopher-lua works)
python tools/locales.py     # every string has a zhCN translation
python tools/make_textures.py   # regenerate textures and the logo
```

Start with `docs/spec.md`, `docs/architecture.md` and `docs/api-notes.md`.

## Credits and licence

GPL-3.0 (see `LICENSE`). Game data and rotation rules come from
[wowsims Forever](https://github.com/wowsims/forever). API research leans on
[Catnip](https://github.com/DurtsGaming/Catnip) by Durts,
[ForeverAuras](https://github.com/neroxrw/foreverauras),
[EllesmereUI](https://github.com/EllesmereGaming/EllesmereUI) and
[Lychee Dev](https://github.com/Follen/Lychee-Dev). Some textures and fonts are from ForeverAuras;
`NOTICE.md` lists every third-party file and its licence, including one open question.
