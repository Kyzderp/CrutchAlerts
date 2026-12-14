local Crutch = CrutchAlerts
local C = Crutch.Constants
Crutch.Core = {}
local Core = Crutch.Core


---------------------------------------------------------------------
--[[
use control pool
option to move up instead of remain in same spot
support effects + interrupting
key using abilityid + source unit id?
]]
---------------------------------------------------------------------
-- Structs
---------------------------------------------------------------------
--[[
{
    [?] = {
        endTime = 12345,
        interrupted = false,
        abilityId = 13243,
        sourceUnitId = 12314,
        targetUnitId = 132124,
        controlKey = 1,
    }
}
]]
local alerts = {}

local displaySlots = {} -- {[1] = alertKey, [2] = ?}


---------------------------------------------------------------------
-- Util

-- Milliseconds
local function GetTimerColor(timer)
    if (timer > 2000) then
        return {255, 238, 0}
    elseif (timer > 1000) then
        return {255, 140, 0}
    else
        return {255, 0, 0}
    end
end

-- Scale is the size of the icon, default 36
-- Default font size was 32
local function GetScale()
    return Crutch.savedOptions.general.alertScale
end


---------------------------------------------------------------------
-- Update
---------------------------------------------------------------------
local isPolling = false
local controlPool

-- Update anchors if in closeGaps mode to move everything up
local function UpdateAllAnchors()
    local gap = GetScale() * 4 / 9
    local anchorPoint = Crutch.savedOptions.general.anchor
    for i, alertKey in ipairs(displaySlots) do
        local control = alerts[alertKey].control
        control:ClearAnchors()
        control:SetAnchor(anchorPoint, CrutchAlertsContainer, anchorPoint, 0, (GetScale() + gap) * (i - 1))
    end
end

-- Remove a single line. Polling will stop on the next tick of UpdateDisplay.
local function RemoveControl(alertKey)
    local data = alerts[alertKey]
    local expiredTimer = data.endTime - GetGameTimeMilliseconds()
    data.control:ClearAnchors() -- TODO: put this in cleanup prob
    controlPool:ReleaseObject(data.controlKey)
    alerts[alertKey] = nil

    for k, v in pairs(displaySlots) do
        if (v == alertKey) then
            if (Crutch.savedOptions.general.closeGaps) then
                table.remove(displaySlots, k)
                UpdateAllAnchors()
            else
                displaySlots[k] = nil
            end
            break
        end
    end

    UpdateAllAnchors()
    return expiredTimer
end

-- Called from settings when the display mode changes, so we don't end up with noncontiguous displaySlots if in closeGaps mode (unlikely but still)
function Core.RemoveAllAlerts()
    for alertKey, _ in pairs(alerts) do
        RemoveControl(alertKey)
    end
end

local function UpdateDisplay()
    local numActive = 0
    for key, data in pairs(alerts) do
        local timer = data.endTime - GetGameTimeMilliseconds()
        if (timer < 0) then
            RemoveControl(key)
        else
            numActive = numActive + 1
            local timerLabel = data.control:GetNamedChild("Timer")
            if (not timerLabel:IsHidden()) then
                timerLabel:SetWidth(1000)
                timerLabel:SetText(string.format("%.1f", timer / 1000))
                timerLabel:SetWidth(timerLabel:GetTextWidth())
                timerLabel:SetColor(unpack(GetTimerColor(timer)))
            end
        end
    end

    -- Stop polling
    if (numActive == 0) then
        EVENT_MANAGER:UnregisterForUpdate(Crutch.name .. "PollV2")
        isPolling = false
    end
end

local function CreateAlertControl()
    local control, key = controlPool:AcquireObject()
    return control, key
end


---------------------------------------------------------------------
-- Mostly model
---------------------------------------------------------------------
local resultStrings = C.ACTION_RESULTS
local unitTypeStrings = C.UNIT_TYPES

