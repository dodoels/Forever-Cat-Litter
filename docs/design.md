# Design

## HUD

Reference: the owner's five screenshots of feral WeakAuras (2026-11-16). What they share, and what
the HUD takes from them:

- A compact stack centred under the character: cooldown icons, combo point segments, one fat
  power bar with a centred number, a thin second bar under it, small icons below.
- Hard black one-pixel borders, flat or lightly shaded fills, no ornament.
- Red or warm combo points, orange/yellow energy, blue mana.
- Square badges at the ends of the bar carrying a number over a spell icon.

Rules the code follows:

- **The main bar is the anchor.** Blocks stack outward from it and collapse when hidden, so the
  bar never jumps when the form changes (`architecture.md`, "Blocks and layout").
- **One-pixel borders at any scale.** Border thickness is computed from the physical screen
  height and the frame's effective scale (`Style.Pixel`), and border textures opt out of pixel
  snapping.
- **Every surface is a panel** (backdrop + inner border) styled from the same five settings, so a
  theme changes the whole HUD consistently.
- **Words use the game's font, numbers use the chosen font**, so a Latin-only number font never
  breaks Chinese text.
- **Hints are places, not a queue.** A hint is a border on the cooldown icon it is about, plus
  marks on the main bar; no row of its own. Warm glow = act (Bite, Shifting Power, Primal Bite),
  red = a debuff about to run out, blue = wait (pool).
- **Screen sizes.** One `width` drives every bar; layouts (Compact 190, Classic 240, Wide 340)
  cover laptop to ultrawide; `scale` multiplies everything; position is an offset from the screen
  centre, so it holds across resolutions.

`docs/mockup.png` (from `tools/mockup.py`) draws the six themes from the same numbers.

## The bar group: fixed rows (2026-11-18)

The HUD must not move or resize when the form changes, while the player picks what to show:
a main resource, a second resource, background energy, an optional health bar, a swing timer. So
the bar group is a stack of **fixed rows**: each row the player switches on has the same height in
every form, and where a form has nothing for it, a dark bar (the theme's backdrop and border)
fills it, so the stack reads as one piece. Top to bottom (`hud.order`, movable on the General
page):

| Row | Cat | Bear | Caster / Travel | Moonkin | Empty in a form |
|---|---|---|---|---|---|
| cooldowns, top (`cdTop`) | castable icons | castable icons | castable icons | castable icons | one line, centred |
| combo points (`combo`) | points | - | - | - | dark bar (`combo.offForm`) |
| main bar (`primary`) | energy | rage | mana | mana | never empty |
| second row (`secondary`) | mana | mana + background energy, two halves | background energy | background energy (off by default) | dark bar (`secondary.empty`) |
| health (`health`, off by default) | health | health | health | health | never empty |
| swing (`swing`, own row by default) | swing | swing, orange with Maul queued | swing | - | empty strip |
| cooldowns, bottom (`cdBottom`) | icons, may wrap | | | | below the bars, so it may grow |

Why each choice:
- **Placeholders, not collapsing rows.** Collapsing an empty row would move everything under it
  on a shapeshift. The dark bar matches the other panels, so an empty slot looks deliberate.
- **The health bar has its own slot** under the second row: switching it on adds one row and
  never changes the others.
- **The swing timer has its own thin row at the bottom** (since 1.5.0). The main bar already
  carries the energy / rage marks and the GCD trail around its border; a swing line inside it too
  was crowded. The 1.3 look ("inside the main bar's bottom") stays as an option.
- **The shapeshift badges and Clearcasting arcs span the contiguous bar rows** (`Layout.barTop`,
  `barBottom`: combo, main bar, second row, health, swing), the same in every form.
- `tests/run.lua` ("bar group") checks every row and badge keeps its place in all five forms with
  every optional row on.
- **The cast bar is not a row.** It shows only while casting, so as a row it would either leave a
  hole most of the time or move things when it appears. It hangs under (or above) the whole HUD
  instead, taking no room (since 1.5.0). It is anchored to the HUD but parented to UIParent
  (scaled like the HUD), so it still shows when the HUD hides itself out of combat, without a
  target or while mounted: with "replace" it is the player's only cast bar (1.5.1).

## Themes

| Theme | Idea |
|---|---|
| Feral | The reference look: black borders, red points, warm energy. Default. |
| Ellesmere | Flat and dark with EllesmereUI's mint accent. |
| Blizzard | Stock bar texture and power colours, round points. |
| Midnight | Glassy bars, blues and violets, soft shadow. |
| Kitten | Pastels and paw-print points. |
| Mono | White on black, thin. |

## Options window

Modelled on EllesmereUI's panel, measured from its source and redrawn from scratch (no EllesmereUI
code or media; its licence reserves all rights).

| Element | Value |
|---|---|
| Window | 880 x 620, strata DIALOG, draggable by the header, Escape closes |
| Surfaces | panel 0.069 / 0.058 / 0.047; sidebar and header slightly darker; hairline borders white at 5–20% |
| Accent | EllesmereUI's `GetAccentColor()` when present and wanted, else the profile's accent (druid orange) |
| Header | 64 high: logo, title 20, subtitle 11 at 50%, 2px accent line |
| Sidebar | 190 wide, rows 32 high; selected = 3px accent bar + 12% accent wash; text 60% -> 100% |
| Preview strip | 44 high: Live / Cat / Bear / Caster / Moonkin, Clearcasting, Unlock |
| Rows | 34 high, alternating black at 10% / 20%; label left at 86%, control right |
| Section header | 11pt in the accent colour, 1px rule under it |
| Toggle | 36 x 18 pill, knob 14; off #444 at 65%, on accent at 80% |
| Slider | 170 x 4 track (white 16%), accent fill, 8 x 14 thumb, 50 wide value box; wheel and typing work |
| Dropdown | 230 x 22; menu of up to 12 rows of 22 with wheel scrolling; bar textures preview in the row |
| Colour | 36 x 18 swatch opening the game's colour picker |

EllesmereUI's panel is 1300 x 946 with a 295 sidebar and 50-high rows; ours is deliberately
smaller, because the HUD being configured sits in the middle of the screen and should stay
visible while the window is open.
