# Forever API notes

What this addon relies on, where each fact comes from, and how sure it is. Confidence:

- **source** — read in Blizzard's UI source for Forever (`Gethe/wow-ui-source`, branch `forever`,
  1.60.1 build 70938) or its generated API docs.
- **reported** — verified in game by another addon's author (named), not by us.
- **assumed** — inferred; needs an in-game check (listed in `verification.md`).
- **verified** — seen in the Forever client by the owner, with the date.

When something is checked in game, change its confidence here and add the date.

## Secret values

| Fact | Confidence |
|---|---|
| In combat `UnitPower`, `UnitPowerMax`, `GetComboPoints` return secrets (`SecretWhenUnitPowerRestricted`) | source |
| `StatusBar:SetValue/SetMinMaxValues`, `FontString:SetText`, `string.format` accept secrets | reported (Catnip, 2026-09-27) |
| `SetAlpha` accepts a curve result that may be secret | reported (EllesmereUI, Blood in the Water) |
| `Cooldown:SetCooldown` rejects secrets; use `SetCooldownFromDurationObject` | reported (Catnip) |
| A FontString showing a secret has a secret size; never measure it | reported (Catnip, 2026-10-04) |
| Restrictions also apply out of combat in battlegrounds; `C_Secrets.ShouldAurasBeSecret()` / `ShouldCooldownsBeSecret()` tell | reported (Catnip, 2026-10-05) |
| `ADDON_RESTRICTION_STATE_CHANGED`, `PLAYER_IN_COMBAT_CHANGED` exist | reported (Catnip probe, 2026-10-10) |

## Decisions from secret power

`C_CurveUtil.CreateCurve()` + `SetType(Enum.LuaCurveType.Step)` + `AddPoint(fraction, value)`,
evaluated with `UnitPowerPercent("player", powerType, false, curve)`. The engine computes the
power fraction and looks it up, so the secret never reaches Lua; the result goes to `SetAlpha`.

| Fact | Confidence |
|---|---|
| The API exists with this signature (`curve` is the 4th argument) | source |
| Works in combat for mana with alpha output | reported (Catnip's shift orbs; EllesmereUI's thresholds) |
| Works for **energy** the same way (hints) | assumed |
| Works for a power that is not the displayed one (mana in Cat Form, energy in Bear Form) | assumed (Catnip does mana in Cat Form) |
| Curves can be **created** in combat | assumed not: all sets are built out of combat and on `PLAYER_REGEN_DISABLED`; the previous set is kept if creation fails |
| `UnitPowerPercent(..., CurveConstants.ScaleTo100)` gives 0–100 for text | reported (Catnip, 2026-09-27) |

Step semantics used here: a point `(x, v)` means "from fraction x upward the value is v". A band
`[from, to)` is `(0,0) (from,1) (to,0)`.

## Combo points

| Fact | Confidence |
|---|---|
| Forever combo points are per target; `UnitPower(ComboPoints)` keeps the old target's count | reported (EllesmereUI, Catnip 2026-10-03) |
| `GetComboPoints("player", "target")` is the right read; secret in combat | source + reported |
| A StatusBar with range `i-1..i` fed the raw count is full from `i` points | reported (EllesmereUI, Catnip) |
| `UNIT_COMBO_POINTS` exists | assumed (registration is guarded) |
| `COMBO_TARGET_CHANGED` fires when the points move to another target; needed because the same count on the old and the new target changes no power value | source (Blizzard `TargetBoundComboPointBar.lua`, forever branch c01a87b, registers it next to `PLAYER_TARGET_CHANGED`); the missing update itself *reported* (player, 2026-11-29). Not yet seen in game |

## Shapeshift cost

`C_Spell.GetSpellPowerCost(formSpell)` gives the mana cost the counter divides by; the counts
matched in game. **verified 2026-11-17.**

## Which form can cast what

`Core/Stances.lua` is generated from the wowsims spell rows (`tools/gen_stances.py`):
`StanceMask` lists the forms a spell needs (bit 0x1 Cat, 0x10 Bear, 0x80 Dire Bear, 0x4 Travel,
0x8 Aquatic, 0x40000000 Moonkin); a masked spell with attribute 2 bit 0x80000 can also be cast
unshifted; an unmasked spell is a caster spell (and a Moonkin one unless `StanceExclude` says
otherwise). *source (game data).* It matches what the owner saw: Primal Bite is Bear only and
Starfire cannot be cast as a cat. Ranks missing from the data are matched by spell name.

## Build detection

