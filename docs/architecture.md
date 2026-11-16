# Architecture

## File map (load order = `.toc` order)

```
ForeverCatLitter/
  Core/Init.lua        namespace, ns.Print/Debug/Try, game-event bus (ns.On, ns.OnUnit),
                       message bus (ns.Listen, ns.Fire), module registry, RefreshAll/QueueRefresh
  Core/Locale.lua      ns.L, RegisterLocale, SetLanguage (zhTW -> zhCN -> English fallback)
  Locales/*.lua        enUS (keys are English), zhCN (complete), zhTW (overrides)
  Core/Spells.lua      druid spell IDs, cooldown catalogue, Known/FirstKnown/Cost/Name/Icon
  Core/Stances.lua     generated: which forms each druid spell can be cast in (UsableInForm)
  Core/Media.lua       bar textures, fonts, shapes, sounds; LibSharedMedia bridge
  Core/Themes.lua      ns.THEMES, ns.LAYOUTS, ApplyTheme, ApplyLayout, Overwrite
  Core/Database.lua    ns.DEFAULTS, profiles, per-character choice, export / import
  Core/Secret.lua      IsSecret/Plain/PlainNumber, restriction state, BandCurve, EvalPowerCurve
  Core/Forms.lua       ns.Forms.kind (caster|cat|bear|moonkin|travel), preview override
  Core/Style.lua       pixel size, panels (backdrop + border), fonts, the shared icon look
                       (CreateIcon / ApplyIconLook: shape mask, plate, overlays, swipe), glow, shadow
  Modules/Hud.lua      root frame ForeverCatLitterHUD, position/scale/strata, show rules, blocks
  Modules/ResourceBars.lua   primary bar and the fixed second row (mana / background energy)
  Modules/ComboPoints.lua    five gated StatusBars
  Modules/ShiftCounter.lua   shift and Shifting Power badges, curve-driven digits
  Modules/Clearcasting.lua   proc detection through cost, glow/flash/timer/icon/sound
  Modules/NativeCDM.lua      reads the game's Cooldown Manager (read only)
  Modules/Cooldowns.lua      cdTop / cdBottom icon rows
  Modules/Hints.lua          cat hint borders, energy bar marks, aura timers of every form, no-bleed X
  Modules/HintsForms.lua     bear and moonkin borders from rage / mana / health, their bar marks
  Modules/CastSounds.lua     "when I cast X, play sound file Y" rules
  Modules/Layout.lua         stacks blocks around the main bar
  Modules/Mover.lua          unlock mode drag handle
  Modules/Preview.lua        ns.SetPreview(kind, clearcast)
  Modules/EllesmereUI.lua    accent colour, plugin page, unlock element, status
  Options/Widgets.lua  ns.UI: button, toggle, slider, dropdown, swatch, input, PageBuilder
  Options/Window.lua   the window, sidebar, preview strip, scrolling
  Options/Pages.lua    eleven pages: General, Appearance (incl. Icons), Resource Bars (incl. combo
                       points), Shapeshift Counter, Clearcasting, Rotation Hints, Cooldowns,
                       Cast Sounds, EllesmereUI, Profiles, About
  Options/Conflict.lua the EllesmereUI cooldown prompt (ns.ShowCooldownConflict)
  Options/Commands.lua /miao
tests/                 wow_mock.lua (mock client with secrets), run.lua
tools/                 make_textures.py, gen_stances.py, locales.py, mockup.py, install.ps1
```

## Lifecycle

1. Files load; modules call `ns.NewModule(name)` and create their frames (hidden).
2. `ADDON_LOADED`: `ns.InitDatabase()` (defaults filled into every profile, language set), then
   each module's `OnInit`.
3. `PLAYER_LOGIN`: `ns.SelectProfile()`, `ns.ready = true`; on a druid, each module's `OnEnable`
   (register events, blocks, listeners) then `Refresh`, then `SETTINGS_CHANGED`.
4. A settings change calls `ns.RefreshAll()`: every module's `Refresh` in file order (Layout is
   after everything it places), then `SETTINGS_CHANGED`.

`Refresh` re-applies everything from `ns.db`; it must be safe to call at any time, in combat too
(the exceptions are documented where they occur: AuraContainer creation and HUD geometry wait for
combat to end).

