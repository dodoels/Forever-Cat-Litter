# Third-party material

Forever Cat Litter's own code and generated textures are under GPL-3.0 (`LICENSE`).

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

**Open question for the owner.** This repository's `LICENSE` is GPL-3.0, and the WeakAuras
textures are GPL v2. Whether those seven texture files may be redistributed inside a GPL-3.0
addon depends on whether upstream is "version 2 or later"; that has not been confirmed. They are
kept in separate files with an `FA_` prefix so they can be removed without touching code (delete
the files and their entries in `Core/Media.lua`), or the addon can be relicensed. The fonts are
unaffected.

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
