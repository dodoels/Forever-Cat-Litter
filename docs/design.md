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

## Tracked buffs and tracked bars (built 2026-12-03, not yet seen in game)

The game's Cooldown Manager has four lists: Essential and Utility (cooldown icons), **Tracked
Buffs** (icons that show while an aura is up) and **Tracked Bars** (the same as timer bars). The
HUD shows the first two as its cooldown rows. Players asked for Eclipse and Nature's Grace with
their charges, and for item procs such as the Manual Crowd Pummeler's haste (2026-12-01); the
owner's answer (2026-12-03): the other two lists become part of the HUD too, off by default, with
their own settings (`Modules/Tracked.lua`). `docs/mockup-layout.png` shows where they go.

Where they go, and why there:

| Block | Place | Why |
|---|---|---|
| Tracked buffs (`buffs`) | one line of small icons **above the top cooldown row**: the outermost block at the top of the stack | Buffs come and go, so the line is often partly empty. At the outer edge an empty line costs nothing and moves nothing; between the bars it would read as a hole. Smaller icons (26 against 36) keep the cooldown row the visual centre. |
| Tracked bars (`bars`) | timer bars **hanging under the HUD**, below the bottom cooldown row and the cast bar's place, growing downwards | The list has no fixed length. Like the cast bar it takes no room in the stack and grows away from the bars, so nothing above it moves. |

Both can be moved: the buffs line anywhere in the block order (General page), and both by their
own horizontal and vertical offsets, as the cooldown rows can; the bars can also hang above the
HUD and grow upwards. The sides of the bar group stay with the shapeshift badges and the
Clearcasting arcs. A saved block order from before gets the buffs line on top; with the block off
it has no height, so nothing changes for a player who updates.

What they show:

- **The Cooldown Manager is the source** (the rule the cooldown rows follow): what the player
  ticks under Tracked Buffs / Tracked Bars in the game's settings shows here.
- **Nothing is built in.** A first build offered Eclipse and Nature's Grace whether or not the
  Cooldown Manager listed them; the owner took that out the same day (2026-12-03): the cooldowns
  and the buffs follow the Cooldown Manager alike, and the player ticks Eclipse there.
- **Anything else is added by the player** by spell ID (an item's on-use or proc, such as the
  Manual Crowd Pummeler), and can be removed on the same page. Nothing from items or trinkets is
  built in: there are too many, and a profile string shares a list.
- Any entry can be hidden on our page without touching the game's settings.
- Only the player's own buffs. Debuffs on the target from those lists are not shown: Rip, Rake,
  Lacerate and the others already have their timers on the cooldown icons.

Settings: a page each, "Buffs" and "Tracked Bars" (owner, 2026-12-04), so the Cooldowns page stays
readable. Like the Cooldown Manager (scanUnits = { "player", "target" }), each block shows the
player's helpful auras and then the player's own harmful auras on the target (owner, 2026-12-04),
so Moonfire or Demoralizing Roar ticked there show too. In Chinese the names follow the game's: 追踪增益效果, 追踪的状态栏; the cooldown rows
say 重要技能冷却 and 效能技能冷却 for Essential and Utility, as the Cooldown Manager does.

| Group | Settings |
|---|---|
| Tracked buffs | on / off (off); icon size, gap, alignment, most icons shown; time left, swipe, stack count; a border while about to run out, with its colour; the forms it shows in; offsets |
| Tracked bars | on / off (off); under or above the HUD, growing down or up; width, height, gap, most bars shown; icon, name, time left, stack count each on / off; colour; the forms it shows in; offsets |
| Both | add by spell ID; hide or remove an entry; the icon look (shape, border, overlay) follows the General and Appearance page, as the cooldown icons do |

How it is built:

- Auras are secret in combat, so each block is **one AuraContainer on the player**, filtered to
  the wanted spell IDs. The engine picks the auras that are up, lays the buttons out (a row, or a
  column for the bars) and drives every element: icon, swipe and countdown, stack count, timer
  bar, spell name, and the border inside the game's own "about to run out" window. Lua never
  reads an aura.