Shredding Attacks (16966) lowers Shred's energy cost by 6 per rank, so a Shred cost below its base
60 means the talent is taken. The cost is read with `C_Spell.GetSpellPowerCost`, using the value
seen without Clearcasting. *source for the talent's effect; the base cost of 60 is reported
(Catnip); the approach is* **assumed** *until checked in game.*

## Forms

`GetShapeshiftFormID()`: 1 Cat, 5 Bear, 8 Dire Bear, 31/35 Moonkin, 3 Travel, 4 Aquatic, 27/29
flight; nil in caster. Plain in combat. *reported (EllesmereUI).* Fallbacks: the stance bar
(`GetShapeshiftFormInfo`), then `UnitPowerType`.

## Background energy

The sim models Furor as: energy kept from Cat Form, regenerating outside Bear forms, paused in
them (`game-data.md`). The client reports that pool through
`UnitPower("player", Enum.PowerType.Energy)` while in another form. **verified 2026-11-17** (the
bar is right in game). Power events for a non-displayed power aren't relied on: the bar is also
polled every 0.2 s while visible.

## Cooldowns

| Fact | Confidence |
|---|---|
| `C_Spell.GetSpellCooldown(id).isActive` / `.isOnGCD` are plain booleans in combat; `startTime` / `duration` are secret | reported (Catnip probe 2026-10-10; EllesmereUI "clean bools") |
| A real cooldown is `isActive and isOnGCD ~= true` (`isOnGCD` is nil for off-GCD spells) | reported (Catnip) |
| `C_Spell.GetSpellCooldownDuration(id, ignoreGCD)` returns a duration object usable in combat | source + reported |
| `C_Spell.GetSpellPowerCost` stays readable in combat | reported (Catnip, 2026-10-09) |
| `isOnGCD` is only to be trusted while responding to `SPELL_UPDATE_COOLDOWN`; `isActive` carries no such warning. Read elsewhere it can be wrong both ways: a GCD's end read a frame later looks like a real cooldown for about 0.25 s, and a real cooldown can read as the GCD | Blizzard docs (SpellSharedDocumentation.lua); EllesmereUI's comments (EllesmereUICdmBarGlows.lua, EUI_ActionBars_Events.lua `RunGroup`), read 2026-12-25; not seen by us in game. Cooldowns.lua keeps the event's answer since 1.9.8 |
| (Contradicted in part by the row above) `isOnGCD` read the frame after `SPELL_UPDATE_COOLDOWN` (the rows' queued update) is still right; `C_Spell.GetSpellCooldownDuration(id, false)` on a spell the GCD holds gives the GCD's duration object (`true` leaves the GCD out); `Cooldown:SetDrawBling(false)` stops the end flash | reported (Nidjo, in game on 1.7.16, 2026-11-29: GCD swipe patch, 10 checks passed) |
| `C_Spell.IsSpellUsable` returns plain booleans | reported (EllesmereUI; still guarded) |
| Item / trinket cooldowns (`GetInventoryItemCooldown`, `C_Container.GetItemCooldown`) are plain | reported (EllesmereUI) |
| The GCD is reported on spell 29515, not 61304 | reported (EllesmereUI PR 2240) |
| Each spell rank has its own ID; `C_Spell.GetSpellInfo(name).spellID` is the known rank | reported (Catnip) |
| `C_ActionBar.FindSpellActionButtons(spellID)` returns the action slots holding a spell; expects the base spell. Slot n = page ceil(n/12), button (n-1)%12+1; pages 3/4/5/6/13/14/15 = MULTIACTIONBAR3/4/2/1/5/6/7BUTTON, pages 1 and 7-10 = ACTIONBUTTON (7-10: bonus bars, 6 + GetBonusBarOffset()) | source (Blizzard generated docs; MultiActionBars.xml / .lua, forever branch, 2026-11-24; EllesmereUI BAR_SLOT_OFFSETS / BINDING_MAP agree). **Not yet seen in game** (keybinds option, 2026-11-24) |
| EllesmereUI's bars bind keys to the same native commands (its Bar9 / Bar10: EUI_BAR9/10_BUTTONn), so `GetBindingKey(command)` gives the key | source (EllesmereUI EUI_ActionBars_Keybinds.lua, 2026-11-24) |

## Clearcasting through cost

While Clearcasting is up, an ability it makes free reports cost 0, on the player `UNIT_AURA` of
the proc and back on the one that consumes it. *reported (Catnip, 2026-10-09, with Shred).* Claw,
Rake, Maul, Swipe, Wrath, Moonfire and Healing Touch are **assumed** to behave the same. Limits: a
refresh while already up is invisible; `C_UnitAuras.GetPlayerAuraBySpellID` returns nil in combat.
Since 1.6.1 the aura wins out of combat, and in combat every known ability of the form is watched
(any one at 0 counts): a caster-form player got no alert, and Wrath's cost was the only signal.

## Native Cooldown Manager

| Fact | Confidence |
|---|---|
| `C_CooldownViewer.GetCooldownViewerCategorySet(category, allowUnlearned)` and `GetCooldownViewerCooldownInfo(id)` (`spellID`, `overrideSpellID`, `isKnown`, ...) | source |
| `viewer:GetCooldownIDs()` returns the player's ordered list for that viewer | source (`CooldownViewerMixin:GetCooldownIDs`); **verified 2026-11-17**. Not used since 2026-12-29, see the next row |
| Calling it from addon code doesn't taint | **wrong** (source, 2026-12-29): when the provider is dirty, `CheckBuildDisplayData` rebuilds the shared data on our stack and writes `displayData` and the layout manager's `notificationsCompletelyDisabled`, which `NotifyListeners` reads. Fits the owner's `ADDON_ACTION_BLOCKED` on `SetHiddenGroupBuffs` (2026-12-28, once; not reproduced). EllesmereUI's `EUI_CDM_Reconcile.lua` warns of the same |
| The list can be computed on a private copy: `CreateFromMixins` of the data provider, layout manager and serializer mixins, fed `C_CooldownViewer.GetLayoutData()` | source; ForeverAuras does it (`CDMSetup.lua`). Offline, Blizzard's own three files gave the same lists through the copy, with no event sent and nothing saved. Not yet seen in game |
| `CooldownViewerSettings:Show()` from addon code (our "open the Cooldown Manager" buttons) | runs `RefreshLayout` on our stack (source), so it can taint the same data until a `/reload`. Kept: EllesmereUI and ForeverAuras open it the same way |
| The list stays readable with the game's own Cooldown Manager display switched off | **verified 2026-11-17** (owner) |
| Fading a viewer from addon code (`SetAlpha(0)` + `EnableMouse(false)`, out of combat) hides it | **disproved 2026-11-17**: it did not hide the bars. The addon no longer touches them; the display is switched off in the game's settings |
| `Hide`/`Show`/`SetParent`/moving a viewer taints | reported (EllesmereUI, Catnip) |
| `C_CVar.SetCVar("cooldownViewerEnabled", "0"/"1")` out of combat switches the game's display without taint | reported: ForeverAuras (`CDMBackground.lua`) and EllesmereUI (`EUI_CDM_Lifecycle.lua`) set it to 1 from addon code; we set it only out of combat and on the player's choice. Not yet seen in game for "0" |
| EllesmereUI's Cooldown Manager re-anchors the viewers' item frames into its own bars and needs the viewers at alpha 1 | reported (its source, `EllesmereUICdmHooks.lua`) |
| `EventRegistry` events `CooldownViewerSettings.OnShow` / `OnHide` | source |

## AuraContainer (Rip / Rake timers)

| Fact | Confidence |
|---|---|
| `CreateFrame("AuraContainer", nil, parent, "CustomAuraContainerTemplate")`, groups via `AddAuraGroup`, filter `HARMFUL\|PLAYER`, `includeSpellIDs`, flow layout anchor and direction required | reported (Catnip, verified with Rip) |
| Cannot be created in combat; buttons are forbidden to addon code after `initializeFrame` | reported (Catnip) |
| `button:SetDurationCooldown(cooldown)` drives a swipe from the aura's real timing | reported (Catnip, Rip ring) |
| `button:SetDurationText(fontString, { textFormat = { formatString, components = {} }, textColor = { curve, property } })` with a texture escape as the text and a colour curve on `RemainingDuration` shows art only below a time left | reported (ForeverAuras, `SecretAuraSingle.lua`); the exact options shape is from Blizzard's source |
| The inline texture's opacity follows the curve's alpha; its RGB must be written in the markup | reported (ForeverAuras) |
| Our own debuffs on a hostile target pass the spell-ID filter | reported (Catnip) |
| Showing/hiding a parent of a container in combat works | reported (Catnip hides its Lacerate gate by form) |
| **Moving** a container (or what it is anchored to) in combat may be blocked | reported second-hand; the timers' holders are only re-anchored out of combat, and only when their icon frame actually changed |

A custom aura button can be given more than a swipe (`Blizzard_CustomAuraButton.lua`, forever
branch c01a87b): `SetIcon(texture)`, `SetDurationBar(statusBar, { direction, interpolation })`
(drives `StatusBar:SetTimerDuration`), `SetSpellName(fontString)`, `SetDurationText(fontString)`
(a default formatter without options), `SetApplicationCount`, `AddPandemicRegion(region)` (shown
inside the game's own "about to run out" window). One container can hold several buttons: the
candidate filter takes many spell IDs, `SetAuraGroupMaxFrameCount` caps them, `SetAuraGroupLayout`
takes `elementSpacing` / `lineSpacing`, `SetFlowLayoutAxis` makes a column, and the container is
as wide as what it shows (ForeverAuras `BlizzardAuraDisplay.lua` centres a row by hanging the
container by its middle). *source (Blizzard) and reported (ForeverAuras c421b5f);* used by
`Modules/Tracked.lua`, **not yet seen in game** (2026-12-03).

`AddAuraSlot(key, filter, { candidateFilters, initializeFrame })` makes one button for one aura.
Slots take no part in the flow layout and must be anchored by hand, in `initializeFrame`
(`Blizzard_AuraContainerShared.lua` / `Blizzard_CustomAuraContainer.lua`, forever e52e9b1; EllesmereUI
notes that an unanchored slot never renders). `SetAuraSlotCandidateFilters` and `SetAuraSlotEnabled`
change them later. *source, and reported (ForeverAuras `CDMAuraProgress.lua`);* used for "Fixed
places", **not yet seen in game** (2026-12-24). The game's own viewers keep a hidden entry's place
(`includeAsLayoutChildWhenHidden`, `CooldownViewer.xml`), *source*.

The Cooldown Manager's aura lists: categories `TrackedBuff` (2) and `TrackedBar` (3), viewers
`BuffIconCooldownViewer` / `BuffBarCooldownViewer`; an entry's aura IDs are `spellID`,
`overrideSpellID` and `linkedSpellIDs`. *source (CooldownViewer.xml, generated docs);* read like
the cooldown lists, not yet seen in game.

Also used for the bear and moonkin timers (same pattern, other spell IDs). Eclipse is a
`HELPFUL` group on `player` whose colour curve has a single point, so its border shows for as
long as the buff is there: assumed to work like the debuff case, not yet seen in game.

Stacks: `button:SetApplicationCount(fontString, opts)` makes the engine write the aura's
application count into an addon FontString, secret or not (ForeverAuras `AuraOverlay.lua`,
EllesmereUI `EllesmereUI_AuraKit.lua` and `EllesmereUI_WarriorCharges.lua`, which notes that
without a formatter the engine shows counts above 1 only). Used on every timer button
(`hints.showStacks`, 2026-11-18); not yet seen by us in game.

## Spell-mod auras in the reported cost

`C_Spell.GetSpellPowerCost` reports the cost after `A_ADD_PCT_MODIFIER` power-cost auras:
Clearcasting (16870, -100%) takes Shred from 60 to 0. *verified 2026-10-09 (Catnip,
`OmenRing.lua`).* Natural Shapeshifter and Rune of Metamorphosis are the same aura kind.
`A_ADD_FLAT_MODIFIER` (Idol of Shifting Tides, Shredding Attacks) is **assumed** to show the same
way; not seen in game by any reference yet.

## Swing timer and GCD

| Fact | Confidence |
|---|---|
| `PLAYER_SWING(duration, weaponSlot)` fires on each auto-attack; `duration` is a plain number in combat | reported (Catnip `Swing.lua`, verified in game) |
| A queued Maul reads as `C_Spell.IsCurrentSpell(name)`, re-read on `ACTIONBAR_UPDATE_STATE` / `CURRENT_SPELL_CAST_CHANGED` | reported (Catnip `Swing.lua`) |
| Forever's GCD is on spell 29515 (no 61304); `isActive` is plain in combat, start / duration are secret then | reported (Catnip `Gcd.lua`, after EllesmereUI's Forever fix) |
| GCD length: 1.0 s with energy, 1.5 s otherwise; measured 0.99 s / 1.50 s | reported (Catnip, 2026-10-10) |

The GCD trail times itself (real duration out of combat, 1.0 / 1.5 s in combat), because the
line's position is needed every frame. A StatusBar timer (`SetTimerDuration`) runs over the whole
duration, so it can't be split per edge, and a radial bar sweeps by angle, which on a wide bar
crawls mid-edge and races at the corners.

Starting it: back-to-back GCDs never read inactive in between (Catnip `Gcd.lua`), so a trail
starts whenever the GCD reads active and none is running, and a player cast of a spell whose own
`isOnGCD` is true restarts it when the running trail is older than 0.4 s, from the cooldown update
that came 0.10-0.17 s before the cast (Catnip, measured 2026-10-10). *2026-11-17: the owner saw the
first version (inactive -> active only) fire only now and then in Cat Form.*

## Cast bar

| Fact | Confidence |
|---|---|
| `UnitCastingDuration` / `UnitChannelDuration("player")` give a duration object for the running cast; `StatusBar:SetTimerDuration(object, interpolation, direction)` runs a bar from it, secret or not | reported (Catnip `Cast.lua`, after the Forever ThreatPlates castbar; Blizzard generated docs for `SetTimerDuration` and `StatusBarTimerDirection`) |
| The object's `GetElapsedDuration` / `GetRemainingDuration` / `GetTotalDuration` can go straight to `string.format` | reported (Catnip); Catnip's api-research lists `UnitCastingInfo` times as unverified, so the bar falls back to remaining-only text and to plain times |
| A stop event can arrive while the cast still reads as running | reported (Catnip, seen 2026-10-03): re-check 0.2 s and 1 s after a stop |
| EllesmereUI's Resource Bars carry their own player cast bar (`ERB_CastBar`) and hide the game's while they run (`EllesmereUI.SetPlayerCastBarSuppressed`) | source (EllesmereUI `EUI_ResourceBars_Anchors.lua`, `EllesmereUI_SharedHelpers.lua`). Turning them off removed the owner's cast bar (2026-11-18); hence Miao Litter's own |

Edit Mode's cast bar settings are size, lock to player frame and cast time only
(`EditModeCastBarSetting`, generated docs): no way to hide it. Reading whether it is visible
(`PlayerCastingBarFrame:IsVisible()`) is read only. With all of EllesmereUI off the game's bar came
back next to ours (owner, 2026-11-18); hence `castbar.mode`. The owner wants ours to replace the
game's, as EllesmereUI does: "replace" (default) unregisters the game's bar's cast events
(EllesmereUI's `BLIZZ_CAST_EVENTS`, the oUF way its unit frames use: `Capture` / `Restore` in
`EllesmereUI_SharedHelpers.lua`), gives back exactly the ones it took, leaves a bar another addon
silenced alone, and lasts for the session. EllesmereUI's Resource Bars go further (re-parenting the
bar under a hidden frame, with Edit Mode and combat workarounds); that is not copied.

