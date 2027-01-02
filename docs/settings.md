# Settings

The profile (`ns.db`); defaults are `ns.DEFAULTS` in `Core/Database.lua`, which is the source of
truth for types and values. Global (not per profile): `language`, `debug`, `optionsScale`.

| Section | Keys |
|---|---|
| top level | `enabled`, `locked`, `theme`, `layout`, `themeEdited`, `layoutEdited` |
| `hud` | `point`, `x`, `y`, `scale`, `width`, `gap`, `strata`, `alphaCombat`, `alphaIdle`, `visibility` (always / combat / target / combat_or_target), `hideMounted`, `order` |
| `style` | `barTexture`, `font` (numbers), `textFont` (spell names on the cast bar and tracked bars), `countdownFont` (cooldown and time left numbers on the icons), `fontSize`, `fontOutline`, `borderSize`, `borderColor`, `backdropColor`, `iconZoom`, `shadow` |
| `colors` | `mana`, `energy`, `rage`, `combo1` ... `combo5` (one per point), `backgroundEnergy`, `health`, `text`, `accent` |
| `primary` | `enabled`, `height`, `text` (none / value / percent / both), `textAlign`, `spark`, `smooth` |
| `secondary` | `enabled`, `height` (the thin row under the main bar; same size in every form), `empty` (bar / gap: a form with nothing for it) |
| `mana` | `enabled` (kept true since 1.1.0; no form ticked = off), `text`, `showIn.cat`, `showIn.bear` |
| `energy` | `enabled` (as `mana`), `text`, `mode` (bar / underlay), `showIn.bear`, `.caster`, `.moonkin`, `.travel` |
| `swing` | `enabled`, `position` (bottom: own row under the bars / inside: in the main bar), `showIn.cat`, `showIn.bear`, `showIn.caster`, `thickness`, `color`, `maulColor`, `backAlpha` |
| `gcd` | `enabled`, `thickness` (default 1), `colorMode` (contrast / custom), `color` (custom), `head` |
| `castbar` | `enabled` (off by default since DB v8), `mode` (replace: the game's own stops showing / auto: only while the game's isn't showing / always), `position` (below / above the whole HUD), `x`, `y`, `width` (0 = HUD width), `height`, `showIcon`, `showName`, `showTime`, `castColor`, `channelColor` |
| `health` | `enabled` (default off), `height`, `text` (none / value / percent / both), `smooth` |
| `combo` | `enabled`, `height`, `gap`, `shape`, `offForm` (bar / empty / gap), `emptyAlpha` |
| `shift` | `enabled`, `side` (LEFT / RIGHT / SPLIT), `size`, `gap`, `showShift`, `showOthers`, `formOrder` (list: cat / bear / moonkin / travel), `formShow.<form>`, `showPower`, `target`, `icon`, `fontSize`, `zeroColor`, `maxCount`, `powerCooldown` |
| `omen` | `enabled`, `sides`, `sideWidth`, `sideHeight`, `sideColor`, `sideSpread`, `sideY`, `glow`, `glowColor`, `icon`, `iconSize`, `iconX`, `iconY`, `timer`, `sound`, `flash` |
| `hints` | `enabled`, `preset` (auto / shred / claw / custom), `showRip`, `showRake`, `showPounce`, `faerieFireIn` (cat / moonkin / caster / travel; Bear is `bear.faerieFire`), `faerieFireCooldown` (CENTER / BOTTOM / HIDE: its cooldown number while the timer is on the icon), `showStacks`, `showBite`, `showPower`, `showPool`, `ticks`, `tickColor`, `tick5Color`, `bite4`, `bite4cc`, `bite5`, `bite5cc`, `biteMinPoints` (4 / 5), `power`, `ripWindow`, `rakeWindow`, `glowColor`, `warnColor`, `poolColor`, `showImmune`, `immuneElemental`, `immuneUndead`, `immuneMechanical`, `immuneColor`, `unknownColor`, `othersMark`, `othersColor` |
| `hints.bear` | `enabled`, `primalBite`, `maul`, `maulQueued`, `maulRage`, `enrage`, `lacerate`, `lacerateWindow`, `faerieFire`, `demoRoar`, `forceRoar` (off), `stoneshieldTimer` (off), `debuffWindow`, `defensives`, `barkskinHealth`, `frenziedHealth`, `ticks` |
| `hints.moonkin` | `enabled`, `moonfire`, `insectSwarm`, `dotWindow`, `eclipse`, `innervate`, `innervateMana`, `ticks` |
| `spellQueue` | `enabled` (off), `value` (nil = the game's default from `C_CVar.GetCVarDefault`; 0-400 ms; `Modules/SpellQueue.lua`, previous value per character in `global.spellQueueRestore`) |
| `shiftFix` | `enabled` (off; experimental: a reshift macro's key cancels on press and shifts back on release, `Modules/ShiftFix.lua`) |
| `fiveSecond` | `enabled` (off), `color` (the shade over the mana bar for five seconds after mana is spent) |
| `buffs` | tracked buffs line: `enabled` (off), `fixed` (off: a place for each entry, in the Cooldown Manager's order), `size`, `gap`, `max`, `align`, `showTime`, `showSwipe`, `showStacks`, `warn`, `warnColor`, `showIn.<form>`, `extra` (spell IDs), `hidden`, `x`, `y` |
| `bars` | tracked bars: `enabled` (off), `fixed` (off, as for `buffs`), `place` (BELOW / ABOVE), `grow` (DOWN / UP), `width` (0 = the HUD's), `height`, `gap`, `max`, `showIcon`, `showName`, `showTime`, `showStacks`, `color`, `showIn.<form>`, `extra`, `hidden`, `x`, `y` |
| `icons` | `shape` (square / rounded / circle), `ownBorder`, `borderSize`, `borderColor`, `overlay` (none / shade / gloss / both), `swipeAlpha` (look of every icon on the HUD); `showNumbers`, `tenthsBelow`, `countdownSize` (0: the game's), `overlaysFollow` (off), `showSwipe`, `gcdSwipe` (on), `gcdSwipeColor`, `desaturate`, `cooldownAlpha`, `readyAlpha`, `hideReady`, `dimUnusable`, `allFormsBattleground` (off: the same as `allForms`, only in a battleground), `allForms` (off: every tracked ability and its timer in every form, over the rows' `offForm`), `keybind` (off), `keybindSize`, `keybindAnchor`, `keybindColor` (both cooldown rows; moved from the rows in 1.1.0, migration in `Database.lua`) |
| `cdTop`, `cdBottom` | `enabled`, `source` (auto / native / custom), `size`, `gap`, `perRow` and `align` (bottom row only), `offForm` (show / dim / hide), `list`, `extra`, `hidden`, `x`, `y`, `ownAlpha` (off) with its own `readyAlpha`, `cooldownAlpha`, `hideReady` |
| `sounds` | `inheritCDM` (off: play the Cooldown Manager's sound alerts), `enabled`, `rules` (list of `{ enabled, spell, path, when = "success" / "start" / "ready" / "target", channel, note }`) |
| `native` | `hide` (the game's own Cooldown Manager display off on this character), `setupReminder` |
| `onboarding` | ask / done / never: the first-login prompt |
| `ellesmere` | `accent`, `plugin`, `unlock` |

Colours are `{ r, g, b, a }`. Cooldown entries are spell IDs (numbers), `"slot:13"`, `"slot:14"`
or `"item:<id>"`. Export strings start with `FCL1:`; import keeps only keys that exist in the
defaults with the same type; lists of records (cast sound rules) keep their plain fields.

Saved-variable version 2 (1.0.0). `Migrate` in `Core/Database.lua` brings a version 1 profile over:
block order reset, top row hides off-form abilities, Clearcasting arcs on, build preset `auto`.