- The list, the sizes and the place are applied out of combat (a change in combat waits). What a
  button holds is fixed when it is built, so a changed look asks for a reload; the page says so
  on each such setting.
- A block's size never depends on what is up: the buffs line keeps its height (a form switched
  off hides the icons and keeps the room), the bars hang outside the stack.
- Preview mode can't put a sample aura into a container, so it draws sample icons and bars with
  plain frames built by the same code as the real buttons.

Still to see in game (`verification.md`): that the two lists read with the game's display switched
off; that the player's buffs show through the container in combat (Eclipse's border on Starfire
uses the same route and isn't confirmed either); an item's proc added by ID; a line of centred
icons (the container is as wide as what it shows, hung by its middle); the timer bar's direction.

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
| Sidebar | 190 wide, rows 30 high, in groups split by a hairline (13 high); selected = 3px accent bar + 12% accent wash; text 60% -> 100% |
| Preview strip | 44 high, across the whole bottom under the sidebar and the page, on its own darker, cooler colour with an accent tint and an accent line on top: Live / Cat / Bear / Caster / Moonkin, Clearcasting, Unlock |
| Rows | 34 high, alternating black at 10% / 20%; label left at 86%, control right |
| Section header | 11pt in the accent colour, 1px rule under it |
| Toggle | 36 x 18 pill, knob 14; off #444 at 65%, on accent at 80% |
| Slider | 170 x 4 track (white 16%), accent fill, 8 x 14 thumb, 50 wide value box; wheel and typing work |
| Dropdown | 230 x 22; menu of up to 12 rows of 22 with wheel scrolling; bar textures preview in the row |
| Colour | 36 x 18 swatch opening the game's colour picker |

Pages, in groups (owner, 2026-12-03; `ORDER` in `Options/Window.lua`):

| Group | Pages |
|---|---|
| Start | Welcome |
| The HUD as a whole | General and Appearance (one page: HUD, position, visibility, block order, textures and fonts, borders, icons, colours, then language and window) |
| What the HUD shows | Resource Bars, Cooldowns, Buffs (Tracked Buffs), Tracked Bars, Clearcasting Alert, Shapeshift Counter |
| Help while playing | Rotation Hints, Sound Settings |
| Other addons and profiles | EllesmereUI Support, Profiles |
| | About |

The welcome page: one Welcome section (what it is, make it yours, more textures and fonts), then
a map of the HUD (a sketch in Cat Form, drawn with
plain textures, not the live HUD). Pointing at a part lights it and its label on the right; a click
opens its page: tracked buffs and tracked bars (Buffs, faded while off), the cooldown rows, a hint
border and a hint mark (Rotation Hints), the Clearcasting icon, the bars and the cast bar (Resource
Bars), the shapeshift badges. It replaced the "Where to start" buttons.

Rotation Hints: the cat numbers are part of the cat rotation section; the three rotation sections
are named cat, bear and moonkin rotation; "No bleeds" carries a warning that it doesn't work
inside instances (owner, 2026-12-03).

Every section folds: a click on its title opens or folds it and the rest moves. Sections start
folded (owner, 2026-12-03), so a page opens as a list of its parts. Welcome, About and EllesmereUI
don't fold: they are shown whole; nor do the "what this is" intros (Buffs, Tracked Bars, Cast
Sounds). Every title has a short plain line after it saying what the section is for, for players
new to all this (owner, 2026-12-04). The sounds the player added are drawn apart from the addon's
own sections (grey title, a bar on the left) and keep their folded state by their place in the
list; a sound just added starts open.

Sound Settings (Cast Sounds until 2026-12-25) starts with the switch for the Cooldown Manager's own
sound alerts. Its sounds play on four moments: the cast succeeds, the cast or channel starts, the spell's
cooldown is ready (isActive / isOnGCD are never secret), or a hostile target starts casting. The
last has no spell to choose: an enemy's spell ID is secret while unit casts are restricted.
What the player opened or folded stays so for the session. Opening the window starts on the welcome page.

EllesmereUI's panel is 1300 x 946 with a 295 sidebar and 50-high rows; ours is deliberately
smaller, because the HUD being configured sits in the middle of the screen and should stay
visible while the window is open.
