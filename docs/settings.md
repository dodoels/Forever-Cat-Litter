# Settings

The profile (`ns.db`); defaults are `ns.DEFAULTS` in `Core/Database.lua`, which is the source of
truth for types and values. Global (not per profile): `language`, `debug`, `optionsScale`.

| Section | Keys |
|---|---|
| top level | `enabled`, `locked`, `theme`, `layout`, `themeEdited`, `layoutEdited` |
| `hud` | `point`, `x`, `y`, `scale`, `width`, `gap`, `strata`, `alphaCombat`, `alphaIdle`, `visibility` (always / combat / target / combat_or_target), `hideMounted`, `order` |
| `style` | `barTexture`, `font`, `fontSize`, `fontOutline`, `borderSize`, `borderColor`, `backdropColor`, `iconZoom`, `shadow` |
| `colors` | `mana`, `energy`, `rage`, `combo`, `comboLast`, `backgroundEnergy`, `text`, `accent` |
| `primary` | `enabled`, `height`, `text` (none / value / percent / both), `textAlign`, `spark`, `smooth` |
| `mana` | `enabled`, `height`, `text`, `showIn.cat`, `showIn.bear` |
| `energy` | `enabled`, `height`, `text`, `mode` (bar / underlay), `showIn.bear`, `.caster`, `.moonkin`, `.travel` |
| `combo` | `enabled`, `height`, `gap`, `shape`, `useLastColor`, `emptyAlpha` |
| `shift` | `enabled`, `side` (LEFT / RIGHT / SPLIT), `size`, `gap`, `showShift`, `showPower`, `target`, `icon`, `fontSize`, `zeroColor`, `maxCount`, `powerCooldown` |
| `omen` | `enabled`, `glow`, `glowColor`, `icon`, `iconSize`, `iconX`, `iconY`, `timer`, `sound`, `flash` |
| `hints` | `enabled`, `size`, `gap`, `idleAlpha`, `preset`, `showRip`, `showRake`, `showBite`, `showPower`, `showPool`, `missing`, `bite4`, `bite4cc`, `bite5`, `bite5cc`, `power`, `ripWindow`, `rakeWindow`, `glowColor`, `warnColor`, `poolColor` |
| `cdTop`, `cdBottom` | `enabled`, `source` (auto / native / custom), `size`, `gap`, `perRow`, `align`, `showNumbers`, `showSwipe`, `desaturate`, `cooldownAlpha`, `readyAlpha`, `hideReady`, `dimUnusable`, `offForm` (show / dim / hide), `list`, `extra`, `hidden` |
| `blizzard` | `hideEssential`, `hideUtility`, `hideBuffIcon`, `hideBuffBar` |
| `ellesmere` | `cdmChoice` (ask / ours / theirs / both), `accent`, `plugin`, `unlock` |

Colours are `{ r, g, b, a }`. Cooldown entries are spell IDs (numbers), `"slot:13"`, `"slot:14"`
or `"item:<id>"`. Export strings start with `FCL1:`; import keeps only keys that exist in the
defaults with the same type.
