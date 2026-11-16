# Third-party material

Miao Litter's own code, documentation and generated textures are under the MIT licence
(`LICENSE`). The files below are other people's work and keep their own licences.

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

**How this fits with MIT.** The seven `FA_` textures remain under the GNU GPL version 2 and are
redistributed here unmodified on those terms; MIT-licensed code is compatible with being shipped
alongside GPL material. (The repository was GPL-3.0 at first, which may not have been compatible
with GPL v2-only files; moving our own work to MIT on 2026-11-16 removed that question.) Anyone
who wants a build with no GPL files can delete them and their entries in `Core/Media.lua`; nothing
else depends on them. The fonts are under the SIL Open Font License and are unaffected.

## Addon icon

`Media/Textures/logo.tga`, `logo_64.tga` and `docs/logo.png` are derived by
`tools/make_textures.py` from `tools/source/kuron-cat.jpg`, a photograph supplied by the
repository owner as a tribute to Kuron. Its original author and licence are not known to us.

## Not copied

No code or media from EllesmereUI is included (its licence reserves all rights); the options
window only follows its look, drawn from scratch. Catnip (MIT) and Lychee Dev (MIT) were read for
API research; techniques are credited in `docs/api-notes.md`.

## Game data

Spell IDs and rotation numbers come from wowsims Forever (github.com/wowsims/forever) and the
feral rotation summary published by its author; see `docs/game-data.md`.