**Verified 2026-11-18 (owner):** taking the events at login alone was not enough, the game's bar
still showed after a /reload; with the take repeated on `PLAYER_ENTERING_WORLD` and at each cast
start, only ours shows. So something gives the game's bar its events back after login. Blizzard's
`CastingBarMixin:SetUnit` re-registers only on a unit change (`CastingBarFrame.lua`), and which
call it was is **not known**; the repeated take covers it. `/miao status` prints the state.

The game's own cast bar is never touched (EllesmereUI's handling of it needs re-parenting around
Edit Mode, which is exactly the taint risk this addon avoids).

## Health

`UnitHealth` / `UnitHealthMax` go straight into the StatusBar; the percentage is
`UnitHealthPercent("player", true, CurveConstants.ScaleTo100)` formatted with `string.format`.
*source: EllesmereUI nameplates (`EUI_Nameplates_Health.lua`) read it that way.*

## Can a target's bleed immunity be read? (researched 2026-11-18)

No API tells it. What was checked:

| Path | Result | Source |
|---|---|---|
| Combat log (`COMBAT_LOG_EVENT_UNFILTERED`, an `IMMUNE` miss on Rip / Rake) | removed from the addon API | Catnip `docs/api-research.md`; Blizzard docs mark it `HasRestrictions` |
| The debuff landing or not | aura state is secret in combat; an AuraContainer shows it but Lua never learns it | api-notes "AuraContainer", Catnip |
| A failed cast (`UNIT_SPELLCAST_FAILED`, `UI_ERROR_MESSAGE`) | immunity doesn't fail the cast; the debuff is refused after it lands. **Assumed**, not seen in game | none: to check with a cast on an immune target |
| Per-creature immunity | server-side creature data; no client API | db2 holds spells, not creatures; wowsims only has a manual "bleed immune" target option |
| `UnitCreatureType(unit)` -> name, id | what we use; **secret when unit identity is restricted**: off player-controlled units outside the party, on restricted maps (dungeons, raids). Then no mark at all (the GUID is secret too) | Blizzard generated docs (`SecretWhenUnitIdentityRestricted`, `SecretPredicatesDocumentation.lua`); owner 2026-11-21: no mark on elementals in a dungeon. `/miao status` prints "creature type hidden" |
| `UNIT_COMBAT` IMMUNE on the target in a group | **anyone's**: in a dungeon (2026-11-21) it put the X on a target our Rake was bleeding when the type check was skipped. So it only decides on a type we know is doubtful | seen in game |
| `UnitGUID(unit)` | also secret when unit identity is restricted; would allow a per-NPC list (NPC ID from the GUID) where readable | Blizzard generated docs |

