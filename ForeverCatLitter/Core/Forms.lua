-- Shapeshift form tracking. ns.Forms.kind is one of: caster, cat, bear, moonkin, travel.
-- Fires FORM_CHANGED(kind) when it changes. A preview kind (options window) overrides the real one.
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Forms = { kind = "caster", real = "caster", spell = nil }
ns.Forms = Forms

-- GetShapeshiftFormID values (same table EllesmereUI uses on Forever; 8 is Dire Bear).
local FORM_ID_KIND = {
    [1] = "cat",
    [5] = "bear",
    [8] = "bear",
    [31] = "moonkin",
    [35] = "moonkin",
    [3] = "travel",
    [4] = "travel",
    [27] = "travel",
    [29] = "travel",
}
local FORM_ID_SPELL = { [1] = 768, [5] = 5487, [8] = 9634, [31] = 24858, [35] = 24858, [3] = 783, [4] = 1066 }

local spellKind = {}
for _, form in ipairs(ns.Spells.FORMS) do
    spellKind[form.spell] = form.kind
end

local function Detect()
    -- 1. The form ID: plain and exact. nil (no form) is not taken at its word: during a powershift
    -- (`/cast !Dire Bear Form`) it can read nil while the new form is already up, so the stance
    -- bar and the power type below decide (CurseForge comment by Wrekh, 2026-11-20).
    if GetShapeshiftFormID then
        local ok, id = pcall(GetShapeshiftFormID)
        if ok and not ns.IsSecret(id) and id ~= nil then
            local kind = FORM_ID_KIND[id]
            if kind then
                return kind, FORM_ID_SPELL[id]
            end
        end
    end
    -- 2. The stance bar: which button is active, and its spell.
    if GetNumShapeshiftForms and GetShapeshiftFormInfo then
        local ok, count = pcall(GetNumShapeshiftForms)
        if ok and type(count) == "number" and not ns.IsSecret(count) then
            for index = 1, count do
                local okInfo, _, active, _, spellID = pcall(GetShapeshiftFormInfo, index)
                if okInfo and not ns.IsSecret(active) and active and not ns.IsSecret(spellID) then
                    local kind = spellKind[spellID]
                    if kind then
                        return kind, spellID
                    end
                end
            end
        end
    end
    -- 3. The power type: enough to tell cat and bear from the rest.
    local powerType = UnitPowerType and UnitPowerType("player")
    if not ns.IsSecret(powerType) then
        if powerType == Enum.PowerType.Energy then
            return "cat", 768
        elseif powerType == Enum.PowerType.Rage then
            return "bear", nil
        end
    end
    return "caster", nil
end

local preview

local function Update()
    local kind, spell = Detect()
    Forms.real = kind
    Forms.realSpell = spell
    local shown = preview or kind
    if shown ~= Forms.kind or spell ~= Forms.spell then
        Forms.kind = shown
        Forms.spell = spell
        ns.Fire("FORM_CHANGED", shown)
    end
end
Forms.Update = Update

-- Options preview: show the HUD as it would look in another form. nil ends the preview.
function Forms.SetPreview(kind)
    preview = kind
    Update()
end

function Forms.IsPreview()
    return preview ~= nil
end

-- The power type the main bar shows in a form.
function Forms.PrimaryPower(kind)
    kind = kind or Forms.kind
    if kind == "cat" then
        return Enum.PowerType.Energy, "energy"
    elseif kind == "bear" then
        return Enum.PowerType.Rage, "rage"
    end
    return Enum.PowerType.Mana, "mana"
end

-- Look once more shortly after a change: a powershift can leave the last event reading the
-- in-between state.
local again = false
local function UpdateAndAgain()
    Update()
    if not again and C_Timer and C_Timer.After then
        again = true
        C_Timer.After(0.2, function()
            again = false
            Update()
        end)
    end
end

for _, event in ipairs({ "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_FORMS", "PLAYER_ENTERING_WORLD" }) do
    ns.On(event, UpdateAndAgain)
end
ns.OnUnit("UNIT_DISPLAYPOWER", UpdateAndAgain)
