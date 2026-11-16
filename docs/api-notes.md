# Forever API notes

What this addon relies on, where each fact comes from, and how sure it is. Confidence:

- **source** — read in Blizzard's UI source for Forever (`Gethe/wow-ui-source`, branch `forever`,
  1.60.1 build 70938) or its generated API docs.
- **reported** — verified in game by another addon's author (named), not by us.
- **assumed** — inferred; needs an in-game check (listed in `verification.md`).
- **verified** — seen by us in the Forever client. *Nothing yet.*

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

## Forms

`GetShapeshiftFormID()`: 1 Cat, 5 Bear, 8 Dire Bear, 31/35 Moonkin, 3 Travel, 4 Aquatic, 27/29
flight; nil in caster. Plain in combat. *reported (EllesmereUI).* Fallbacks: the stance bar
(`GetShapeshiftFormInfo`), then `UnitPowerType`.

## Background energy

The sim models Furor as: energy kept from Cat Form, regenerating outside Bear forms, paused in
them (`game-data.md`). The addon assumes the client reports that pool through
`UnitPower("player", Enum.PowerType.Energy)` while in another form, as Classic does. **assumed** —
if it reads 0 or stale, the bar needs a model driven by form changes instead (first item in
`verification.md`). Power events for a non-displayed power aren't relied on: the bar is also
polled every 0.2 s while visible.

## Cooldowns

| Fact | Confidence |
|---|---|
| `C_Spell.GetSpellCooldown(id).isActive` / `.isOnGCD` are plain booleans in combat; `startTime` / `duration` are secret | reported (Catnip probe 2026-10-10; EllesmereUI "clean bools") |
| A real cooldown is `isActive and isOnGCD ~= true` (`isOnGCD` is nil for off-GCD spells) | reported (Catnip) |
| `C_Spell.GetSpellCooldownDuration(id, ignoreGCD)` returns a duration object usable in combat | source + reported |
| `C_Spell.GetSpellPowerCost` stays readable in combat | reported (Catnip, 2026-10-09) |
| `C_Spell.IsSpellUsable` returns plain booleans | reported (EllesmereUI; still guarded) |
| Item / trinket cooldowns (`GetInventoryItemCooldown`, `C_Container.GetItemCooldown`) are plain | reported (EllesmereUI) |
| The GCD is reported on spell 29515, not 61304 | reported (EllesmereUI PR 2240) |
| Each spell rank has its own ID; `C_Spell.GetSpellInfo(name).spellID` is the known rank | reported (Catnip) |

## Clearcasting through cost

While Clearcasting is up, an ability it makes free reports cost 0, on the player `UNIT_AURA` of
the proc and back on the one that consumes it. *reported (Catnip, 2026-10-09, with Shred).* Claw,
Rake, Maul, Swipe, Wrath, Moonfire and Healing Touch are **assumed** to behave the same. Limits: a
refresh while already up is invisible; `C_UnitAuras.GetPlayerAuraBySpellID` returns nil in combat
(used only out of combat as a cross-check).

## Native Cooldown Manager

| Fact | Confidence |
|---|---|
| `C_CooldownViewer.GetCooldownViewerCategorySet(category, allowUnlearned)` and `GetCooldownViewerCooldownInfo(id)` (`spellID`, `overrideSpellID`, `isKnown`, ...) | source |
| `viewer:GetCooldownIDs()` returns the player's ordered list for that viewer | source (`CooldownViewerMixin:GetCooldownIDs`) |
| Calling it from addon code doesn't taint | assumed (read-only; wrapped in `pcall`) |
| `SetAlpha(0)` + `EnableMouse(false)` on a viewer, out of combat, is taint-safe | reported (EllesmereUI does this to unclaimed frames; Catnip for action bars) |
| `Hide`/`Show`/`SetParent`/moving a viewer, or `SetCVar`, taints | reported (EllesmereUI, Catnip) |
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
| **Moving** a container (or what it is anchored to) in combat may be blocked | reported second-hand; we never do it (Layout and Hud defer) |

## Options UI

`ColorPickerFrame:SetupColorPickerAndShow(info)`; `UISpecialFrames` for Escape; plain frames
only, no Blizzard menu templates. *assumed available as in retail.* A 1px texture can vanish under
pixel snapping: borders use `SetSnapToPixelGrid(false)` + `SetTexelSnappingBias(0)` (*reported,
Catnip 2026-10-09*).

## EllesmereUI (v9.8.x)

`EllesmereUI.GetAccentColor()`; `EllesmereUI.RegisterPlugin(id, spec)` (PLUGINS_API.md, API
version 5; widgets via `EllesmereUI.Widgets` once its options have loaded);
`EllesmereUI:RegisterUnlockElements(elements, folder)` with `EllesmereUI.MakeUnlockElement(opts)`.
Module detection by addon folder name (`EllesmereUICooldownManager`, `EllesmereUIResourceBars`);
its bars are `ERB_PrimaryBar`, `ERB_SecondaryFrame`, `ECME_CDMBar_cooldowns` etc. On Forever its
resource bars are off by default and its Cooldown Manager on. *source (its repository).*

## Dead ends (from the reference addons; don't retry)

- Reading a player buff by ID in combat; walking `UNIT_AURA` `addedAuras`; `auraInstanceID`.
- `COMBAT_LOG_EVENT_UNFILTERED` (removed).
- Passing secret timings to `SetCooldown`.
- Updating anything parented to an AuraContainer button after setup.
- Detecting passive talents through the spellbook or `GetTalentInfo`.