Since 2026-11-20 (owner): a yellow ? on those creature types, decided by our own bleeds:

| Signal | Use | Confidence |
|---|---|---|
| `UNIT_COMBAT` (target): `event` is a plain `cstring`, only `amount` is `SecretValue` | `"IMMUNE"` within 1.2 s of our bleed cast: X at once | source (Blizzard generated docs, `UnitDocumentation.lua`); **seen in game 2026-11-20: a refused Rip reports IMMUNE; a Rake on the same target does not** (its hit lands, the bleed is refused silently) |
| A Rip with no IMMUNE and no MISS / DODGE / PARRY / EVADE / RESIST / DEFLECT / REFLECT within 1.2 s | takes bleeds: the ? goes | follows from the row above; Rake and Lacerate can't clear it |
| Our bleed timer (AuraContainer button) `IsShown` | not used: **errors in game** on every button (20 buttons, 2026-11-20) | seen in game |
| `UnitGUID("target")` NPC ID | remembers the verdict per kind of enemy until logout | source; secret when unit identity is restricted (then this target only) |

`/miao status` prints the verdict, our bleed casts, how long after our bleed an IMMUNE came, and
the target's last combat text.

## Someone else's debuff

The aura filter string takes negated tokens: `HARMFUL|!PLAYER` leaves out our own casts, engine
side, so a second AuraContainer with that filter shows only when someone else's copy is up
(EllesmereUI `EUI_UnitFrames_AuraContainers.lua` / `EUI_RaidFrames_DebuffManager.lua` use it; its
comment: "!PLAYER ... only excluded YOUR casts"). Used for the green + on Faerie Fire and
Demoralizing Roar (2026-11-20). **Not yet seen in game on Forever.** `isFromPlayerOrPlayerPet`
in candidate filters is the other engine-side field, but it is true for any player's cast.