local function SetInitialUI(control, customColor, alertType, resultFilter, dingInIA, textLabel, sourceUnitId, sourceName, sourceType, targetUnitId, targetName, targetType, result, abilityId, timer, hideTimer)
    -- Keyboard vs gamepad fonts
    local styles = Crutch.GetStyles()
    local scale = GetScale()
    local alertFont = styles.GetAlertFont(scale * 8 / 9)
    local smallFont = styles.GetAlertFont(scale * 7 / 18)

    control:SetHeight(scale)

    -- Main label text
    local labelControl = control:GetNamedChild("Label")
    labelControl:SetFont(alertFont)
    labelControl:SetDimensions(1200, scale)
    labelControl:SetText(customColor and zo_strformat("|c<<1>><<2>>|r", customColor, textLabel) or zo_strformat("<<1>>", textLabel))
    labelControl:SetWidth(labelControl:GetTextWidth())

    -- Debug text
    local debugControl = control:GetNamedChild("Id")
    debugControl:SetFont(smallFont)
    if (Crutch.savedOptions.debugLine) then
        local sourceIdAndName = zo_strformat("<<1>> <<2>>", sourceUnitId, sourceName)
        local targetIdAndName = zo_strformat("<<1>> <<2>>", targetUnitId, targetName)

        local resultString = ""
        if (result) then
            resultString = " " .. (resultStrings[result] or tostring(result))
        end

        local sourceTypeString = ""
        if (sourceType) then
            sourceTypeString = " " .. (unitTypeStrings[sourceType] or tostring(sourceType))
        end

        local targetTypeString = ""
        if (targetType) then
            targetTypeString = " " .. (unitTypeStrings[targetType] or tostring(targetType))
        end

        debugControl:SetText(zo_strformat("<<1>> (<<2>>) [<<3>><<4>>] [<<5>><<6>>]<<7>>", abilityId, timer, sourceIdAndName, sourceTypeString, targetIdAndName, targetTypeString, resultString))
    else
        debugControl:SetText("")
    end

    -- Timer
    local timerControl = control:GetNamedChild("Timer")
    timerControl:SetHidden(hideTimer == 1)
    if (hideTimer ~= 1) then
        timerControl:SetFont(alertFont)
        timerControl:SetHeight(scale)
        timerControl:SetAnchor(LEFT, labelControl, RIGHT, scale * 5 / 18)
    end

    -- Icon
    local iconControl = control:GetNamedChild("Icon")
    iconControl:SetTexture(GetAbilityIcon(abilityId))
    iconControl:SetDimensions(scale, scale)
    iconControl:SetAnchor(RIGHT, labelControl, LEFT, - scale * 2 / 9, 3)

    control:SetHidden(false)
end

local function PlaySoundIfApplicable(dingInIA)
    -- Play a ding sound only in IA for Uppercut and Power Bash
    if (dingInIA == 1
        and Crutch.savedOptions.endlessArchive.dingUppercut
        and GetZoneId(GetUnitZoneIndex("player")) == 1436) then
        PlaySound(SOUNDS.DUEL_START)
    end

    -- Play a ding sound only in IA for other dangerous attacks
    if (dingInIA == 2
        and Crutch.savedOptions.endlessArchive.dingDangerous
        and GetZoneId(GetUnitZoneIndex("player")) == 1436) then
        PlaySound(SOUNDS.DUEL_START)
    end
end

