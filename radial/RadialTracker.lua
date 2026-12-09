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

local function CreateCooldown()
    if (not controlPool) then
        controlPool = ZO_ControlPool:New("CrutchAlertsRadialTrackerTemplate", CrutchAlertsContainer)
    end

    local control, key = controlPool:AcquireObject()

    local index = GetFreeIndex()
    cooldowns[index] = {key = key, control = control}

    return index
end

local function DoCooldown(duration)
    local index = CreateCooldown()
    local control = cooldowns[index].control
    local targetTime = GetGameTimeMilliseconds() + duration

    -- Radial runs by itself
    control:GetNamedChild("Radial"):StartCooldown(duration, duration, CD_TYPE_RADIAL, CD_TIME_TYPE_TIME_UNTIL, false)

    -- Update text
    Crutch.RegisterUpdateListener("Radial" .. index, function()
        local remaining = targetTime - GetGameTimeMilliseconds()
        if (remaining < 0) then
            Crutch.UnregisterUpdateListener("Radial" .. index)
            controlPool:ReleaseObject(cooldowns[index].key)
            return
        end
        control:GetNamedChild("Number"):SetText(string.format("%.1f", remaining / 1000))
    end)

    return index
end
R.DoCooldown = DoCooldown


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