## Messages

| Message | Fired by | Meaning |
|---|---|---|
| `FORM_CHANGED(kind)` | Forms | form (or preview form) changed; listeners run in file order, Layout last |
| `RESTRICTION_CHANGED(active)` | Secret | secrets switched on/off |
| `CLEARCAST_CHANGED(active)` | Clearcasting | proc started / ended |
| `CDM_CHANGED` | NativeCDM | the game's Cooldown Manager data may have changed |
| `ROWS_BUILT` | Cooldowns | the icon rows were rebuilt; Hints re-attaches its borders |
| `LAYOUT_DIRTY` | any module | a block's height changed outside a refresh; Layout re-runs next frame |
| `LAYOUT_APPLIED` | Layout | positions are final (Mover refits its handle) |
| `SETTINGS_CHANGED`, `UNLOCK_CHANGED`, `PREVIEW_ENDED`, `POSITION_CHANGED` | | |

## Blocks and layout

A module registers a block with `ns.RegisterBlock(key, frame, heightFn)`. Blocks: `cdTop`,
`combo`, `primary`, `secondary`, `cdBottom`. `Layout.Apply` walks `db.hud.order`: blocks before
`primary` are anchored `BOTTOM` at growing offsets above the HUD centre, blocks after it `TOP`
below. It then gives ShiftCounter and Clearcasting the vertical extent of the bar group (combo,
primary, secondary).

**Invariant: no height in the bar group depends on the form.** `combo` and `secondary` report
their configured height in every form (their content hides, the room stays), and `cdTop` is
always one line. A new block that sits in the bar group must follow the same rule; a block whose
height varies belongs below the bars. `tests/run.lua` compares the geometry across four forms.

On a form change the listeners run in file order: bars and combo update their content, Cooldowns
rebuilds its rows at once (and fires `ROWS_BUILT`), Hints re-attaches, Layout applies.

The HUD root has the main bar's rectangle; `db.hud.x / y` is its centre relative to the screen
centre, in the HUD's own scale.

## Secret-safe patterns in use

| Need | Pattern | File |
|---|---|---|
| Show power | raw value into `StatusBar` / `SetText` | ResourceBars |
| "At least n combo points" | `StatusBar` with range `n-1..n` fed the raw count | ComboPoints, Hints |
| A count from mana | one FontString per count, alpha from a band curve | ShiftCounter |
| Energy above / below a number | band curve -> `SetAlpha` on a group frame | Hints |
| A and B | parent frame alpha = A, child alpha or fill = B | Hints |
| Cooldown swipe | duration object -> `SetCooldownFromDurationObject` | Cooldowns, ShiftCounter |
| On cooldown? | `isActive and isOnGCD ~= true` (plain) | Cooldowns |
| Aura up, time left | AuraContainer button + `SetDurationCooldown` | Hints |
| Aura below n seconds | `SetDurationText` with a texture as text and a colour curve | Hints |
| Proc in combat | watched ability's cost reads 0 | Clearcasting |

## Adding things

- **A setting**: default in `Core/Database.lua`, read it in the module's `Refresh`, a control in
  `Options/Pages.lua` (`page:Toggle(L["..."], "section.key")`), zhCN string, `docs/settings.md`.
- **A block**: create the frame under `ns.hud`, `ns.RegisterBlock`, add the key to
  `Layout.lua`'s `KNOWN` and to the default `hud.order` and layout presets.
- **A theme or layout**: an entry in `Core/Themes.lua`; only keys it lists are overwritten.
- **A cooldown in the catalogue**: `S.COOLDOWNS` in `Core/Spells.lua` with rank-1 ID.
- **A language**: `Locales/<code>.lua` calling `ns.RegisterLocale`, add to the `.toc` and to
  `ns.LANGUAGES`.

## Tests

`tests/wow_mock.lua` fakes the API surface the addon uses. In "combat" it returns secret objects
that raise on arithmetic, comparison and concatenation, and it records a violation when a secret
reaches a setter that would reject it in the real client. `tests/run.lua` loads the addon in
`.toc` order and walks forms, combat, counter maths, hints, Clearcasting, cooldown sources,
profiles, every options page, slash commands and languages. It proves logic and secret
discipline, not rendering or real API behaviour.
