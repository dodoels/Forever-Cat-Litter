# Game data

Numbers the addon uses and where they come from. The source for spell data is the wowsims Forever
database (`sim/core/spelldata/spells_auto_gen.go`, `sim/druid/spell_data_auto_gen.go`, build
1.60.x). Costs are always read from the client at run time; the figures here are for reference.

The rank IDs and rotation numbers the code uses are **generated** into `Core/GameData.lua` by
`tools/sync_wowsims.py`, from upstream wowsims/forever; its `MAPPING`
names the APL variable behind each number. The tables below explain them; when they disagree,
`GameData.lua` is what runs.

## Forms

| Form | Spell ID | `GetShapeshiftFormID()` |
|---|---|---|
| Cat Form | 768 | 1 |
| Bear Form | 5487 | 5 |
| Dire Bear Form | 9634 | 8 |
| Moonkin Form | 24858 | 31 / 35 |
| Travel Form | 783 | 3 |
| Aquatic Form | 1066 | 4 |

## Shifting Power (1322605)

Feral talent. Cat Form only (`StanceMask 0x1`, caster aura 768). Cooldown 8 s, global cooldown
1 s. Restores 40 energy. Costs 55% of base mana. Cannot be used at full energy (hotfix of
2026-10-08, modelled in `sim/druid/shifting_power.go`). A tier bonus shortens the cooldown.

## What lowers a shapeshift's mana cost

From the db2 spell data (`sim/core/spelldata/spells_auto_gen.go`), every power-cost modifier
(misc 14) whose class flags cover the shapeshift spells:

| Source | db2 spell | Effect |
|---|---|---|
| Natural Shapeshifter (talent, 3 ranks) | 16833 (rank 1) | `A_ADD_PCT_MODIFIER` -10% per rank |
| Idol of Shifting Tides (item 263411) | 1270470 "Clever Shapeshifter" | `A_ADD_FLAT_MODIFIER` -40 |
| Rune of Metamorphosis (item 19340, on use, 20 s) | 23724 | `A_ADD_PCT_MODIFIER` -100% |
| Power Shredder | 449925 | `A_ADD_PCT_MODIFIER` -30%, 1 charge, 10 s; no Forever item in wowsims grants it |

The counter does not add these up itself: it reads the game's cost (`C_Spell.GetSpellPowerCost`),
which already includes them (`docs/api-notes.md`).

Their class flags also cover Shifting Power (1322605: mask 0x20000000 / 0x80000000, inside the
shapeshift mask), so its mana cost drops with them too; the Shifting Power cell reads the game's
cost the same way. Checked 2026-11-18 against wowsims forever (db2).

## Furor and background energy

From `sim/druid/forms.go`: leaving Cat Form stores its energy; while outside Bear and Dire Bear
Form the stored amount grows by 10 x (Furor share) per second up to 100 x (share); Bear forms
pause it; entering Cat Form restores it. At 5/5 that is the Cat Form rate. Evidence: EV-0037.
The addon shows `UnitPower(player, Energy)` and assumes the client reports this pool (see
`api-notes.md`, "Background energy").

## Clearcasting

Omen of Clarity 16864 (talent), Clearcasting 16870 (buff): 15 s, one charge.

## Debuffs tracked by the hints

| Debuff | Rank IDs |
|---|---|
| Rip | 1079, 9492, 9493, 9752, 9894, 9896 |
| Rake | 1822, 1823, 1824, 9904 |
| Lacerate | 1328617, 1328616, 414644, 1235826, 1235827 |
| Faerie Fire | 770, 778, 9749, 9907 (feral IDs 16857-17392 also listed, harmless) |
| Demoralizing Roar | 99, 1735, 9490, 9747, 9898 |
| Moonfire | 8921, 8924-8929, 9833, 9834, 9835 |
| Insect Swarm | 5570, 24974, 24975, 24976, 24977 |
| Eclipse (buff on the druid) | 408255 |

