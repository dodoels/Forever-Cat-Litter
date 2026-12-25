# In-game verification

What has been checked in the Forever client and what is still open. Record results in
`api-notes.md` (change the confidence, add the date) and tick the box here.

Setup: `/reload`, then `/miao status` and `/miao debug`. If the HUD is missing, `/miao status`
prints the last error.

## Cooldown Manager sounds (2026-12-25)

- [ ] With the game's display hidden and "Use the Cooldown Manager's sounds" on, `/miao status` shows
      the right number of alerts.
- [ ] In combat: a cooldown's "ready" and "on cooldown" sounds, a buff's sound when it comes and when
      it goes, a spell name read aloud on a cast and on Clearcasting.
- [ ] A "Short" sound plays (cooldown and buff).
- [ ] With the game's display on, every alert plays once.

## Confirmed by the owner (2026-11-17, version 0.1.0)

- [x] The addon loads and the HUD shows in Cat Form.
- [x] Background energy reads correctly outside Cat Form.
- [x] The shapeshift counter is right.
- [x] The game's Cooldown Manager list is read correctly.
- [x] Hiding the game's Cooldown Manager from the addon does **not** work. Removed in 1.0.0; the
      player switches the game's own display off in the game's settings.

Found in the same session and fixed in 1.0.0 (need a re-check): the HUD moved when the form
changed; the top row wrapped to a second line; abilities of other forms showed in the top row;
hints sat in their own row; paw combo points were tiny and bunched.

## Open: 1.0.0 changes to check first

- [ ] **Nothing moves on a shapeshift.** Cat ↔ Bear ↔ caster, in and out of combat: the main bar,
      second row, combo row and badges stay exactly where they are.
- [ ] **Top row.** One line, centred; in Cat Form no Primal Bite or Starfire; in Bear Form only
      bear abilities.
- [ ] **Hints on icons.** With Rip, Rake, Ferocious Bite and Shifting Power tracked in the game's
      Cooldown Manager: Bite gets a gold border when energy is enough at 4 / 5 points and a blue one
      while pooling; Shifting Power gets a gold border when ready at or below the ceiling.
- [ ] **Rip / Rake timers.** A swipe and countdown appear on the Rip / Rake icon while the debuff
      is on the target; a red border in the last seconds. `/miao debug` prints "expiry border
      refused" if the client rejects it.
- [ ] **Energy bar marks.** Marks appear at the Bite numbers once you have 4 / 5 points and at
      Shifting Power's ceiling; they move when Clearcasting procs.
- [ ] **Build detection.** `/miao status` prints `shred` with Shredding Attacks and `claw` without.
- [ ] **Clearcasting art.** Blue arcs bounce left and right of the bars on a proc, in Cat, Bear and
      caster form; they end when the free cast is used.
- [ ] **Combo points.** Five points across the full width; the Kitten theme's paws are large.
- [ ] **Game settings page.** Esc → Options → AddOns shows Miao Litter; its button opens the window.
- [ ] **Old profile.** The 0.1.0 profile came through the upgrade without errors.

## Open: 1.1.0 cast sounds