## Changing things for this character only

| Fact | Confidence |
|---|---|
| `C_AddOns.DisableAddOn(name, key)` / `EnableAddOn` with this character's key changes only this character; on Forever the key is `name .. " " .. second` when `UnitName` returns two parts | reported (EllesmereUI `EllesmereUISimpleLootCouncil/Edition.lua`, `CharacterKey`) |
| `C_AddOns.SaveAddOns()` writes the list; `GetAddOnEnableState(name, key)` reads it back (0 = off) | source (generated docs, `AddOnEnableState`); EllesmereUI `EllesmereUI_Uninstall.lua` saves the same way |
| `cooldownViewerEnabled` scope (account or character) | **unknown**: not in Blizzard's Lua source. Hence switched off at login and put back at `PLAYER_LOGOUT` |
| The Cooldown Manager's catalogue is `GetCooldownViewerCategorySet(category, true)` per category | source (`CooldownViewerSettingsDataProvider.lua`, `ALLOW_ALL_COOLDOWNS_IN_SET`) |

## Turning an addon off from code

`C_AddOns.DisableAddOn(name, character)`: `character` defaults to `"0"` (Blizzard's generated
docs). A per-character state in the addon list may win over it, so the EllesmereUI prompt sets
both, calls `C_AddOns.SaveAddOns()` (as the AddOns panel does) and reads back
`GetAddOnEnableState(name, UnitName("player"))` before reloading. *2026-11-17: a player reported
that choosing our rows did not turn EllesmereUI's Cooldown Manager off; cause not confirmed in
game.*

