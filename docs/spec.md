# Specification

What the addon must do. Status: **built** (code + offline tests), **verified** (seen working in
the Forever client by the owner, with the date). `verification.md` tracks what is still open.

## Owner's requirements

| # | Requirement | Where | Status |
|---|---|---|---|
| 1 | Resource bar: mana visible in every form; Bear shows background energy and rage; Cat shows energy, combo points and mana; Moonkin shows mana; caster shows mana and background energy | `ResourceBars.lua`, `ComboPoints.lua` | verified 2026-11-17 (background energy reads correctly) |
| 2 | Reuse the native Cooldown Manager's configuration: main cooldowns above the bar, the rest below | `NativeCDM.lua`, `Cooldowns.lua` | verified 2026-11-17 (reading works) |
| 3 | Live count of how many more shapeshifts the mana pays for, and Shifting Power casts (Cat) | `ShiftCounter.lua` | verified 2026-11-17 |
| 4 | Good-looking, fits any screen; ForeverAuras media | `Style.lua`, `Themes.lua`, `Media/` | built |
| 5 | Clear Clearcasting alert: bright blue bouncing art left and right | `Clearcasting.lua` | built |
| 6 | Themes, layouts, deep customisation | `Themes.lua`, `Options/` | built |
| 7 | Chinese and English | `Locale.lua`, `Locales/` | built |
| 8 | Modern options UI in EllesmereUI's style, also reachable from the game's AddOns settings | `Options/` | built |
| 9 | Works alongside EllesmereUI; turns its overlapping parts off on request, for this character only | `Modules/EllesmereUI.lua`, `Options/Onboarding.lua` | built |
| 10 | Replaces the native Cooldown Manager display (the player switches the game's own display off) | `NativeCDM.lua` | verified 2026-11-17 that addon-side hiding does not work; now read-only |
| 11 | Cat rotation hints, not a scrolling queue and not a separate row: borders on cooldown icons and marks on the energy bar, by combo points and talents | `Hints.lua` | built |
| 12 | Icon from the owner's cat photo, a tribute to Kuron | `tools/make_textures.py`, `README.md` | built |
| 13 | Druid only | class gate in every file | built |
| 14 | **The HUD must not move or resize when the form changes** | `Layout.lua`, `ResourceBars.lua`, `ComboPoints.lua`, `Cooldowns.lua` | built (tested offline: identical geometry in caster, cat, bear, moonkin) |
| 15 | Command `/miao`; author, links and "personal use" note | `Commands.lua`, `GamePanel.lua`, About page, README | built |
| 16 | Light on CPU and memory | see "Performance" | built |
| 17 | A settings tab for "when I cast X, play sound file Y" (.ogg / .wav / .mp3, path typed by the player, like ForeverAuras): add, pick a spell, set the sound, with a description; also when a cooldown is ready or the target starts casting (2026-12-04) | `CastSounds.lua`, Cast Sounds page | built |
| 18 | Bear and moonkin hints from the wowsims APLs, the same way as the cat ones (borders on icons, marks on the bar) | `Hints.lua` (aura timers), `HintsForms.lua` | built |
| 19 | Nicer cooldown icons: border, texture, and a round option | `Cooldowns.lua` (`StyleIcon`), `icons.*` | built |
| 24 | Swing timer for Cat, Bear and caster form, on by default; its own row at the bottom of the bars (or inside the main bar) | `Swing.lua` | built |
| 28 | A cast bar (EllesmereUI's went away with its Resource Bars) under or above the HUD, only while casting, taking no room; off by default (DB v8); when on, replaces the game's by default; shows even while the HUD hides itself | `CastBar.lua` | built; replace verified in game 2026-11-18 |
| 27 | Fixed rows in the bar group: placeholders where a form has nothing, a slot for the health bar, nothing moves on a shapeshift | `Layout.lua`, `ResourceBars.lua`, `Swing.lua`; design.md | built |
| 25 | GCD as a line running once around the main bar's border | `GcdBorder.lua` | built |
| 26 | Everything the addon draws can be switched off | every module has `enabled` (and per-form switches where it matters) | built |
| 21 | Background energy (Furor) visible in Travel Form too | `ResourceBars.lua`, `energy.showIn.travel` (default on) | built |
| 22 | Shapeshift costs follow everything that lowers them (talent, idol, on-use rune, sets) | `ShiftCounter.lua` | built |
| 23 | An optional health bar, off by default | `HealthBar.lua` | built |
| 29 | Five-second rule: the bar showing mana (main bar or second row) is shaded for five seconds after mana is spent, the shade withdrawing as the time passes; off by default, colour of its own | `FiveSecond.lua` | built |
| 30 | The Cooldown Manager's Tracked Buffs as a line of icons above the top cooldown row, following the Cooldown Manager only, plus entries added by spell ID; off by default; samples in preview mode | `Tracked.lua`, `NativeCDM.lua`; design.md, "Tracked buffs and tracked bars" | built, not yet seen in game |
| 31 | The Cooldown Manager's Tracked Bars as timer bars hanging under (or above) the HUD; off by default; samples in preview mode | `Tracked.lua`; design.md, same section | built, not yet seen in game |
| 20 | An X on Rip, Rake and Lacerate when the target is an elemental, undead or mechanical (no bleeds; one switch per type, on by default) | `Hints.lua` | built |

## Layout: nothing moves on a shapeshift

Blocks stack around the main bar, which is the anchor (`hud.order`, default top to bottom:
cooldowns top, combo points, **main bar**, second row, cooldowns bottom).

- The **main bar** has a fixed width and height.
- The **combo row** keeps its height in every form. Outside Cat Form the room is filled by a dark
  bar (default), or the five points empty and dimmed, or left as a gap (`combo.offForm`).
- The **second row** has one fixed height. Its content depends on the form (below).
- The **top cooldown row** is always a single line growing both ways from the centre, so its
  height never changes. Only its icons change.
- The **bottom cooldown row** may wrap to more lines; it grows away from the bars, so nothing
  above it moves.
- The shapeshift badges and the Clearcasting art are placed from the bar group's extent, which is
  therefore constant too.

## Behaviour by form

| Form | Main bar | Second row | Combo points | Shift badge | Shifting Power badge | Hints |
|---|---|---|---|---|---|---|
| Caster | mana | background energy | room kept, hidden | yes | – | – |
| Cat | energy | mana | shown | yes | yes (talent) | yes |
| Bear / Dire Bear | rage | mana over background energy (two halves) | room kept, hidden | yes | – | – |
| Moonkin, Travel | mana | background energy (off by default) | room kept, hidden | yes | – | – |

Background energy only shows once Cat Form is known. It can instead be drawn behind the main bar
(`energy.mode = "underlay"`).

## Shapeshift counter

Forms counted and their order: `shift.formShow` (each form on / off) and `shift.formOrder`. The big
cell is the current form (or `shift.target`); in caster form, or when the current form is off, the
first counted form of the order. The small cells are the other counted forms in order, so their
number is the same in every form.

`count = floor(mana / cost)`. The shift cost is that of the form being counted: the current form
by default (shifting again into it is a powershift), Cat Form from caster, or a form the player
picks. Shifting Power's own cost is read separately. Counts above the configured maximum show as
`N+`. Zero is drawn in a warning colour. One badge on each side of the bars by default.

Beside the shift badge sit smaller cells (`shift.showOthers`), one for each other form the druid
knows among Cat, Bear, Moonkin and Travel, each with its own count, stacked two high. Their number
is "forms known minus the one on the big badge", so it is the same in every form and the cells
don't move on a shapeshift; only which form each cell shows changes.

## Clearcasting

Detected through the cost of an ability Clearcasting makes free (Shred/Claw/Rake in Cat,
Maul/Swipe in Bear, Wrath/Moonfire/Healing Touch otherwise). Shows two blue arcs bouncing left
and right of the bars, a flash, a timer line, a large icon, an optional sound; a glow box around
the bars is available but off. A refresh while it is already up cannot be seen; the timer counts
from the first proc and stops at 15 s or when the cost returns.

## Rotation hints (Cat Form)

A hint is a border on the cooldown icon of the ability it concerns, so it only shows if that
ability is in a cooldown row (the player tracks Rip, Rake, Ferocious Bite and Shifting Power in
the game's Cooldown Manager). Numbers come from `game-data.md`.

| Hint | Shows | When |
|---|---|---|
| Rip, Rake | the debuff's time left on the icon; a red border | time left ≤ `ripWindow` / `rakeWindow` |
| Bite | a gold border | combo points ≥ 4 and energy ≥ the 4-point number, or 5 points and the 5-point number (lower numbers with Clearcasting) |
| Pool | a blue border on Bite | combo points ≥ 4 and energy below the lower Bite number |
| Shifting Power | a gold border | off cooldown, mana pays for it, energy ≤ the ceiling |
| Energy bar marks | a mark at the 4-point Bite number (appears at 4+ points), one at the 5-point number (at 5 points), one at Shifting Power's ceiling | Cat Form |

**Build.** `hints.preset`: `auto` (default) picks *Cat / Shred* when Shred costs less than its
base 60 energy (Shredding Attacks) and *Hybrid / Claw* otherwise; `shred` / `claw` force a set;
`custom` uses the profile's own numbers.

Limits set by the API: a debuff's time and power cannot be combined into one condition, so Bite
and Pool ignore Rip's time left (read the Rip icon next to them). The full wowsims APL adapts to
more talents, gear and fight length than these two sets.

**No bleeds.** When the target's creature type is Elemental, Undead or Mechanical (`UnitCreatureType`, type IDs 4 / 6 / 9, or the
localised name), a red X covers the Rip, Rake and Lacerate icons (`hints.showImmune`). wowsims only has a
manual "bleed immune" target option; these types are the owner's rule. Each type has its own
switch (`hints.immuneElemental` / `immuneUndead` / `immuneMechanical`, all on by default).

## Rotation hints (Bear and Moonkin Form)

From `feralbear/apls/adaptive.apl.json` and `balance/apls/default.apl.json` (wowsims Forever).
Each has a switch; each form has a master switch (`hints.bear.enabled`, `hints.moonkin.enabled`).

| Form | Hint | Shows | When (APL source) |
|---|---|---|---|
| Bear | Primal Bite | gold border | off cooldown and rage ≥ its cost |
| Bear | Maul | gold border | Maul affordable (and rage ≥ `maulRage`, the player's own floor, 0 by default; upstream PR 1256 dropped "Maul minimum rage"); while Primal Bite is ready, rage ≥ Maul + Primal Bite ("Maul leaves rage for a nearby Primal Bite"). Only while Maul is not queued and the target is a living enemy |
| Bear | Maul queued (`maulQueued`) | green check | Maul is the current spell (`IsCurrentSpell`), target a living enemy |
| Bear | Enrage | gold border | off by default (upstream PR 1256: Enrage is prepull only). When on: off cooldown, Lacerate known and rage below Lacerate's cost |
| Bear | Lacerate | time left, red border | ≤ `lacerateWindow` (3 s, "Lacerate refresh window") |
| Bear | Faerie Fire, Demoralizing Roar | time left (anyone's), red border | ≤ `debuffWindow` |
| Every form | Faerie Fire (`hints.faerieFireIn`, Bear: `bear.faerieFire`) | time left (anyone's), red border | ≤ `bear.debuffWindow` |
| Every form | Faerie Fire's own cooldown number (`hints.faerieFireCooldown`) | middle (default), small at the bottom, or hidden | while the timer is on the icon; not seen in game yet |
| Bear | Attack power reduction (`forceRoar`, off by default) | its own icon in the top cooldown row, or in place of the player's Roar icon: longest time left (anyone's), red while an enemy target has none | works without the master switch |
| Bear | Greater Stoneshield Potion (`stoneshieldTimer`, off by default) | its own icon in the top cooldown row: armor buff (17540) time left, dim while it is not up | works without the master switch |
| Bear | Barkskin / Frenzied Regeneration | gold border | off cooldown and health ≤ 60% / ≤ 28% |
| Bear | rage bar marks | Maul threshold, Primal Bite cost | |
| Moonkin | Moonfire, Insect Swarm | time left, red border | ≤ `dotWindow` (APL recasts when gone) |
| Moonkin | Eclipse | gold border on Starfire | while the Eclipse buff (408255) is up |
| Moonkin | Innervate | gold border | off cooldown and mana ≤ 40% |
| Moonkin | mana bar mark | Innervate threshold | |
| Every form, with `icons.allForms` (off by default), or `icons.allFormsBattleground` while `IsInInstance()` says `pvp` | every timer above, plus the player's own Regrowth and Rejuvenation on the player | time left, red border | both rows also show every tracked ability, undimmed; Eclipse and the gold borders keep to their form |

Left out: the APL's target count (Swipe priority with 2-3 targets, Hurricane at 4+), "missing
debuff" prompts (an AuraContainer can show an aura that is there, not one that is not), Lacerate
stacks, and fight-length rules (Innervate below 70% in long fights).

## Cooldown rows

Source per row: the game's Cooldown Manager (Essential → top, Utility → bottom), a custom list, or
automatic. Abilities the current form cannot cast (from the game data, `Core/Stances.lua`) are
hidden in the top row and dimmed in the bottom row by default. Per row: icon size, gap, source,
off-form handling; bottom row also icons per line and alignment. For both rows at once: countdown
numbers, swipe, greyscale on cooldown, opacities, only-while-on-cooldown, tint when unusable. Lists accept spell IDs, `slot:13` / `slot:14` and
`item:<id>`.

Icon look (`icons.*`, one setting for every icon on the HUD: both cooldown rows, the shapeshift
counter cells and the Clearcasting icon; on the General and Appearance page): shape square / rounded / circle (a mask on the icon, a plate in
the border colour behind it, the same shape as the cooldown swipe; hint borders follow the shape),
an overlay (shaded edges, gloss, both), an own border size and colour, and the swipe's darkness.
A shaped Clearcasting icon glows with the ring of its shape instead of the square glow box.

The addon does not hide the game's own Cooldown Manager display; the player switches it off in
the game's settings, and the tracked list stays readable.

## Cast sounds

A list of rules in `sounds.rules`, each: on/off, a spell (every rank counts, matched by name), a
sound file path, when (cast succeeds, or cast / channel starts), a sound channel (Master, SFX,
Dialog, Ambience, Music) and a free-text note. A master switch turns them all off.

- The path is relative to the game folder (`_forever_`), e.g.
  `Interface\AddOns\MiaoSounds\rip.ogg`; a full Windows path is cut to the part from
  `Interface\`, forward slashes become backslashes. Only `.ogg`, `.wav` and `.mp3` are accepted.
- The page lists every rule with a Test button, up / down and delete; "Add" appends an empty rule.
  The spell is picked from the druid spells the character knows (from the game data, shapeshift
  forms included) or typed as an ID or a name.
- A rule plays at most once per 0.15 s, so a start and a channel start, or a doubled event, don't
  stack. Casts whose spell ID is secret are ignored.
- The sound files are the player's own; the addon ships none.

## The Cooldown Manager's sounds

`sounds.inheritCDM`, off by default, first on the Sound Settings page (owner, 2026-12-25). Plays the
sound alerts, text to speech included, that the player set in the game's Cooldown Manager, for every
list the game isn't showing; a shown list plays its own. Limits, told on the page: a spoken alert for
a buff that isn't cast by the player (Clearcasting aside), or for any aura's end, needs readable auras
(out of combat); "about to run out" can't be played. A sound on the player's debuff follows the cast,
so it also plays on a refresh or a miss; the end of a debuff can be another druid's. Glows are not
covered.

## Class gate

Druid only. On any other class the addon creates no frame, registers no event, defines no slash
command and leaves its saved variables untouched.

## Welcome

A "Welcome" page opens first in the settings: what Miao Litter is, that nearly everything can be
changed, buttons to the theme / layout, the mover and the cooldown setup, and a tip to install a
SharedMedia addon (LibSharedMedia textures and fonts appear in the Appearance lists). The voice is
the addon's own: cosy and a little playful (owner, 2026-11-18).

## Onboarding (first login)

Miao Litter does the job of the game's Cooldown Manager display and of EllesmereUI's Cooldown
Manager and Resource Bars. A few seconds after login (never in combat), if any of those is on for
this character, one prompt lists them with three choices (`onboarding`): turn them off, not now
(asks next login), keep them and don't ask.

**Everything is for this character only** (owner's rule, 2026-11-18: no support nightmares from
changing other characters' setups):
- EllesmereUI parts are disabled with this character's key in the addon list, saved, and read back
  before the reload. Our EllesmereUI page and EllesmereUI's own options page (our plugin) have a
  switch for each part, also per character.
- The game's display (`native.hide`) is switched off at this druid's login and put back at logout
  and reload; the Cooldowns page has the switch. Not while EllesmereUI's Cooldown Manager is
  loaded (it needs the game's viewers).

"Done" asks again if one of them comes back; "never" never. The prompt opens with a welcome and
ends with the SharedMedia tip. With nothing to turn off, a first login gets a short welcome
instead, once per account (`global.welcomed`), with buttons to open the settings or close.

## Tracking reminder

The rows and hints come from the game's Cooldown Manager. After the onboarding prompt, abilities
the hints sit on that the character knows **and the Cooldown Manager can track** (its Essential /
Utility catalogue, as its own settings list them) but no row shows are named, with a button to
the Cooldown Manager settings. Instant abilities without a cooldown (Ferocious Bite, Maul,
Moonfire) are not in the catalogue and are never asked for. "Not now" asks next login; "Don't
remind me" turns it off (`native.setupReminder`, also on the Cooldowns page, which lists the
missing ones too).

## Settings entry points

`/miao` (and `/miao unlock`, `lock`, `preview <form>`, `reset`, `status`, `debug`); a page under
Esc → Options → AddOns with the main switches and a button to the full window; a page inside
EllesmereUI's options when it is installed.

## Performance

- Event-driven; no per-frame work while idle. The only `OnUpdate` runs while Clearcasting is up;
  the only ticker (0.2 s) runs while a background-energy bar is visible.
- Bursty events (`SPELL_UPDATE_COOLDOWN`) set a dirty flag and are handled once per frame through
  functions created once; nothing is allocated per event.
- Tables are built on form or settings changes, not on power updates.
- Curves are cached by their numbers and rebuilt only when cost or maximum power changes.
- Nothing is created for non-druids.

## Not in scope

A buff tracker row, Lacerate stacks, energy tick, swing timer, cast bar, charges, other classes.