------------------
-- @param priority - if true, this alert will take precedence over others of the same key. This applies to existing alerts and future alerts, as long as this one is still active
local function DisplayAlertCommon(alertKey, abilityId, textLabel, timer, sourceUnitId, sourceName, sourceType, targetUnitId, targetName, targetType, result, priority)
    -- Check for special format
    local customTime, customColor, hideTimer, alertType, resultFilter, dingInIA, customText = Crutch.GetFormatInfo(abilityId)
    if (customText) then
        textLabel = customText
    end
    if (Crutch.savedOptions.general.showSpeshul and Crutch.savedOptions.memes.alertNames) then
        textLabel = Crutch.DecorateNotificationText(textLabel)
    end

    -- Result filter
    if (resultFilter == 1 and result ~= ACTION_RESULT_BEGIN) then
        return
    end
    if (resultFilter == 2 and result ~= ACTION_RESULT_EFFECT_GAINED) then
        return
    end
    if (resultFilter == 3 and result ~= ACTION_RESULT_EFFECT_GAINED_DURATION) then
        return
    end

    -- Custom timer
    if (customTime ~= 0) then
        timer = customTime
    end
    if (type(timer) ~= "number") then
        timer = 1000
        Crutch.dbgOther("|cFF0000Warning: timer is not number, setting to 1000|r")
    end

    -- Normally, we overwrite existing casts of the same ability, if the source is the same. But source
    -- can sometimes be unknown (0), or it's multiple projectiles, etc. If "always display" is specified,
    -- make a new alert line.
    local existing
    for key, data in pairs(alerts) do
        if (data.sourceUnitId == sourceUnitId and data.abilityId == abilityId) then
            existing = key
            break
        end
    end
    if (existing and existing.priority) then return end -- if existing one is priority, don't overwrite
    if (alertType == 2 and existing) then return end -- if existing and this alert has preventOverwrite
    if (alertType == 3 and existing) then -- always display (multiple)
        alertKey = alertKey .. "I"
    end

    local data = alerts[alertKey]
    if (not data) then
        -- Most alerts should be new. Existing ones could happen if overwriting them, so the control will already exist
        alerts[alertKey] = {}
        data = alerts[alertKey]
    end

    -- Set or update the stuff
    data.abilityId = abilityId
    data.sourceUnitId = sourceUnitId
    data.targetUnitId = targetUnitId
    data.endTime = GetGameTimeMilliseconds() + timer
    data.priority = priority

    if (not data.control) then
        local control, controlKey = CreateAlertControl()
        data.control = control
        data.controlKey = controlKey

        -- Find free display slot
        local i = 1
        while (displaySlots[i]) do
            i = i + 1
        end

        displaySlots[i] = alertKey

        local gap = GetScale() * 4 / 9
        local anchorPoint = Crutch.savedOptions.general.anchor
        control:SetAnchor(anchorPoint, CrutchAlertsContainer, anchorPoint, 0, (GetScale() + gap) * (i - 1))
    end

    -----------------------------------
    -- UI things that are only set once
    SetInitialUI(data.control, customColor, alertType, resultFilter, dingInIA, textLabel, sourceUnitId, sourceName, sourceType, targetUnitId, targetName, targetType, result, abilityId, timer, hideTimer)

    -- Dings in IA
    PlaySoundIfApplicable(dingInIA)

    UpdateDisplay()

    -- Start polling if it's not already going
    if (not isPolling) then
        EVENT_MANAGER:RegisterForUpdate(Crutch.name .. "PollV2", 100, UpdateDisplay)
        isPolling = true
    end
end


---------------------------------------------------------------------
-- Alert Keys
---------------------------------------------------------------------
-- ["e" .. unitTag .. abilityId] -- effects
local function GetEffectKey(unitTag, abilityId)
    return string.format("e_%s_%d", unitTag, abilityId)
end

-- ["c" .. abilityId] -- channels (only need self)
local function GetChannelKey(abilityId)
    return string.format("c_%d", abilityId)
end

-- ["g" .. source .. ability .. target] -- general alert. most likely to need interrupting based on source unit id. there shouldn't be many in total tho, so iterating is probably ok
local function GetGeneralKey(sourceUnitId, abilityId, targetUnitId)
    return string.format("g_%d_%d_%d", sourceUnitId, abilityId, targetUnitId)
end

local genericIndex = 0
local function GetGenericKey(abilityId)
    genericIndex = genericIndex + 1
    return string.format("r_%d_%d", abilityId, genericIndex)
end


