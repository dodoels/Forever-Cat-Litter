# Specification

What the addon must do. Status column: **built** (code + offline tests), **verified** (seen
working in the Forever client, with the date). Nothing is verified yet; see `verification.md`.

## Owner's requirements (2026-11-16)

| # | Requirement | Where | Status |
|---|---|---|---|
| 1 | Resource bar: mana visible in every form; Bear shows background energy and rage; Cat shows energy, combo points and mana; Moonkin shows mana; caster shows mana and background energy | `ResourceBars.lua`, `ComboPoints.lua` | built |
| 2 | Reuse the native Cooldown Manager: main cooldowns above the bar, the rest below | `NativeCDM.lua`, `Cooldowns.lua` | built |
| 3 | Live count of how many more shapeshifts the mana pays for, and Shifting Power casts (Cat) | `ShiftCounter.lua` | built |
| 4 | Good-looking, fits any screen, in the spirit of the reference screenshots; ForeverAuras media | `Style.lua`, `Themes.lua`, `Media/` | built |
| 5 | Clear Clearcasting proc alert | `Clearcasting.lua` | built |
| 6 | Several styles: themes, layouts, deep customisation (position, icon style, texture, modules) | `Themes.lua`, `Options/` | built |
| 7 | i18n with native Chinese and English | `Locale.lua`, `Locales/` | built |
| 8 | Modern options UI in EllesmereUI's style | `Options/` | built |
| 9 | Works alongside EllesmereUI | `Modules/EllesmereUI.lua`, `NativeCDM.lua` | built |
| 10 | Replaces the native Cooldown Manager display | `NativeCDM.lua` | built |
| 11 | Cat rotation hints from the wowsims APL, not a scrolling queue: Rip / Rake expiring, Bite energy per combo points, Shifting Power energy ceiling, energy pooling; each switchable | `Hints.lua` | built |
| 12 | Icon based on the owner's cat photo, a tribute to Kuron, noted in the README | `tools/make_textures.py`, `README.md` | built |

## Behaviour by form

| Form | Main bar | Mana bar | Background energy | Combo points | Shift badge | Shifting Power badge | Hints |
|---|---|---|---|---|---|---|---|
| Caster | mana | – | yes | – | yes | – | – |
| Cat | energy | yes | – | yes | yes | yes (talent) | yes |
| Bear / Dire Bear | rage | yes | yes | – | yes | – | – |
| Moonkin | mana | – | off by default | – | yes | – | – |
| Travel / Aquatic | mana | – | off by default | – | yes | – | – |

Background energy only shows once Cat Form is known. Every cell is a setting.

## Layout

Blocks stack around the main bar, which is the anchor (`hud.order`, default top to bottom:
cooldowns top, hints, combo points, **main bar**, mana, background energy, cooldowns bottom). A
block that is hidden takes no room, and the main bar never moves when blocks come and go. The
shapeshift badges sit beside the bar group; the Clearcasting glow wraps it.

## Shapeshift counter

`count = floor(mana / cost)`. The shift cost is that of the form being counted: the current form
by default (shifting again into it is a powershift), Cat Form from caster, or a form the player
picks. Shifting Power's own cost is read separately. Counts above the configured maximum show as
`N+`. Zero is drawn in a warning colour.

## Clearcasting

Detected through the cost of an ability Clearcasting makes free (Shred/Claw/Rake in Cat,
Maul/Swipe in Bear, Wrath/Moonfire/Healing Touch otherwise). Shows glow, flash, timer line, icon,
optional sound. A refresh while it is already up cannot be seen; the timer counts from the first
proc and stops at 15 s or when the cost returns.

## Rotation hints (Cat Form)

Five fixed slots; a lit slot means its rule holds. Defaults are the *Cat / Shred* numbers from the
feral rotation summary in `game-data.md`; *Hybrid / Claw* is the other preset.

| Slot | Lit when | Notes |
|---|---|---|
| Rip | Rip on the target has ≤ `ripWindow` s left (glow on its timer icon); or, with *missing* on, in combat with 4+ combo points and no Rip showing | The timer icon covers the "missing" light while Rip is up |
| Rake | Rake has ≤ `rakeWindow` s left; or missing in combat | |
| Bite | combo points ≥ 4 and energy ≥ `bite4` (`bite4cc` with Clearcasting), or points = 5 and energy ≥ `bite5` (`bite5cc`) | Does not check Rip's time left (see limits) |
| Shifting Power | off cooldown, mana pays for it, energy ≤ `power` | |
| Pool | combo points ≥ 4 and energy < the lower Bite requirement | Never lit together with Bite |

Known limits, by design of the API: conditions that mix a debuff's time with power (e.g. "Bite
only while Rip has ≥ 3 s left") can't be combined, so the Bite and Pool slots ignore Rip; the
player reads the Rip slot next to them. The full wowsims APL adapts to talents and gear; the hints
use the published summary numbers and leave them editable.

## Cooldown rows

Per row: source (auto / native / custom), icon size, gap, icons per line, alignment, countdown
numbers, swipe, greyscale on cooldown, opacity ready / on cooldown, only-while-on-cooldown, tint
when unusable, and what to do with abilities of another form (show / dim / hide). Lists accept
spell IDs, `slot:13` / `slot:14` and `item:<id>`. Charges are not shown (no druid ability on
Forever has them).

## Class gate

Druid only. On any other class the addon creates no frame, registers no event, defines no slash
command and leaves its saved variables untouched.

## Cooldown conflict with EllesmereUI

When EllesmereUI's Cooldown Manager is loaded and at least one of our cooldown rows is on, a
prompt appears a few seconds after login (never in combat; it waits for combat to end) with three
choices, remembered per profile in `ellesmere.cdmChoice`:

| Choice | Effect |
|---|---|
| Use Cat Litter's rows (`ours`) | Disables the `EllesmereUICooldownManager` addon and reloads |
| Use EllesmereUI's bars (`theirs`) | Turns both of our rows off; the player places EllesmereUI's bars in its unlock mode |
| Keep both (`both`) | Changes nothing; the player arranges the two by hand |

It asks again only if the answer was `ours` and the module is loaded again, or from the button on
the EllesmereUI options page.

## Not in scope

- A buff tracker row (the native tracked-buff viewers can be left visible instead).
- Lacerate stacks, energy tick, swing timer, cast bar.
- Other classes.
