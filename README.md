<div align="center">

<img src="docs/logo.png" width="128" alt="Cat Litter" />

# 🐾 Cat Litter

**Everything a druid needs to see, in one tidy box.**

A Druid HUD for **WoW Forever** · interface 16001 · English & 简体中文

[中文说明 🇨🇳](README.zh-CN.md) · [What's inside](#-whats-in-the-box) · [Install](#-install) · [Commands](#%EF%B8%8F-commands)

</div>

---

> 🚧 **0.1.0 — fresh out of the bag, not yet tested in game.**
> The code passes its offline tests (a mock client that hands out secret values), but it has never
> run in the real client. [`docs/verification.md`](docs/verification.md) is the checklist for the
> first session. Expect rough edges and please report them.

## 🕯️ For Kuron

The cat in the icon is for **Kuron**, a contributor to the Druid Discord community who passed away
a year ago. Thank you for everything you gave to druids. This one's for you. 🧡

## 👀 A look

![Themes](docs/mockup.png)

<sub>The six themes in Cat Form with the Classic layout. Drawn from the addon's own numbers
(`tools/mockup.py`); not a screenshot, and the icons are placeholders.</sub>

## 📦 What's in the box

### 🔋 Resource bars, in every form
The main bar follows you: ⚡ energy as a cat, 😤 rage as a bear, 💧 mana as everything else. Your
mana never disappears: a thin mana bar rides along in Cat and Bear Form. And while you're a bear
or casting, a thin **background energy** bar shows what's waiting for you back in Cat Form — on
its own line, or tucked behind the main bar.

### 🔴 Combo points
Five segments that follow your target the way Forever counts them. Squares, soft squares, circles,
diamonds… or **paw prints** 🐾.

### 🔄 Shapeshift counter
*"Can I shift again?"* Answered before you ask. One badge counts how many more shapeshifts your
mana pays for; another counts Shifting Power casts in Cat Form. Both stay live **in combat**.

### ✨ Clearcasting alert
Omen of Clarity procs and you'll know: a pulsing glow around the bars, a flash, a timer line, a
big icon, and a sound if you want one. No Cooldown Manager setup needed.

### 🎯 Cat rotation hints
Not a scrolling "press this next" queue. Five **fixed slots** that light up when a rule holds, so
each spot always means the same thing:

| Slot | Lights up when |
|---|---|
| 🩸 **Rip** | it's about to fall off (or isn't on the target at 4+ points) |
| 🩸 **Rake** | it's about to fall off (or is missing) |
| 🦷 **Bite** | you have the energy for it at 4 or 5 combo points |
| 💠 **Shifting Power** | it's ready, affordable, and your energy is at or below the ceiling |
| ⏳ **Pool** | 4+ points but not enough energy for Bite yet — stop spending |

Every hint has its own switch. The numbers come as **Cat / Shred** and **Hybrid / Claw** presets
from the wowsims feral rotation, and every one of them is yours to change.

### ⏱️ Cooldown rows
Icons above and below the bars that **replace the game's Cooldown Manager display** — while still
using it as the source. Essential cooldowns go on top, Utility below, in the order you set in the
game's own settings. Prefer your own list? Add spell IDs and trinket slots.

### 🎨 Make it yours
- **6 themes** — Feral, Ellesmere, Blizzard, Midnight, Kitten, Mono
- **5 layouts** — Classic, Compact, Wide, Stacked, Underlay
- Textures, fonts, borders, colours, sizes, block order: all editable afterwards
- LibSharedMedia textures and fonts show up automatically
- A **live preview** of every form right from the settings window
- Profiles per character, with copy, reset, and text export / import

### 🤝 Plays nice with EllesmereUI
Follows its accent colour, adds a page to its options, joins its unlock mode, and keeps its hands
off the game's cooldown bars when EllesmereUI's Cooldown Manager owns them. Works completely on
its own too.

## 📥 Install

1. Copy the `ForeverCatLitter` folder into `World of Warcraft/_forever_/Interface/AddOns/`
2. `/reload`
3. `/fcl` to open the settings

From a checkout on Windows, one line does the copy:

```powershell
powershell -ExecutionPolicy Bypass -File tools\install.ps1 -Game "C:\Program Files (x86)\World of Warcraft\_forever_"
```

## ⌨️ Commands

| Command | What it does |
|---|---|
| `/fcl` | ⚙️ Open the settings |
| `/fcl unlock` · `/fcl lock` | 🖱️ Move the HUD |
| `/fcl preview cat` (or `bear`, `caster`, `moonkin`, `off`) | 👁️ See the HUD in a form, with sample values |
| `/fcl reset` | 📍 Put it back in the middle |
| `/fcl status` | 🔍 What the addon detected, and the last error if any |
| `/fcl debug` | 🐛 Toggle debug messages |

`/catlitter` works too.

## 🧠 How it survives combat

Forever uses the modern addon API, where power, cooldown timings and auras are **secret** in
combat: an addon may *show* them but may not *read* them. Cat Litter is built around that rule
from the ground up:

- 📊 Bars are handed the raw values and draw themselves
- 🔢 Counts and thresholds are step curves the game engine evaluates for us
- ⏳ Debuff timers are buttons the engine drives
- 💡 Clearcasting is spotted by watching an ability's cost drop to zero

The full story, with what's verified and what's still a guess, is in
[`docs/api-notes.md`](docs/api-notes.md).

## 🛠️ For developers

```bash
glua tests/run.lua              # offline tests (Lua 5.1; gopher-lua works)
python tools/locales.py         # every string has a Chinese translation
python tools/make_textures.py   # regenerate textures and the logo
python tools/mockup.py          # redraw the theme picture
```

Start with [`docs/spec.md`](docs/spec.md),
[`docs/architecture.md`](docs/architecture.md) and [`docs/api-notes.md`](docs/api-notes.md).

## 💛 Credits

- 🧮 Game data and rotation rules: [wowsims Forever](https://github.com/wowsims/forever)
- 🔬 API research: [Catnip](https://github.com/DurtsGaming/Catnip) by Durts,
  [ForeverAuras](https://github.com/neroxrw/foreverauras),
  [EllesmereUI](https://github.com/EllesmereGaming/EllesmereUI),
  [Lychee Dev](https://github.com/Follen/Lychee-Dev)
- 🖼️ Some textures and fonts come from ForeverAuras
- 🐱 And Kuron, always

Cat Litter's own code and art are under the **MIT licence** (see [`LICENSE`](LICENSE)): use it,
fork it, learn from it. A few bundled third-party files keep their own licences;
[`NOTICE.md`](NOTICE.md) lists each one.