Bear and moonkin hint spells: Primal Bite 407995 / 1238069 / 1238070, Maul 6807-9881, Enrage
5229, Barkskin 22812, Frenzied Regeneration 22842, Starfire 2912-25298, Innervate 29166 (all
from `sim/druid/spell_data_auto_gen.go`).

## Bear and balance rotations (hint defaults)

Bear (`feralbear/apls/adaptive.apl.json`, single target): Faerie Fire when it needs refreshing;
Lacerate when five stacks are within 3 s of expiring; Demoralizing Roar unless the attack-power
reduction is covered; Primal Bite; Lacerate; Maul when rage ≥ 20 and, with Primal Bite ready
within 1.5 s, rage ≥ Maul + Primal Bite. Off the GCD: Barkskin at ≤ 60% health, Frenzied
Regeneration below 25%, Enrage when the next attack is short of rage.

Balance (`balance/apls/default.apl.json`): Innervate below 40% mana (or 70% with more than 380 s
left); Moonfire and Insect Swarm when not on the target; Hurricane at 4+ targets; Starfire while
Eclipse (408255) has charges (more than one, or not already casting Starfire); Wrath.

Other IDs used: Ferocious Bite 22568 (ranks 1328618, 22568, 22827, 22828, 22829, 31018), Shred
5221, Claw 1082, Maul 6807, Swipe 779, Wrath 5176, Moonfire 8921, Healing Touch 5185, GCD 29515.
The cooldown catalogue is `S.COOLDOWNS` in `Core/Spells.lua`. Berserk 417141, Survival Instincts
408024 and Starsurge 417157 exist in the data but the sim does not register them for Forever
druids; they are listed and only show if the character knows them. Tiger's Fury (5217) and
Faerie Fire (Feral) (16857) are not in the Forever data and are not listed; Faerie Fire is 770 in
every form.

## Feral cat rotation (hint defaults)

Summary published by the sim's author in the Druid Discord (#forever-feral-dps, 2026-11-03),
"top to bottom: use the first eligible action":

1. Bite: 4+ combo points, Rip window and energy pool met.
2. Shifting Power: when ready, at or below the energy ceiling.
3. Clearcast Shred: unless pooling for Bite.
4. Rip: refresh after expiry; prefer 5 points, 4 if the next builder then Rip is not funded.
5. Rake: refresh after expiry.
6. Shred (with Shredding Attacks) or Claw (without): build points, spend spare energy; hold while pooling.

| Rule | Cat / Shred | Hybrid / Claw |
|---|---|---|
| 4-point Bite energy (normal / Clearcasting) | 75 / 45 | 90 / 90 |
| 5-point Bite energy (normal / Clearcasting) | 70 / 40 | 70 / 35 |
| Shifting Power energy ceiling | at most 55 | at most 53 |
| Rip window (time left on Rip to allow Bite) | at least 3 s | at least 4 s (3 s in fights up to 60 s) |

While pooling: pause paid builders; keep bleeds and Shifting Power going.

Which set applies is decided from talents: Shredding Attacks (16966, 3 ranks) lowers Shred's
energy cost by 6 per rank (and Lacerate's rage cost), so a Shred cost below its base 60 means the
Cat / Shred build; otherwise Hybrid / Claw.

These are `ns.HINT_PRESETS` in `Modules/Hints.lua`. The APL itself
(`ui/specs/druid/feralcat/apls/adaptive.apl.json`, 238 variables) branches on talents, gear and
fight length; the addon does not reproduce that. Two differences to know:

- The addon's `ripWindow` is "warn when Rip has this little left"; the table's Rip window is "Bite
  only if Rip has at least this much left". Same number, complementary meaning. The Bite slot
  itself does not check Rip (not combinable under the API), so read the two slots together.
- The Rake warning default (2 s) is ours; the summary only says "refresh after expiry".
