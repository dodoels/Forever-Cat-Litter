<div align="center">

<img src="docs/logo.png" width="128" alt="Miao Litter" />

# 🐾 Miao Litter

**Everything a druid needs to see, in one tidy box.**

A Druid HUD for **WoW Forever** · interface 16001 · English & 简体中文

[![CurseForge](https://img.shields.io/badge/CurseForge-Miao%20Litter-F16436?style=for-the-badge&logo=curseforge&logoColor=white)](https://www.curseforge.com/wow/addons/miao-litter)
[![NewBeeBox](https://img.shields.io/badge/NewBeeBox-%E7%8C%AB%E7%A0%82-3B82F6?style=for-the-badge)](https://www.wclbox.com/games/1/PluginItem/37253?version=9)

[中文说明 🇨🇳](README.zh-CN.md) · [What's inside](#-whats-in-the-box) · [Install](#-install) · [Commands](#%EF%B8%8F-commands)

</div>

---

> 🐱 **Made by the author for personal use.** Feedback is welcome, but nothing is promised.

## 🕯️ For Kuron

The cat in the icon is for **Kuron**, who died of illness a year ago and rests in Moonglade. In WoW
Classic, Kuron helped maintain and share the community's feral druid knowledge, helping feral
players around the world learn a great deal and have fun with the spec. Thank you for everything
you did for the druid community. 🧡

## 👀 A look

![Themes](docs/mockup.png)

<sub>The six themes in Cat Form with the Classic layout. Drawn from the addon's own numbers
(`tools/mockup.py`); not a screenshot, and the icons are placeholders.</sub>

## 📦 What's in the box

### 🔋 Resource bars, in every form
The main bar follows you: ⚡ energy as a cat, 😤 rage as a bear, 💧 mana as everything else. Under
it sits one thin row that never changes size: 💧 mana as a cat, **background energy** (what's
waiting for you back in Cat Form) as a caster, and both stacked as a bear.

**Nothing jumps when you shapeshift.** The bars, the combo row and the badges keep their place and
size in every form; only what's inside them changes.

- 🌙 **Five-second rule** (off by default): the mana bar is shaded for five seconds after you
  spend mana (a shapeshift counts), and lights up again as full regeneration comes back.

- ⚔️ **Swing timer** and **global cooldown** lines, thin and out of the way. The swing line turns
  orange while Maul is queued.
- ❤️ **Health bar** and 🪄 **cast bar** (both off by default).

### 🔴 Combo points
Five points spread across the bar, following your target the way Forever counts them. Squares,
soft squares, circles, diamonds… or big **paw prints** 🐾.

### 🔄 Shapeshift counter
*"Can I shift again?"* Answered before you ask. A badge counts how many more shapeshifts your
mana pays for, with smaller cells beside it for each other form you know, so you can plan a
cat → bear → cat dance at a glance. Another badge counts Shifting Power casts in Cat Form. All of
it stays live **in combat**.

### ✨ Clearcasting alert
Omen of Clarity procs and you'll know: two bright blue arcs bounce on either side of your bars,
with a flash, a timer line, a big icon, and a sound if you want one. No Cooldown Manager setup
needed.

### 🎯 Cat rotation hints
Not a scrolling "press this next" queue, and not an extra row either. A hint is a **glowing border
on the cooldown icon it's about**, plus marks on your energy bar:

| On | You see | When |
|---|---|---|
| 🩸 **Rip** / **Rake** | the debuff's time left, and a red border | it's about to fall off |
| 🦷 **Bite** | a gold border | you have the energy for it at 4 or 5 combo points |
| 🦷 **Bite** | a blue border | 4+ points but not enough energy yet: pool, stop spending |
| 💠 **Shifting Power** | a gold border | it's ready, affordable, and energy is at or below its ceiling |
| ⚡ **Energy bar** | tick marks | Bite's energy at 4 and at 5 points, and Shifting Power's ceiling |

The numbers come from the wowsims feral rotation. Miao Litter works out whether you play
**Cat / Shred** or **Hybrid / Claw** from your talents (Shredding Attacks makes Shred cheaper) and
uses the matching set; you can also pick one or type your own. Every hint has its own switch.

Target an elemental, an undead or a mechanical and Rip, Rake, Pounce and Lacerate get a yellow **?**
until your own bleeds tell: a red ❌ means it's immune. It doesn't work inside instances.

### 🐻🌙 Bear and Moonkin hints
The same idea in the other forms, from the wowsims bear and balance rotations.

- 🐻 **Bear**: a gold border on **Primal Bite** when it's ready and affordable, and on **Maul** once
  the rage is there (keeping enough for Primal Bite), with a green check while Maul is queued.
  **Barkskin** and **Frenzied Regeneration** light up when health drops. **Lacerate** and
  **Demoralizing Roar** show their time left; other classes' equivalents of the Roar count too.
- 🐻 Bear extras, off by default: the attack power reduction on your target always in the top row
  (red when it's missing), and **Greater Stoneshield Potion**'s time left.
- 🌙 **Moonkin**: **Moonfire** and **Insect Swarm** timers (in caster form too), **Starfire** glowing
  while Eclipse is up, **Innervate** at low mana.
- ✨ **Faerie Fire**'s time left, in every form. A green + means it's someone else's.

### 🔊 Cast sounds
Your own sound files on your own spells: a click when Rip goes out, a chime on Shifting Power.
Add as many as you like in the **Sound Settings** tab: pick the spell, point to an `.ogg`, `.wav` or `.mp3`
inside the game folder, choose when it plays, test it, and leave yourself a note.

### ⏱️ Cooldown rows
Icons above and below the bars, fed by **the game's own Cooldown Manager**: Essential cooldowns
on top, Utility below, in the order you set there. The top row is always one line growing from
the centre, and it only shows what your current form can actually cast (no Primal Bite as a cat,
no Starfire either). Prefer your own list? Add spell IDs and trinket slots.

Abilities out of range change colour, and the icons can show your **keybinds** (off by default).

Squares bore you? Make the icons ⚪ **round** or **rounded**, add shaded edges or a touch of gloss,
and give them their own border.

> 💡 Switch the game's own Cooldown Manager *display* off in the game settings so you don't see
> everything twice. Miao Litter still reads your list.

### 🧿 Tracked buffs and tracked bars
The game's Cooldown Manager has two more lists, **Tracked Buffs** and **Tracked Bars**. Switch
them on and Miao Litter shows them too: your buffs as a line of small icons above the cooldowns,
or as timer bars under the HUD, with time left and stacks. What shows follows the Cooldown
Manager, like the cooldown rows; you can also add a buff it doesn't offer by spell ID, such as an
item's effect. Both are off by default.

### 🎨 Make it yours
- **6 themes** — Feral, Ellesmere, Blizzard, Midnight, Kitten, Mono
- **5 layouts** — Classic, Compact, Wide, Stacked, Underlay
- Textures, fonts, borders, colours, sizes, block order: all editable afterwards
- LibSharedMedia textures and fonts show up automatically
- A **live preview** of every form right from the settings window
- Profiles per character, with copy, reset, and text export / import

### 🧪 Experimental
Off by default, on a page of their own:
- **Shapeshift fix**: shifting into the form you're already in (`/cast !Cat Form` as a cat) no
  longer locks your abilities for two seconds. It goes away once Blizzard fixes the bug.
- **Spell queue window**: a slider for how early the next spell can be pressed.

### 🤝 Plays nice with EllesmereUI
Follows its accent colour, adds a page to its options, joins its unlock mode, and keeps its hands
off the game's cooldown bars when EllesmereUI's Cooldown Manager owns them. Works completely on
its own too.

## 🧩 Every block

![Layout](docs/mockup-layout.png)

<sub>Every block of the HUD. The dashed ones are off until you switch them on.</sub>

## 📥 Install

The easy way: install it from [CurseForge](https://www.curseforge.com/wow/addons/miao-litter) or [NewBeeBox (新手盒子)](https://www.wclbox.com/games/1/PluginItem/37253?version=9), which also keep it updated.

By hand:

1. Copy the `ForeverCatLitter` folder into `World of Warcraft/_forever_/Interface/AddOns/`
2. `/reload`
3. `/miao` to open the settings (or Esc → Options → AddOns → Miao Litter)

From a checkout on Windows, one line does the copy:

```powershell
powershell -ExecutionPolicy Bypass -File tools\install.ps1 -Game "C:\Program Files (x86)\World of Warcraft\_forever_"
```

Druids only: on any other class the addon does nothing at all.

## ⌨️ Commands

| Command | What it does |
|---|---|
| `/miao` | ⚙️ Open the settings |
| `/miao unlock` · `/miao lock` | 🖱️ Move the HUD |
| `/miao preview cat` (or `bear`, `caster`, `moonkin`, `off`) | 👁️ See the HUD in a form, with sample values |
| `/miao reset` | 📍 Put it back in the middle |
| `/miao status` | 🔍 What the addon detected, and the last error if any |
| `/miao debug` | 🐛 Toggle debug messages |

## 🧠 How it survives combat

Forever uses the modern addon API, where power, cooldown timings and auras are **secret** in
combat: an addon may *show* them but may not *read* them. Miao Litter is built around that rule
from the ground up:

- 📊 Bars are handed the raw values and draw themselves
- 🔢 Counts and thresholds are step curves the game engine evaluates for us
- ⏳ Debuff timers are buttons the engine drives
- 💡 Clearcasting is spotted by watching an ability's cost drop to zero

The full story, with what's verified and what's still a guess, is in
[`docs/api-notes.md`](docs/api-notes.md).

## 🛠️ For developers

The tests run locally, before every push and release. A version tag builds the zip and publishes it.

```bash
python tools/test_all.py        # everything below that checks, plus an upgrade from every released version
glua tests/run.lua              # offline tests (Lua 5.1; gopher-lua works)
python tools/check.py           # toc, class gate, media files
python tools/locales.py         # every string has a Chinese translation
python tools/make_textures.py   # regenerate textures and the logo
python tools/mockup.py          # redraw the theme picture
```

Start with [`docs/spec.md`](docs/spec.md), [`docs/architecture.md`](docs/architecture.md) and
[`docs/api-notes.md`](docs/api-notes.md).

## 👤 Author

Made by **@Elspeth** (**@SOSO财高八抖**).

- 🐾 [miao.tips](https://miao.tips) — one-stop feral druid guide
- 🧮 [wowsims.com/forever](https://wowsims.com/forever) — combat simulator for every class
  (Chinese edition: [wowsimscn.com](https://wowsimscn.com))
- 📺 [Bilibili](https://space.bilibili.com/919498) — the author's page
- 💬 [Druid Discord](https://discord.com/invite/classicdruid) — the druid community

## 💛 Credits

- 💬 The [Druid Discord](https://discord.com/invite/classicdruid) community, for its knowledge,
  reports and ideas
- 🛠️ Contributors:
  - [NerdEgghead](https://github.com/NerdEgghead): Maul's queue check, the bear's attack power
    reduction and Stoneshield timers
  - Nidjo: the global cooldown swipe on the icons, and the fix for the HUD showing late in combat
- 🧮 Game data and rotation rules: [wowsims Forever](https://github.com/wowsims/forever)
- 🔬 API research: [Catnip](https://github.com/DurtsGaming/Catnip) by Durts,
  [ForeverAuras](https://github.com/neroxrw/foreverauras),
  [EllesmereUI](https://github.com/EllesmereGaming/EllesmereUI),
  [Lychee Dev](https://github.com/Follen/Lychee-Dev)
- 🧪 Shapeshift fix, researched from: PonP's Druid Shift Hold, SuiChi's Form Shift Control
- 🖼️ Some textures and fonts come from ForeverAuras; the cat behind the settings window is by
  [Alexandr Karpov](https://alexknightgr.artstation.com/)
- 🐱 And Kuron, always

## 📜 Licence

**GNU General Public License, version 2** — Copyright (C) 2026 Elspeth (@SOSO财高八抖) and the
Miao Litter contributors. The full text is in [`LICENSE`](LICENSE).

You may use, study, modify and share Miao Litter. **But only under the same licence, and please
follow it strictly:** any copy or modified version you pass on must stay under the GPL version 2,
with its complete source code, the copyright notice and the licence text. You may not turn it
into a closed or differently licensed work. It comes with no warranty.

[`NOTICE.md`](NOTICE.md) lists the bundled third-party files (textures from ForeverAuras under
the same GPL version 2, fonts under the SIL Open Font License).
