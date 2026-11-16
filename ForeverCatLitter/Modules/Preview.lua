-- Preview mode: shows the HUD as it would look in a chosen form with sample values, so every
-- element can be styled out of combat and outside the form (the options window uses it).
local ADDON, ns = ...
if not ns.isDruid then
    return
end

local Preview = ns.NewModule("Preview")

ns.PREVIEW_FORMS = { "cat", "bear", "caster", "moonkin" }

-- kind: one of ns.PREVIEW_FORMS, or nil to end the preview.
function ns.SetPreview(kind, clearcast)
    if not ns.isDruid then
        return
    end
    ns.Forms.SetPreview(kind)
    ns.RefreshAll()
    ns.modules.Clearcasting:SetPreview(kind ~= nil and clearcast and true or false)
end

function ns.PreviewKind()
    return ns.Forms.IsPreview() and ns.Forms.kind or nil
end

function Preview:OnEnable()
    -- A preview must never survive into a fight.
    ns.On("PLAYER_REGEN_DISABLED", function()
        if ns.Forms.IsPreview() then
            ns.SetPreview(nil)
            ns.Fire("PREVIEW_ENDED")
        end
    end)
end