---------------------------------------------------------------------
-- Display
---------------------------------------------------------------------
function Core.DisplayEffectAlert(unitTag, abilityId, textLabel, timer, unitId)
    local alertKey = GetEffectKey(unitTag, abilityId)
    DisplayAlertCommon(
        alertKey,
        abilityId,
        textLabel,
        timer,
        unitId,
        0, -- sourceName,
        0, -- sourceType,
        0, -- targetUnitId,
        0, -- targetName,
        0, -- targetType,
        0, -- result,
        false -- priority
        )
    return alertKey
end

function Core.DisplayChannelAlert(abilityId, timer, sourceUnitId, sourceName, sourceType, targetUnitId, targetName, targetType, result)
    local alertKey = GetChannelKey(abilityId)
    DisplayAlertCommon(
        alertKey,
        abilityId,
        Crutch.FormatAbilityName(abilityId),
        timer,
        sourceUnitId,
        sourceName,
        sourceType,
        targetUnitId,
        targetName,
        targetType,
        result,
        false -- priority
        )
    return alertKey
end

function Core.DisplayGeneralAlert(abilityId, textLabel, timer, sourceUnitId, sourceName, sourceType, targetUnitId, targetName, targetType, result, priority)
    local alertKey = GetGeneralKey(sourceUnitId, abilityId, targetUnitId)
    DisplayAlertCommon(alertKey, abilityId, textLabel, timer, sourceUnitId, sourceName, sourceType, targetUnitId, targetName, targetType, result, priority)
    return alertKey -- TODO: do something with return value?
end

-- Generic alerts will never overwrite; unique keys are generated. So they also cannot be interrupted by key... probably. Unless using return value, TBD
function Core.DisplayGenericAlert(abilityId, textLabel, timer)
    local alertKey = GetGenericKey(abilityId)
    DisplayAlertCommon(alertKey, abilityId, textLabel, timer, 0, 0, 0, 0, 0, 0, 0, false)
    return alertKey
end


---------------------------------------------------------------------
-- Interrupt / Stop
---------------------------------------------------------------------
local function InterruptAlert(alertKey, showStopped)
    if (not showStopped) then
        return RemoveControl(alertKey)
    end

    local data = alerts[alertKey]
    if (data and not data.interrupted) then
        local expiredTimer = data.endTime - GetGameTimeMilliseconds()

        if (expiredTimer < 100) then
            -- Don't show " - stopped" if it expired naturally (or close enough to naturally)
            return RemoveControl(alertKey)
        else
            -- Otherwise say interrupted
            data.endTime = GetGameTimeMilliseconds() + 1000
            local labelControl = data.control:GetNamedChild("Label")
            labelControl:SetWidth(1200)
            labelControl:SetText(labelControl:GetText() .. " |cA8FFBD- stopped|r")
            labelControl:SetWidth(labelControl:GetTextWidth())
            data.control:GetNamedChild("Timer"):SetHidden(true)
            data.interrupted = true
            return expiredTimer
        end
    end
    return 0
end

function Core.InterruptEffect(unitTag, abilityId, showStopped)
    local alertKey = GetEffectKey(unitTag, abilityId)
    return InterruptAlert(alertKey, showStopped)
end

function Core.InterruptChannel(abilityId, showStopped)
    local alertKey = GetChannelKey(abilityId)
    return InterruptAlert(alertKey, showStopped)
end

-- Only returns 1 expired timer
function Core.InterruptSource(unitId, showStopped)
    local expiredTimer = 0
    for alertKey, data in pairs(alerts) do
        if (data.sourceUnitId == unitId) then
            expiredTimer = InterruptAlert(alertKey, showStopped)
        end
    end
    return expiredTimer
end

-- Only returns 1 expired timer
function Core.InterruptAbility(abilityId, showStopped)
    local expiredTimer = 0
    for alertKey, data in pairs(alerts) do
        if (data.abilityId == abilityId) then
            expiredTimer = InterruptAlert(alertKey, showStopped)
        end
    end
    return expiredTimer
end


---------------------------------------------------------------------
-- Init
---------------------------------------------------------------------
function Core.Initialize()
    controlPool = ZO_ControlPool:New("CrutchAlerts_Line_Template", CrutchAlertsContainer)
end
