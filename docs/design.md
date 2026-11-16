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
- **Hints are places, not a queue.** Five fixed slots; unlit slots stay faintly visible so the
  positions can be learned. Warm glow = act (Bite, Shifting Power), red = a bleed needs attention,
  blue = wait (pool).
- **Screen sizes.** One `width` drives every bar; layouts (Compact 190, Classic 240, Wide 340)
  cover laptop to ultrawide; `scale` multiplies everything; position is an offset from the screen
  centre, so it holds across resolutions.

`docs/mockup.png` (from `tools/mockup.py`) draws the six themes from the same numbers.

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