## Bear, moonkin and icon look (1.1.0, unverified)

| Fact | Confidence |
|---|---|
| `UnitHealthPercent("player", false, curve)` evaluates a curve against health, like `UnitPowerPercent` | used by EllesmereUI's nameplates with `CurveConstants.ScaleTo100`; with a step curve: assumed |
| `UnitCreatureType("target")` is plain (unit identity), second return the creature type ID (Elemental 4, Undead 6, Mechanical 9) | assumed; a secret or missing value is read as "not immune" |
| `CreateMaskTexture` / `AddMaskTexture` on our own icon textures; `Cooldown:SetSwipeTexture(mask)`, `SetUseCircularEdge` | long-standing API; not yet seen on Forever |

## The Cooldown Manager's sound alerts

Used by `Modules/CdmAlerts.lua` (2026-12-25). Nothing here has been seen in game yet.

| Fact | Source |
|---|---|
| A hidden viewer plays no alerts: `CooldownViewerMixin:OnHide` unregisters its events, and alerts fire from the viewer's items | source (`CooldownViewer.lua`, forever e52e9b1) |
| `CooldownViewerSettings:GetLayoutManager():GetAlerts(cooldownID, AccessOnly)` returns `{ type, event, payload }` records | source (`CooldownViewerSettingsLayoutManager.lua`, `CooldownViewerAlert.lua`); EllesmereUI calls `GetLayoutManager` from addon code |
| `C_UnitAuras.AddAuraSound(trigger, { unitToken, spellID, soundFileID, outputChannel })`: the client plays a file when an aura comes or goes, in combat too; no caster filter, no text to speech, no "about to run out" | source (generated docs) and reported (ForeverAuras `BlizzardAuraDisplay.lua`) |
| Frames on AuraContainer buttons can't take OnShow / OnHide scripts, so a button can't tell Lua its aura is up | reported (Catnip `Cooldowns.lua`, `Proc.lua`) |
| `C_VoiceChat.SpeakText` may be called by addons | source (`AllowedWhenTainted`), reported (ForeverAuras) |
| The 26 "Short" sounds (kits 3533xx / 3534xx) are not in the Forever client's SoundKitEntry (1.60.1.71619); their files are taken from retail 12.1.7.71586 | wago.tools; whether the Forever client has the files is unverified |

