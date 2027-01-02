# Changelog

## 1.9.11

- "Every ability and its time left in every form" (Cooldowns > Both rows) is now a choice: Off, Always
  on, or BG only (battlegrounds). If you had it on, it is now "Always on".

## 1.9.10

- New setting: Rotation Hints > Faerie Fire > "Cooldown number". Faerie Fire's cooldown and its time
  left were drawn on top of each other; the cooldown number can now go to the bottom of the icon or be
  hidden. Unchanged until you pick one.
- Fixed a rare "action blocked" message in combat that named Miao Litter (SetHiddenGroupBuffs). The
  addon now works out your Cooldown Manager lists on a copy of its own instead of asking the game's.

## 1.9.9

- New switch, off by default: "Every ability and its time left in every form" (Cooldowns > Both rows).
  Both rows show everything you track in any form, and the time left on your bleeds, Moonfire, Insect
  Swarm and Demoralizing Roar keeps showing after you shapeshift. It also adds the time left of your
  own Regrowth and Rejuvenation on yourself. Made for playing across forms, such as PvP.
- "Add from the druid list" now offers Moonfire, Insect Swarm, Regrowth and Rejuvenation.

## 1.9.8

- Cooldown icons: the countdown could go missing while a spell was still on cooldown, when the game
  briefly mixed its cooldown up with the global one. The icons now read it at the moment the game
  says it is right.
- An error in one part of the addon no longer repeats over and over, and `/miao status` now shows
  errors it used to miss. If something looks wrong, please send us that line.

## 1.9.7

- New switch, off by default: "Use the Cooldown Manager's sounds" (Sound Settings). Plays the sound
  alerts you set in the game's Cooldown Manager, spell names read aloud included; the game stops
  playing them once its own display is hidden.
- The Cast Sounds page is now called Sound Settings.

## 1.9.6

- Tracked Buffs and Tracked Bars: "Fixed places", off by default. Every buff keeps its own place, in
  the order of the game's Cooldown Manager, instead of lining up in the order they went up.

## 1.9.5

- New setting: the font of the cooldown and time left numbers on the icons (General and Appearance >
  Textures and Fonts > Countdown font). It stays on the game's font until you change it.
- About: credits for the Druid Discord community and the addon's contributors.

## 1.9.4

- Bear: a green check on Maul while it is queued (NerdEgghead). Maul's gold border now waits for a
  living enemy as your target and goes away once Maul is queued. A switch each.
- Bear, off by default: Demoralizing Roar in the top cooldown row even if you didn't add its icon.
  It shows the longest attack power reduction on the target, anyone's, and turns red when an enemy
  has none (NerdEgghead).
- Bear, off by default: the time left on Greater Stoneshield Potion's armor buff, in the top
  cooldown row (NerdEgghead).
- Options: the timers on the target moved to the cat, bear and moonkin sections of Rotation Hints.

## 1.9.3

- Health bar: its text (value, percent, or both) now shows on a bar from 5 high, in a smaller
  font, as the option says. Below 8 it used to show nothing.

## 1.9.2

- New setting: the font of spell names on the cast bar and the tracked bars (General and
  Appearance > Textures and Fonts > Spell name font). It stays on the game's font until you
  change it.

## 1.9.1

- Moonfire and Insect Swarm timers show in every form that can cast them, caster form included,
  not only in Moonkin Form.

## 1.9.0

- New page "Experimental" above About, with the Shapeshift Fix (off by default): a macro that
  shifts you into the form you are already in (/cast !Cat Form in Cat Form) no longer locks your
  abilities for two seconds. Press to leave the form, let go to shift back; your macros and key
  bindings stay as they are.
- Experimental: a slider for the spell queue window (the setting changed with
  /console SpellQueueWindow), off by default. Your previous value comes back when you switch it
  off or log out.

## 1.8.2

- Options: the settings area has a soft, dark cat painting behind it (art by Alexandr Karpov).
- About: a longer tribute to Kuron.

## 1.8.1

- Fixed: Tracked Buffs and Tracked Bars showed nothing at all.
- Tracked Buffs and Tracked Bars now also show what you put on your target, as the game's Cooldown
  Manager does: Moonfire, Demoralizing Roar and the like, after your own buffs.
