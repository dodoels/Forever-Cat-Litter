# In-game verification

Nothing in this addon has run in the Forever client yet. This is the list for the first session,
ordered so the riskiest assumptions come first. Record results in `api-notes.md` (change the
confidence, add the date) and tick the box here.

Setup: install, `/reload`, then `/fcl status` and `/fcl debug`. If the HUD is missing, `/fcl
status` prints the last error.

## 1. Loads cleanly

- [ ] No Lua error on login or `/reload` (check with EllesmereUI enabled and disabled).
- [ ] `/fcl` opens the window; every page opens; a Chinese client shows Chinese.
- [ ] `/fcl preview cat` (and bear, caster, moonkin) shows sample values; closing the window ends it.

## 2. Assumptions that decide whether a feature works

- [ ] **Background energy.** In caster form after leaving Cat Form, does the thin energy bar rise
      (about 10 per second with 5/5 Furor), and hold still in Bear Form? Run
      `/dump UnitPower("player", 3)` in each form. If it reads 0 or never changes, the bar needs a
      model (see `api-notes.md`).
- [ ] **Shift counter in combat.** On a target dummy the number drops by one per shapeshift and
      never shows two digits at once or goes blank. Compare with mana and the tooltip cost.
- [ ] **Curves on energy.** In Cat Form in combat with 4+ combo points: the Bite slot lights at the
      configured energy and the Pool slot is lit below it; Shifting Power lights at or below its
      ceiling.
- [ ] **Clearcasting.** A proc lights the glow in combat in Cat, Bear and caster form; it ends when
      the free cast is used. Note which watched ability worked in each form.
- [ ] **Rip / Rake timers.** The icon appears on the slot when the debuff is applied, with a
      swipe; the red glow appears in the last seconds (default 3 s and 2 s). Check `/fcl debug`
      for "expiry glow refused".
- [ ] **Native Cooldown Manager.** `/fcl status` says top and bottom row source `native`; the rows
      match the game's Essential and Utility lists and order; the game's bars are invisible;
      opening the game's Cooldown Manager settings shows them again.
- [ ] **No taint.** After a few fights and shapeshifts in combat: no "action blocked" message,
      action bars and stance bar still work.

## 3. Behaviour

- [ ] Cooldown icons: swipe and numbers on a real cooldown, none for the global cooldown, greyed
      while on cooldown, tinted when out of power.
- [ ] Combo points follow the target (switch targets with points on one).
- [ ] Shapeshifting in combat re-stacks the blocks without the main bar moving.
- [ ] Unlock, drag, lock; position survives `/reload`. Scale 0.5 to 2 keeps borders one pixel.
- [ ] Profiles: copy, switch, reset, export, import on another character.
- [ ] Themes and layouts apply; LibSharedMedia textures listed when present.

## 4. With EllesmereUI

- [ ] Its options show a "Cat Litter" section; the toggles work; the button opens our window.
- [ ] Its unlock mode can move the HUD and the position is kept.
- [ ] With its Cooldown Manager on: its bars still show icons (we must not have hidden them).
- [ ] The options window takes its accent colour.
- [ ] The cooldown prompt appears after login with its Cooldown Manager on; each of the three
      buttons does what it says ("Use Cat Litter's rows" must leave the module disabled after the
      reload); it does not come back after "Keep both".

## 4b. Class gate

- [ ] On a non-druid character: no HUD, `/fcl` is not a command, no Lua error.

## 5. Looks

- [ ] Compare each theme against the reference screenshots; note anything that reads badly at
      1080p, 1440p and ultrawide.
- [ ] Glow box and shadow are nine-sliced (not stretched blobs).
- [ ] Hint slots: lit versus unlit is obvious at a glance.
