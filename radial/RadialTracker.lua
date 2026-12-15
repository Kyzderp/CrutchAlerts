local Crutch = CrutchAlerts
local R = Crutch.Radial

---------------------------------------------------------------------
local cooldowns = {} -- {[1] = {key = key, control = control}}


---------------------------------------------------------------------
-- UI
---------------------------------------------------------------------
local controlPool

local function GetFreeIndex()
    local i = 1
    while (cooldowns[i]) do
        i = i + 1
    end
    return i
end

local function SetColor(index, r, g, b)
    if (not cooldowns[index]) then return end
    r = r or 1
    g = g or 0
    b = b or 0
    local control = cooldowns[index].control
    control:GetNamedChild("Radial"):SetFillColor(r, g, b)
    control:GetNamedChild("Number"):SetColor(r, g, b)
end
R.SetColor = SetColor

local function CreateCooldown()
    if (not controlPool) then
        controlPool = ZO_ControlPool:New("CrutchAlertsRadialTrackerTemplate", CrutchAlertsRadialContainer)
    end

    local control, key = controlPool:AcquireObject()

    local index = GetFreeIndex()
    cooldowns[index] = {key = key, control = control}
    control:SetAnchor(CENTER, CrutchAlertsRadialContainer, CENTER, (index - 1) * 68, 0)

    return index
end

local function DoCooldown(duration, texture, r, g, b)
    local index = CreateCooldown()
    SetColor(index, r, g, b)
    local control = cooldowns[index].control
    local targetTime = GetGameTimeMilliseconds() + duration

    -- Radial runs by itself
    control:GetNamedChild("Icon"):SetTexture(texture)
    control:GetNamedChild("Radial"):StartCooldown(duration, duration, CD_TYPE_RADIAL, CD_TIME_TYPE_TIME_UNTIL, false)

    -- Update text
    Crutch.RegisterUpdateListener("Radial" .. index, function()
        local remaining = targetTime - GetGameTimeMilliseconds()
        if (remaining < 0) then
            Crutch.UnregisterUpdateListener("Radial" .. index)
            controlPool:ReleaseObject(cooldowns[index].key)
            cooldowns[index] = nil
            return
        end
        control:GetNamedChild("Number"):SetText(string.format("%.1f", remaining / 1000))
    end)

    return index
end
R.DoCooldown = DoCooldown

function R.RemoveCooldown(index)
    if (not cooldowns[index]) then return end
    Crutch.UnregisterUpdateListener("Radial" .. index)
    controlPool:ReleaseObject(cooldowns[index].key)
    cooldowns[index] = nil
end


---------------------------------------------------------------------
-- Style
---------------------------------------------------------------------
-- local currentStyle
-- function R.ApplyStyle(style)
--     if (not style) then
--         style = currentStyle
--     else
--         currentStyle = style
--     end

--     for _, cd in pairs(cooldowns) do
--         cd.control:SetFont(style.GetInfoPanelFont(Crutch.savedOptions.infoPanel.size * line.scale))
--     end
--     UpdateAnchors()
-- end


---------------------------------------------------------------------
---------------------------------------------------------------------
function R.Initialize()
    local fragment = ZO_SimpleSceneFragment:New(CrutchAlertsRadialContainer)
    HUD_SCENE:AddFragment(fragment)
    HUD_UI_SCENE:AddFragment(fragment)

    CrutchAlertsRadialContainer:SetAnchor(CENTER, GuiRoot, CENTER, Crutch.savedOptions.radialDisplay.x, Crutch.savedOptions.radialDisplay.y)
end