- Options: every section title says in a few plain words what it is for. The intros, the
  EllesmereUI page and the top of Cast Sounds are always open.
- Cast Sounds: a sound can also play when a spell's cooldown is ready, or when your target starts
  casting (any spell: the game doesn't tell addons which one in combat). Your sounds look
  different from the addon's own sections, and a new sound opens right away.
- The tribute line sits next to the author's name at the top of the window.
- Tracked Bars has its own page. In Chinese, page and list names follow the game's Cooldown
  Manager wording.
- /miao status shows what the tracked buffs and tracked bars read, built and show.

## 1.8.0

- The settings window is rearranged: pages in groups, General and Appearance on one page, and the
  preview buttons in a bar across the bottom. The welcome page shows a map of the HUD: point at a
  part to find it and click it to open its settings. Sections start folded, so each page opens as a
  list of its parts: click a title to open it (Welcome and About are shown whole). The window
  always opens on the welcome page.
- Rotation Hints: the cat numbers moved into the cat rotation section, and the bleed immunity
  mark says plainly that it doesn't work inside instances.
- New page "Buffs": the game's Cooldown Manager lists Tracked Buffs and Tracked Bars
  can be shown by Miao Litter too. Tracked buffs are a line of small icons above the cooldowns;
  tracked bars are timer bars under (or above) the HUD. Both show time left and stacks, both are
  off by default, and each has its own size, place, offsets and form switches. What shows follows the
  game's Cooldown Manager, as the cooldown rows do; you can also add a buff it doesn't offer by
  spell ID, for example an item's effect. Preview mode shows samples.
- Five-second rule: the bar that shows mana is shaded for five seconds after you spend mana (a
  shapeshift counts), and the shade withdraws as the time passes. Resource Bars > Five-second
  rule, off by default, with its own colour.

## 1.7.18

- Cooldown icons sweep for the global cooldown too, like the game's action bars: Cooldowns >
  Both rows > "Global cooldown swipe", on by default, with its own colour (lighter than a
  cooldown's) and no numbers. A spell whose own cooldown is longer keeps its own swipe;
  abilities off the global cooldown (Maul) and items don't sweep. Idea and first version by
  Nidjo.

## 1.7.17

- Combo points: after switching targets, a point from the first attack on the new target now
  shows. It could stay hidden when you had the same number of points on the old target.

## 1.7.16

- Rotation hints follow the latest wowsims feral rotations (an upstream change still in review):
  - Cat / Shred: Ferocious Bite at 4 points from 65 energy (was 75), and with 4 seconds of Rip
    left (was 3).
  - Bear: Frenzied Regeneration at 28% health or lower (was below 25%). Maul lights as soon as
    it is affordable, still keeping rage for a ready Primal Bite; "Maul rage threshold" is now
    your own extra floor (0 by default). The Enrage hint is off by default, since the rotation
    only uses Enrage before the pull; turn it back on under Rotation hints if you want it.
  - If you had changed the bear numbers yourself, yours are kept.
  - Moonkin: no change.

## 1.7.15

- With Show set to "In combat" (or "In combat or with a target"), the HUD now appears as soon as
  combat starts; it used to wait for a target change. The combat opacity switches at once too.
  Thanks to Nidjo for the report and the fix.

## 1.7.14

- Each cooldown row can have its own opacity: "Own opacity for this row" on the row's page, with
  its own "Opacity when ready", "Opacity on cooldown" and "Only show while on cooldown". Off by
  default, so both rows keep following the settings under Both rows.
- Cooldowns > Both rows: "Timers and hint borders fade with the icon". Off by default: the timers
  and rotation hint borders stay fully shown on a faded or hidden icon, as before.
- Starfire is in Cooldowns > "Add from the druid list". The game's Cooldown Manager doesn't offer
  it, so Eclipse's gold border and charges had no icon to show on.

## 1.7.13

- With EllesmereUI, the HUD no longer goes back to its default place after a loading screen or
  a relog when you moved it with /miao unlock. Moving it in EllesmereUI's unlock mode still works.
- Round and rounded icons: the Rip, Rake, Lacerate and other timers now darken in the icon's
  shape instead of a square (after a /reload).
- Keybinds on the icons: long keys are shortened (sSp for Shift-Space, M4 for mouse button 4)
  and made smaller if they still don't fit, so they stay on the icon.
- Cooldowns > Both rows: "Countdown text size" for the numbers on the icons and the aura timers
  (the timers after a /reload). 0 keeps the game's size, as before.

## 1.7.12

- Every file of the addon now starts with its licence (GPL version 2), the author's name and the
  tribute to Kuron. Nothing changes in the game.

## 1.7.11

- Cooldowns > Both rows: "Show keybinds" puts the key bound on your action bars on each icon
  (the game's bars or EllesmereUI's), with its size, position and colour. Off by default.
- Shapeshift Counter: "One on each side" is now called "Shapeshifts left, Shifting Power right".
  Shifting Power is a Feral talent shown in Cat Form only, so without it the right side is empty.

## 1.7.10

- Horizontal and vertical offsets for the cooldown rows (each row's page), the shapeshift counter
  and Clearcasting's arcs (spacing and height). All 0 by default, so nothing moves until you set
  them. A moved row keeps its room in the HUD, so the rest stays where it was.

## 1.7.9

- Each combo point has its own colour (Resource Bars > Combo points). Your current colours are
  kept: points 1 to 4 take the combo point colour, the fifth its own.
- Clearcasting's arcs: their own width, height and colour. Your current size and colour are kept.

## 1.7.8

- Demoralizing Roar is in Cooldowns > "Add from the druid list". The game's Cooldown Manager only
  offers it as a bar, so its time left on the target had no icon to show on.

## 1.7.7

- Same as 1.7.6, which didn't reach CurseForge.

## 1.7.6

- Abilities the target is out of range of (Feral Charge, Faerie Fire, ...) turn red-grey on the
  cooldown icons, as in the game's Cooldown Manager. A switch under Rotation Hints > Range.
- Cast Sounds: a sound file of your own when Clearcasting procs.

## 1.7.5

- The blue mark on the energy bar (Shifting Power's energy ceiling) now shows only while Shifting
  Power is ready or within 3 seconds of it. Change the seconds, or have it always shown, under
  Rotation Hints.

## 1.7.4

- The timers on the target (Rip, Rake, Pounce, Lacerate, Faerie Fire, Demoralizing Roar, Moonfire,
  Insect Swarm) and the bleed immunity mark no longer go away when a form's rotation hints are
  turned off. Each timer has its own switch, now in its own section at the top of Rotation Hints.
  Had the hints off? The timers show again; turn off the ones you don't want.
- `/miao status` tells why a timer isn't on its icon.
- Barkskin no longer fades or hides outside caster form: it can be cast in every form.

## 1.7.3

- Prowl and Pounce are no longer added to the top cooldown row. Want them? Add them under
  Cooldowns > Add from the druid list.
- "Remove from this row" now removes Prowl, Pounce and other spells you added yourself; before,
  some of them stayed.

## 1.7.2

- Faerie Fire and Demoralizing Roar: a green + in the corner of the icon when the one on the target
  is someone else's (the time left already counts anyone's).
- Demoralizing Roar's time left also counts Demoralizing Shout, Hex of Weakness, Demoralizing
  Screech and Vindication, and Faerie Fire's counts Curse of Recklessness: only one of each group
  applies, so with another class's up there's no need to cast yours.
- New option under Cooldowns: show one decimal on the countdown numbers below a number of seconds
  (off by default).

## 1.7.1

- Prowl and Pounce now appear in the top cooldown row in Cat Form (the game's Cooldown Manager
  doesn't offer them). Already placed or removed them yourself? Then nothing changes.

## 1.7.0

- Pounce: time left on its bleed, on the Pounce icon (the game's Cooldown Manager can't show it).
  Pounce also gets the bleed immunity mark.
- Bleed immunity: elementals, undead and mechanicals now get a yellow ? on Rip, Rake and Lacerate
  instead of a red X, since some of them take bleeds. Your bleeds decide: the red X once the
  target is immune to one, and a Rip that lands clears the ?. Remembered per kind of enemy until
  you log out.
- Mana text now shows on the default mana row (in a smaller font); before, it needed the row to
  be at least 8 high.

## 1.6.2

- Powershifting (for example `/cast !Dire Bear Form`) no longer leaves the HUD showing caster form.

## 1.6.1

- The Clearcasting alert shows in caster form again: out of combat it now goes by the buff itself,
  and in combat any spell Clearcasting makes free can show it.
- `/miao status` lists the state of each aura timer, to help with reports.

## 1.6.0

- Rotation hints follow the latest wowsims rotation: Ferocious Bite at 5 combo points from 60
  energy (45 with Clearcasting); the Hybrid / Claw build uses Bite from 5 combo points only, so
  its 4-point ring and mark are gone; Shifting Power up to 53 energy; Enrage lights when rage is
  short of Lacerate.
- The cast bar is now off by default (and switched off once on update); turn it on under
  Resource Bars, Cast Bar. With it off you have the game's own cast bar.
- The cast bar's description in the settings now says how to go back to the game's own cast bar.

## 1.5.3

- Lacerate (and every other aura timer whose aura stacks) shows its stacks next to the time left.
  Its own switch on the Rotation Hints page.

## 1.5.2

- Faerie Fire now shows its time left on the target in every form (Cat, Moonkin, caster, Travel),
  as it did in Bear Form, instead of only its cooldown. Each form has its own switch in the new
  Faerie Fire section of the Rotation Hints page.

## 1.5.1

- The cast bar replaces the game's own by default, so there is only one: while Miao Litter's is
  on, the game's cast bar stays away (switch back any time; a reload resets it too). You can also
  keep the game's and show Miao Litter's only when it is hidden, or show both.
- The cast bar now also shows when the HUD is hidden (out of combat, without a target or while
  mounted, if you set it that way), and it is always fully visible.
- Turning Miao Litter off in its settings gives the game's cast bar back right away.

## 1.5.0

- New: a cast bar under the HUD (or above it), only while you cast. Turning off EllesmereUI's
  Resource Bars also removed its cast bar; this one takes over. Its own switch, size, position and
  colours on the Resource Bars page.
- New Welcome page at the top of the settings: what Miao Litter is, how much you can change, and
  where to start.
- The first-login prompt now says hello, and a first login with nothing to turn off gets a short
  welcome too (once). Both suggest a SharedMedia addon for more bar textures and fonts.
- The swing timer now has its own thin row at the bottom of the bars, so the main bar is less
  crowded. You can put it back inside the main bar (Resource Bars page, Swing timer, "Where").
- The second row shows a dark bar in a form that has nothing for it (for example Moonkin with
  background energy off), like the combo point row, instead of an empty gap. A gap is an option.
- The block order on the General page lists every row, including the health bar and the swing timer.

## 1.4.1

- Shapeshift counter: choose which forms are counted and their order (the big cell is your current
  form; in caster form, the first of your order). Shapeshift Counter page, "Forms".
- Combo point colours can also be set right in the combo points section of the Resource Bars page.

## 1.4.0

- First login: one simple prompt lists what Miao Litter replaces (the game's own cooldown
  display, EllesmereUI's Cooldown Manager and Resource Bars) and turns them off, for this
  character only. Your other characters keep their setup.
- The EllesmereUI page, and the Miao Litter page inside EllesmereUI's options, can switch those
  EllesmereUI parts on and off for this character.
- The tracking reminder only asks for abilities the Cooldown Manager can actually track (no more
  Ferocious Bite, Maul or Moonfire).
- A note on the no-bleeds option: on Forever some undead, mechanical and elemental enemies still
  take bleeds.
- A tribute to Kuron under the author's name in the settings window.

## 1.3.1

- The global cooldown line is thinner, glows, and takes a highlight colour that contrasts with the
  main bar (blue on energy, cyan on rage, gold on mana), led by a soft glowing dot. Your own colour
  and the dot are options.
- The swing timer's dark background strip has an opacity setting.
- The swing timer also shows in caster form (you can melee there too).
- Fixed: the global cooldown line around the main bar only showed now and then in Cat Form, when
  abilities were pressed back to back.

## 1.3.0

- New: a swing timer, a thin line inside the bottom of the main bar, in Cat and Bear Form. It
  turns orange while Maul is queued.
- New: the global cooldown as a line that runs once around the main bar's border.
- Both can be switched off, each on its own (Resource Bars page).
- Fixed: the first-login reminder about untracked abilities drew its text under the buttons
  when the list was long.

## 1.2.0

- New: a health bar (off by default; Resource Bars page). It sits under the second row and can be
  moved like the other blocks.
- Background energy now also shows in Travel Form.
- The shapeshift counter follows everything that makes a shift cheaper (Natural Shapeshifter, the
  Idol of Shifting Tides, Rune of Metamorphosis, set bonuses) as soon as it changes; a free shift
  shows the top count.
- Fixed: "Use Miao Litter's rows" in the EllesmereUI prompt could leave EllesmereUI's Cooldown
  Manager on (when your addon list has it on for that character); it is now switched off for
  the character and checked before the reload.
- First login: if the game's own cooldown display is on next to Miao Litter's rows, you are asked
  which one to keep (or both). The Cooldowns page has a switch for it.
- A reminder lists the abilities you know that aren't tracked in the game's Cooldown Manager yet
  (so they have no icon and no hint), with a button to open it. It can be turned off.

## 1.1.0

- New **Cast Sounds** tab: play your own .ogg, .wav or .mp3 file when you cast a spell. Add as many as
  you like; each has a spell (every rank counts), a sound file, when it plays (cast succeeds, or
  cast / channel starts), a volume channel, a note, and a Test button.
- Bear and Moonkin hints on your cooldown icons, from the wowsims rotations: Primal Bite, Maul,
  Enrage, Lacerate / Faerie Fire / Demoralizing Roar timers, Barkskin and Frenzied Regeneration at
  low health, marks on the rage bar; Moonfire / Insect Swarm timers, Starfire during Eclipse,
  Innervate at low mana.
- A red X on Rip, Rake and Lacerate when your target is an elemental, undead or mechanical (bleeds don't work on them; each type has its own switch).
- Icons can be round or rounded, with shaded edges or gloss, and their own border. One setting
  (Appearance → Icons) covers the cooldown rows, the shapeshift counter and the Clearcasting icon.
- Fixed: the HUD went back to its starting position after an option change, a loading screen, a
  relog or a reload when it had been placed with EllesmereUI's unlock mode (or another mover). It
  now remembers where it actually is.
- A link to the Druid Discord on the About page and in the game's AddOns settings.
- Settings tidied up: combo points moved onto the Resource Bars page; the second row's mana and
  background energy options are in one section; what a cooldown icon shows (numbers, swipe,
  greying, opacity) is set once for both rows; the hints page is grouped by form. Your settings
  carry over.
- Outside Cat Form the combo point row is filled by a dark bar instead of an empty gap (or empty,
  dimmed points, or nothing: your choice on the Resource Bars page).

## 1.0.0

First public version. (0.1.0 and 0.2.0 were private test builds.)

- Resource bars for every form: a main bar (energy, rage or mana) and one thin row under it for
  mana and background energy. Nothing moves or resizes when you shapeshift.
- Combo points spread across the bar, in five shapes.
- Shapeshift counter that works in combat: the current form, small cells for the other forms you
  know, and Shifting Power.
- Clearcasting alert: blue arcs bouncing on both sides of the bars, flash, timer line, icon, sound.
- Cat rotation hints on your cooldown icons (Rip, Rake, Bite, Shifting Power) and marks on the
  energy bar; the build (Cat / Shred or Hybrid / Claw) is detected from your talents.
- Cooldown rows fed by the game's Cooldown Manager; the top row is one centred line and shows only
  what the current form can cast.
- Six themes, five layouts, profiles with text import and export.
- Settings window (`/miao`), a page in the game's AddOns options, English and Simplified Chinese.
- EllesmereUI: accent colour, options page, unlock mode, and a prompt when its Cooldown Manager and
  Miao Litter's cooldown rows are both on.
- Druid only: on other classes the addon does nothing at all.
