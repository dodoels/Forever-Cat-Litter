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

**Source since 2026-11-29: upstream PR 1256** ("[Druid] Consolidate Feral rotations, weights and
default presets", head 829fd7932d, **not merged yet**: the numbers may still move before it
lands) for cat and bear, upstream master 9b01078257 for balance. The APLs are siml text now
(`feralcat/apls/adaptive.apl.siml`, `feralbear/apls/adaptive.apl.siml`, `balance/defaults.siml`);
`tools/sync_wowsims.py` reads the `var ${Name} = value` lines and two literals, with `--apls`
pointing at a folder holding the PR's files. Re-run it against `origin/cn` once the PR is merged
and pulled there.

Cat (`var` names in the APL; the two presets are the sim's default builds, `feralcat/presets.ts`:
"Cat" = Shredding Attacks 3 + Blood Frenzy 2, "Hybrid" = neither):

| Number | Cat / Shred | Hybrid / Claw | APL variable |
|---|---|---|---|
| Bite from | 4 points | 5 points | Bite minimum CP with / without Blood Frenzy |
| Bite energy | 65 (was 75) | 75 (unused at 5 points) | Bite energy target with two Blood Frenzy points / Bite energy target |
| Bite energy at 5 points | 60 | 60 | Reduced Bite energy target |
| Bite energy with Clearcasting | 45 | 45 | Bite energy target with Clearcasting |
| Bite needs Rip left | 4 s (was 3) | 4 s | Bite minimum Rip remaining with / without Blood Frenzy |
| Shifting Power at or below | 53 | 53 | Shifting Power energy ceiling |

In the APL and not modelled (the addon can't read the talent rank, the fight length or the gear):
one Blood Frenzy point (Bite at 85); Hybrid with Howling gear (Shifting Power at 48 when its
cooldown is under 8 s, paid builders from 70 energy); Ferocity Hybrid (builders from 65); fights
of 60 s or less (Claw Bite with 2 s of Rip left); Rip at 4 points only with Blood Frenzy 2 and
no Shifting Power; Rake while more than 3 s of fight remain; Bite at 5 points and 95 energy on a
bleed-immune target; Thistle Tea at 15 energy; the Ravage opener distances.

Bear: Faerie Fire when it is not on the target; Demoralizing Roar unless the attack-power
reduction is covered; Primal Bite; Lacerate; Swipe when Lacerate isn't known or the target is
bleed-immune with 30 rage (no hint); Maul whenever affordable, leaving rage for a Primal Bite
ready within 1.5 s ("Maul minimum rage" 20 is gone: `hints.bear.maulRage` is now the player's own
floor, 0 by default). Off the GCD: Barkskin at ≤ 60% health, Frenzied Regeneration at ≤ 28% (was
< 25%; a literal in its line, read by the sync tool). Enrage left the priority list (prepull
only): its hint is off by default. New and not modelled: reactive trinkets (Vigilance Charm ≤ 40%,
Defiler's / Arathor's Talisman ≤ 50%, both ≤ 30% while Barkskin is up; Adaptive Combat Assistant
≤ 20%). DB v12 moves `maulRage` 20 -> 0, `frenziedHealth` 25 -> 28 and turns the Enrage hint off
for profiles that still had the old defaults.

Balance (upstream master 9b01078257, `balance/defaults.siml`; no number the hints use changed):
Innervate below 40% mana with more than 30 s left (or below 10%), or with 380 s or more left when
100 s of regeneration would not cap mana; Moonfire and Insect Swarm when not on the target (up to
4 targets, more than 8 s left); Starfire while Eclipse (408255) has charges (more than one, or not
already casting Starfire); Wrath. New and not modelled: Revelation (aura 1323400, a proc) spent on
Starfire, or on Hurricane at 3+ targets; Wrath when a dot would fall during the cast; Hurricane
at 5+ targets.

Other IDs used: Ferocious Bite 22568 (ranks 1328618, 22568, 22827, 22828, 22829, 31018), Shred
5221, Claw 1082, Maul 6807, Swipe 779, Wrath 5176, Moonfire 8921, Healing Touch 5185, GCD 29515.
The cooldown catalogue is `S.COOLDOWNS` in `Core/Spells.lua`. Berserk 417141, Survival Instincts
408024 and Starsurge 417157 exist in the data but the sim does not register them for Forever
druids; they are listed and only show if the character knows them. Tiger's Fury (5217) and
Faerie Fire (Feral) (16857) are not in the Forever data and are not listed; Faerie Fire is 770 in
every form.

## Feral cat rotation (hint defaults)

From wowsimscn-forever `feralcat/apls/adaptive.apl.json` since "Simplify single-target Cat and
Bear APLs" (513fc9b9dd, 2026-11-17; synced 2026-11-19 at 4d9e2c1b57). The same thresholds are on
miao.tips' rotation page. Top to bottom:

1. Bite on the last global of the fight (2+ points).
2. Bite: enough combo points, Rip window and energy met.
3. Shifting Power: ready and at or below the energy ceiling.
4. Bite when Rip can't finish before the target dies (5 points).
5. Clearcast Shred.
6. Rip: 4 points (5 when it is free to wait), not on the target, 8+ s of fight left.
7. Rake: not on the target, 6+ s of fight left.
8. Shred (with Shredding Attacks) or Claw (without): build points; hold while pooling for Bite.

The APL now branches on Blood Frenzy (16958), which the addon can't read (passive talent). The
presets stay keyed on Shredding Attacks: Cat / Shred is read as "with Blood Frenzy", Hybrid / Claw
as "without", as before.

| Rule | Cat / Shred | Hybrid / Claw | APL variable |
|---|---|---|---|
| Bite from | 4 points | 5 points | `Bite minimum CP with / without Blood Frenzy` |
| 4-point Bite energy (normal / Clearcasting) | 75 / 45 | none | `Bite energy target`, `... with Clearcasting` |
| 5-point Bite energy (normal / Clearcasting) | 60 / 45 | 60 / 45 | `Reduced Bite energy target`, `... with Clearcasting` |
| Shifting Power energy ceiling | at most 53 | at most 53 | `Shifting Power energy ceiling` |
| Rip window (time left on Rip to allow Bite) | at least 3 s | at least 4 s (2 s in fights up to 60 s) | `Bite minimum Rip remaining with / without Blood Frenzy` |

Not modelled: the 60-energy Bite at 4 points with two Blood Frenzy points and no Shredding
Attacks, the short-fight Claw window, pooling by combo points, fight-length conditions.

Which set applies is decided from talents: Shredding Attacks (16966, 3 ranks) lowers Shred's
energy cost by 6 per rank (and Lacerate's rage cost), so a Shred cost below its base 60 means the
Cat / Shred build; otherwise Hybrid / Claw.

These are `ns.HINT_PRESETS` in `Modules/Hints.lua`. The APL itself
(`ui/specs/druid/feralcat/apls/adaptive.apl.json`) branches on talents, gear and
fight length; the addon does not reproduce that. Two differences to know:

- The addon's `ripWindow` is "warn when Rip has this little left"; the table's Rip window is "Bite
  only if Rip has at least this much left". Same number, complementary meaning. The Bite slot
  itself does not check Rip (not combinable under the API), so read the two slots together.
- The Rake warning default (2 s) is ours; the summary only says "refresh after expiry".