## Cast events and sound files

| Fact | Confidence |
|---|---|
| `UNIT_SPELLCAST_SUCCEEDED` / `_START` / `_CHANNEL_START` for the player carry the spell ID as a plain number, in combat too | reported (Catnip) for SUCCEEDED; assumed for START and CHANNEL_START. A secret ID is skipped |
| `PlaySoundFile(path, channel)` plays an .ogg or .wav from inside the game folder and returns `willPlay` | reported (ForeverAuras' custom sound path) |
| .mp3 plays the same way | assumed (the client has long played .mp3 through `PlaySoundFile`); not yet tried on Forever |
| A path outside `Interface\AddOns\` (e.g. `Interface\MiaoSounds\`) works too | assumed; the page suggests a folder under `AddOns` to be safe |
| A file added while the client runs is found after `/reload` | reported for textures (Catnip, 2026-09-27); assumed for sounds, the page says a restart may be needed |

## Game settings page

`Settings.RegisterCanvasLayoutCategory(frame, name)` then `Settings.RegisterAddOnCategory(category)`
adds a page under Options → AddOns. *assumed available as in retail; guarded.*

## Options UI

`ColorPickerFrame:SetupColorPickerAndShow(info)`; `UISpecialFrames` for Escape; plain frames
only, no Blizzard menu templates. *assumed available as in retail.* A 1px texture can vanish under
pixel snapping: borders use `SetSnapToPixelGrid(false)` + `SetTexelSnappingBias(0)` (*reported,
Catnip 2026-10-09*).

`InCombatLockdown()` is still false inside the `PLAYER_REGEN_DISABLED` handler (lockdown starts
after the event) and already false inside `PLAYER_REGEN_ENABLED`. Anything that *shows* by combat
state keeps its own flag from the two events (`Modules/Hud.lua`); `ns.InCombat()` is for lockdown
guards only. *reported (Nidjo, 1.7.14, 2026-11-28: HUD hidden until a target change).*

## EllesmereUI (v9.8.x)

`EllesmereUI.GetAccentColor()`; `EllesmereUI.RegisterPlugin(id, spec)` (PLUGINS_API.md, API
version 5; widgets via `EllesmereUI.Widgets` once its options have loaded);
`EllesmereUI:RegisterUnlockElements(elements, folder)` with `EllesmereUI.MakeUnlockElement(opts)`.
Module detection by addon folder name (`EllesmereUICooldownManager`, `EllesmereUIResourceBars`);
its bars are `ERB_PrimaryBar`, `ERB_SecondaryFrame`, `ECME_CDMBar_cooldowns` etc. On Forever its
resource bars are off by default and its Cooldown Manager on. *source (its repository).*

Unlock mode also calls `savePos` + `applyPos` **outside** an unlock session: its spec / conditional
layouts are re-applied (`EUI_SpecOverrides_Layers.lua`) and its saved-position pass runs at
login, after its Cooldown Manager settles and on spec changes. A layout that never saw a move made
by our own handle put the HUD back to the default on every loading screen (ShiFty, 2026-11-25;
unregistering kept it in place: *reported*). We take `savePos` / `clearPos` only while
`EllesmereUI.IsUnlockModeActive()` is true; its Save & Exit commits before the session flag
clears (`EUI_UnlockMode_Session.lua` `RequestClose`). *source (installed copy, 2026-11-26).*

Unlock mode (9.8.8, `EUI_UnlockMode_Positions.lua`): `savePos(key, point, relPoint, x, y)` gets
CENTER/CENTER offsets in **UIParent units** (`ConvertToCenterPos` multiplies by the frame's
scale ratio) and the frame is placed by dividing that ratio back out, so an element that keeps
its own frame-space offsets must divide by its scale on save and multiply on load. Its anchor
system ("attach to another element") places a frame without calling `savePos`, so an addon must
not re-apply its stored position on unrelated refreshes, and should store its live position on
`PLAYER_LOGOUT` (also fired by /reload) so the next login restores what the player sees. *source; the 2026-11-17 player report
"any option change moves the HUD back to its start" matched this.*

## Dead ends (from the reference addons; don't retry)

- Reading a player buff by ID in combat; walking `UNIT_AURA` `addedAuras`; `auraInstanceID`.
- `COMBAT_LOG_EVENT_UNFILTERED` (removed).
- Passing secret timings to `SetCooldown`.
- Updating anything parented to an AuraContainer button after setup.
- Detecting passive talents through the spellbook or `GetTalentInfo`.

## Splitting a reshift across press and release (2026-12-07)

- Reshifting into the current form in one key press (`/cast !Cat Form` in Cat Form) locks abilities
  for about two seconds: cancel and shift are answered separately, so client and server disagree on
  the form. Same-form only; A to B is fine. *source: NGA tid 47963974 (PonP, 2026-11-22; replies on
  pages 3-4). Matches our 1.6.2 note that GetShapeshiftFormID reads nil mid-powershift.*
- Action bar keys don't run the button's OnClick script: ACTIONBUTTONn calls ActionButtonDown/Up
  -> TryUseActionButton -> SecureActionButton_OnClick as a function (ActionButton.lua 109-173,
  MultiActionBars.lua 35-51, forever branch), so wrapping a bar button's OnClick can't catch keys.
- Restricted environment: GetShapeshiftForm, GetBindingKey, GetBonusBarOffset, HasAction, a scrubbed
  GetActionInfo, select/tonumber/string functions (RestrictedEnvironment.lua 25-174); no
  GetMacroBody. Frame handles have SetBindingClick / ClearBindings (override bindings,
  RestrictedFrames.lua 537-560).
- A SecureActionButton with pressAndHoldAction runs `type` on the press and `typerelease` on the
  release (SecureTemplates.lua 724, 803-825).
- Form Shift Control (SuiChi, MIT) takes over a slot's keys with override bindings set from a secure
  snippet run on actionpage changes, so it follows pages in combat. *source: its 1.0.11 code.*
- **Not yet seen in game** (Modules/ShiftFix.lua): our page state driver, the takeover alongside
  EllesmereUI's own override bindings, the bare-key release binding.

## Spell queue window (2026-12-07)

- `SpellQueueWindow` is a CVar: `C_CVar.GetCVar` / `SetCVar` / `GetCVarDefault` (default 400).
  Blizzard's forever UI has no setting for it, only `C_Spell.GetSpellQueueWindow()` to read it.
  *source: wow-ui-source forever, CVarDocumentation.lua, SpellDocumentation.lua.*
- EllesmereUI offers 0-400 in steps of 1 ("Lag Tolerance") and writes it only out of combat.
  *source: EUI__General_Options.lua 2180-2186, 1423-1426.*
- **Not yet seen in game**: the default the Forever client reports, whether values above 400 are
  clamped by the engine, the CVar's scope (account or character).

## Holding the form page does not fix the reshift lock (2026-12-08)

- Tried in game (owner): PowerShiftBar's idea (nerdegghead, MIT), keeping Action Bar 1 on the
  form page through a reshift, built for Blizzard's bar and EllesmereUI's main bar. The page
  change was refused as planned, yet the bar still showed the caster page for about 2 s and form
  abilities could not be cast in that time. So the lock is not only the bar's page: PonP's reading
  holds, and only the press/release split avoids it. The mode was removed, not released.
- Details for anyone trying again: a Blizzard action button reads its own `actionpage` attribute
  before its bar's page (SecureTemplates.lua 666-684); EllesmereUI's `EABBar_MainBar` pages from
  its own state driver, and wrapping its OnAttributeChanged with a pre-body returning false skips
  the handler (SecureHandlers.lua 380-395). State driver values reach `_onstate-*` as numbers.

## Moving a cooldown's countdown number (2026-12-30)

- The FontString from `Cooldown:GetCountdownFontString()` can be re-anchored and given another
  parent, as long as that parent is a child of the Cooldown: under a frame outside it the engine
  re-centres the number. *source: EllesmereUI, EUI_CDM_Icons.lua (Duration Above Glows carrier).*
- **Not yet seen in game** with our icons (`CD.PlaceNumbers`).
