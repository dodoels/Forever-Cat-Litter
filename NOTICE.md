# Licence and third-party material

Miao Litter (猫砂)
Copyright (C) 2026 Elspeth (@SOSO财高八抖) and the Miao Litter contributors

This program is free software; you can redistribute it and/or modify it under the terms of
version 2 of the GNU General Public License as published by the Free Software Foundation.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without
even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU
General Public License (`LICENSE`) for more details.

In short: you may use, study, modify and share it, but any copy or modified version you pass on
must stay under the GPL version 2, with its complete source, this notice and the licence text.

## From ForeverAuras (github.com/neroxrw/foreverauras)

ForeverAuras is a fork of M33kAuras, derived from WeakAuras, distributed under the GNU GPL
version 2 with bundled media under their own licences.

| File here | Original | Licence |
|---|---|---|
| `Media/Textures/FA_Statusbar_Clean.blp`, `FA_Statusbar_Stripes*.blp` | `Media/Textures/Statusbar_*.blp` | as ForeverAuras / WeakAuras (GPL v2) |
| `Media/Textures/FA_Square_Smooth.tga`, `FA_Circle_Smooth.tga`, `FA_Border_DropShadow.blp` | same names without `FA_` | as ForeverAuras / WeakAuras (GPL v2) |
| `Media/Fonts/FiraSansCondensed-*.ttf` | `Media/Fonts` | SIL Open Font License (`Fira License.txt`) |
| `Media/Fonts/Inter-SemiBold.ttf` | `Media/Fonts` | SIL Open Font License (`Inter License.txt`) |
| `Media/Fonts/PTSansNarrow-Bold.ttf` | `Media/Fonts` | SIL Open Font License (`PT Sans License.txt`) |

**Same licence.** ForeverAuras states its code and modifications are under the GNU GPL
version 2, and these textures come from it unmodified. Miao Litter is under the GPL version 2
too (since 2026-11-17; it was GPL-3.0 and then MIT before), so the textures and the addon are
distributed together under one licence. The fonts are under the SIL Open Font License, which
allows bundling; their licence files sit next to them.

## Addon icon

`Media/Textures/logo.tga`, `logo_64.tga` and `docs/logo.png` are derived by
`tools/make_textures.py` from `tools/source/kuron-cat.jpg`, a photograph whose copyright belongs to
the addon's author (confirmed by the author, 2026-11-17), used as a tribute to Kuron. It is part of
the addon and under the same licence.

## Options background

`Media/Textures/options_bg.tga` is made by `tools/make_textures.py` (cropped, blurred and
darkened) from `tools/source/options-bg.jpg`, the painting "Cat" by Alexandr Karpov
(https://alexknightgr.artstation.com/).

## Not copied

The shapeshift fix (`Modules/ShiftFix.lua`) is written from scratch; its way of following action
bar pages with override bindings set from secure snippets follows Form Shift Control by SuiChi
(CurseForge project 1804581, MIT), and the problem and the press/release split come from PonP's
NGA thread (tid 47963974) and his addon DruidShiftHold. No code from either is included.
No code or media from EllesmereUI is included (its licence reserves all rights); the options
window only follows its look, drawn from scratch. Catnip (MIT) and Lychee Dev (MIT) were read for
API research; techniques are credited in `docs/api-notes.md`.

## Game data

Spell IDs and rotation numbers come from wowsims Forever (github.com/wowsims/forever) and the
feral rotation summary published by its author; see `docs/game-data.md`.