- [ ] Put an .ogg in `_forever_\Interface\AddOns\MiaoSounds\`, add a rule for Rip with that
      path: Test plays it; casting Rip (any rank) plays it, in and out of combat.
- [ ] A rule set to "cast or channel starts" on Healing Touch plays as the cast begins; one on
      Tranquility plays as the channel begins.
- [ ] A file copied in while the game runs: does `/reload` find it, or is a restart needed?
- [ ] A .wav file and an .mp3 file play too; the channel setting follows that volume slider.
- [ ] Add, delete, move up / down, and the note all keep their values after `/reload`.

## Open: 1.1.0 bear / moonkin hints, icon look, no-bleed X

- [ ] Bear: Primal Bite, Maul, Enrage borders light at the right rage in combat; Maul waits for
      rage for both while Primal Bite is ready.
- [ ] Bear: Lacerate, Faerie Fire, Demoralizing Roar timers sit on their icons; red near the end.
- [ ] Bear: Maul's green check comes on when it is queued and goes after the swing; the gold border
      is off meanwhile.
- [ ] Bear, switched on: the Roar icon in the top row is red on an enemy without a reduction, shows
      the time left with one; the Stoneshield icon counts down after the potion.
- [ ] Bear: Barkskin / Frenzied Regeneration light at low health (`UnitHealthPercent` curve).
- [ ] Five-second rule (2026-12-03, off by default): switch it on, cast in caster form, shift to
      cat inside five seconds: the shade follows to the second row's mana bar and ends on time.
- [ ] Tracked buffs (2026-12-03, off by default): Eclipse ticked in the Cooldown Manager shows
      with its charges as an icon above the cooldowns, in and out of combat; centred; the border near the end; a
      Cooldown Manager Tracked Buffs entry shows; an item proc added by ID shows; with the game's
      display hidden too; nothing in the HUD moves when the line is switched on.
- [ ] Tracked bars (same day): bars under the HUD with icon, name and time left, emptying as the
      buff runs out; past the cast bar; above / growing up.
- [ ] Fixed places (2026-12-24, off by default): with three or more buffs ticked, each comes up in
      its own place in the Cooldown Manager's order, in and out of combat, and the others don't move
      when one ends; the player's own debuff on a target too, also after changing target; the switch
      works without a reload; the same for the bars.
- [ ] Preview mode shows sample buffs, bars and the five-second shade.
- [ ] Bear (PR 1256 sync, 2026-11-29): Maul border as soon as Maul is affordable (not waiting
      for 20 rage); Frenzied Regeneration border at 28% health; no Enrage border by default.
- [ ] Cat / Shred (same sync): Bite border at 4 points from 65 energy.
- [ ] Moonkin: Moonfire / Insect Swarm timers; gold border on Starfire while Eclipse is up;
      Innervate at ≤ 40% mana.
- [ ] Rage bar marks (Maul, Primal Bite) and the mana bar mark (Innervate) sit where expected.
- [ ] Icon shape Rounded and Circle: cooldown icons, shapeshift counter cells and the Clearcasting
      icon (with a round glow) all take the shape; icon, border, cooldown swipe too; overlays
      look right; hint borders follow after `/reload`.
- [ ] Target an elemental, an undead, a mechanical: red X on Rip and Rake (cat) and Lacerate (bear); a beast: no X; unticking a type removes its X. Works in Chinese too.

- [ ] Move the HUD (our `/miao unlock`, and EllesmereUI's unlock mode, also attached to another
      element and with HUD scale ≠ 1), change a colour or size: the HUD stays put; `/reload`: same.

## Open: next version — game's display prompt, tracking reminder

- [ ] Without EllesmereUI's Cooldown Manager and with the game's display on: the prompt appears a
      few seconds after login; "Use Miao Litter's rows" switches the game's display off, no
      "action blocked" message; our rows still show the tracked list.
- [ ] The Cooldowns page switch turns the game's display on and off.
- [ ] Untrack Rake in the Cooldown Manager: the reminder names it at next login; "Open the
      Cooldown Manager" opens its settings; "Don't remind me" sticks.

## Cast bar

- [x] 2026-11-18 (owner): "replace" shows only Miao Litter's cast bar after a /reload (once the
      take was repeated on entering the world and at cast start).

## Open: cast bar (next version)

- [ ] Wrath / Healing Touch: the bar fills over the cast with the name and "elapsed / total";
      Tranquility drains; interrupted or cancelled casts make it go away at once.
- [ ] In combat too (cast times may be secret).
- [ ] With EllesmereUI's Resource Bars off, this is the only cast bar; with the game's own cast
      bar visible as well, two show (the game's is never touched).

## Open: welcome (next version)

- [ ] A fresh account / cleared saved variables: the welcome appears once; "Open the settings"
      lands on the Welcome page; it does not come back.
- [ ] The Welcome page's buttons open General, unlock the HUD, open Cooldowns.
- [ ] With SharedMedia installed, its textures and fonts are in the Appearance lists.

## Open: onboarding (next version)

- [ ] Druid with the game's display and EllesmereUI's CDM and Resource Bars on: one prompt lists
      all three; "Turn them off" reloads; afterwards none shows on this druid.
- [ ] Log into another character: EllesmereUI's parts and the game's display are as they were.
- [ ] Back on the druid: the game's display is off again; `/reload` and logout put it back
      in between (check on another character).
- [ ] The tracking reminder no longer names Ferocious Bite, Maul or Moonfire.
- [ ] Our EllesmereUI page and the Miao Litter page inside EllesmereUI's options switch its parts
      per character.

## Open: swing timer and GCD

- [ ] Cat and Bear: the swing line fills over each swing and restarts on the next; orange while
      Maul is queued, white again when it goes off.
- [ ] GCD: the line runs once around the main bar per GCD (about 1 s as a cat, 1.5 s otherwise),
      in and out of combat; nothing while idle.

## Open: 1.2.0

- [ ] Travel Form shows background energy in the second row.
- [ ] Equip / unequip the Idol of Shifting Tides: the shapeshift count changes at once; with Rune
      of Metamorphosis up it shows the top count, and drops back when the buff ends.
- [ ] Health bar: off by default; switched on it sits under the second row, follows health in
      combat, value / percent text.

## Open: assumptions still unverified

- [ ] Curves work on energy in combat (Bite, Pool, Shifting Power hints and nothing else depend on it).
- [ ] Clearcasting is seen in Bear and caster form (Maul / Swipe / Wrath cost drops to 0).
- [ ] No taint: after fights and shapeshifts, no "action blocked", action bars still work.
- [ ] The second row's two half-height bars in Bear Form are readable at the default height.

## Behaviour

- [ ] Cooldown icons: swipe and numbers on a real cooldown, none for the global cooldown, greyed
      while on cooldown, tinted when out of power.
- [ ] Combo points follow the target.
- [ ] Unlock, drag, lock; position survives `/reload`. Scale 0.5 to 2 keeps borders one pixel.
- [ ] Profiles: copy, switch, reset, export, import.
- [ ] Themes and layouts apply; LibSharedMedia textures listed when present.

## With EllesmereUI

- [ ] Its options show a "Miao Litter" section; the toggles work; the button opens our window.
- [ ] Its unlock mode can move the HUD.
- [ ] The cooldown prompt appears with its Cooldown Manager on; each button does what it says.

## Class gate

- [ ] On a non-druid character: no HUD, `/miao` is not a command, no Lua error.

## Shapeshift fix (experimental, 2026-12-07)

- [ ] Off by default; the Experimental page shows the section, sources, switch and disclaimer.
- [ ] On: in Cat Form, a key on the default bar with `/cast !Cat Form` cancels on press and is back
      in Cat Form on release, with abilities usable at once.
- [ ] The same key in caster form or another form shifts normally (no split).
- [ ] `/cast [form:3] !Cat Form; [form:1] !Bear Form` on one key works in both forms.
- [ ] With EllesmereUI action bars: same as above.
- [ ] Other keys on the bars behave exactly as before; switched off, every key is back.
- [ ] Modifier key (e.g. SHIFT-1): letting go of SHIFT first still shifts back.

## Spell queue window (experimental, 2026-12-07)

- [ ] Off by default; `/dump C_CVar.GetCVar("SpellQueueWindow")` unchanged.
- [ ] Switched on: the slider starts at the game's default; moving it changes the value above.
- [ ] Switched off, and after a logout: the previous value is back.
