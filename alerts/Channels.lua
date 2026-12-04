local Crutch = CrutchAlerts
local C = Crutch.Constants

local arcanistIds = {
    [185805] = true, -- Fatecarver (cost mag)
    [193331] = true, -- Fatecarver (cost stam)
    [183122] = true, -- Exhausting Fatecarver (cost mag)
    [193397] = true, -- Exhausting Fatecarver (cost stam)
    [186366] = true, -- Pragmatic Fatecarver (cost mag)
    [193398] = true, -- Pragmatic Fatecarver (cost stam)
    [183537] = true, -- Remedy Cascade (cost mag)
    [198309] = true, -- Remedy Cascade (cost stam)
    [186193] = true, -- Cascading Fortune (cost mag)
    [198330] = true, -- Cascading Fortune (cost stam)
    [186200] = true, -- Curative Surge (cost mag)
    [198537] = true, -- Curative Surge (cost stam)
}

local jbeamIds = {
    [63029] = true, -- Radiant Destruction
    [63044] = true, -- Radiant Glory
    [63046] = true, -- Radiant Oppression
}

local resultStrings = C.ACTION_RESULTS
local sourceStrings = C.UNIT_TYPES
local effectResults = C.EFFECT_RESULTS

local function OnChannel(_, result, isError, abilityName, _, _, sourceName, sourceType, targetName, targetType, hitValue, _, _, _, sourceUnitId, targetUnitId, abilityId, _)

    if (hitValue <= 75) then return end

    -- Remove the timer if channel gets interrupted
    if (result == ACTION_RESULT_EFFECT_FADED) then
        Crutch.dbgSpam("channel faded (combat)")
        if (Crutch.useCoreV2) then
            Crutch.Core.InterruptChannel(abilityId, true)
        else
            Crutch.Interrupted(targetUnitId, true)
        end
        return
    end

    -- Start debug
    local resultString = ""
    if (result) then
        resultString = (resultStrings[result] or tostring(result))
    end

    local sourceString = ""
    if (sourceType) then
        sourceString = (sourceStrings[sourceType] or tostring(sourceType))
    end
    local targetString = ""
    if (targetType) then
        targetString = (sourceStrings[targetType] or tostring(targetType))
    elseif (targetType == nil) then
        targetString = "nil"
    end

    Crutch.dbgSpam(string.format("A %s(%d): %s(%d) in %d on %s (%d). %s.%s %s",
        sourceName,
        sourceUnitId,
        GetAbilityName(abilityId),
        abilityId,
        hitValue,
        targetName,
        targetUnitId,
        sourceString,
        targetString,
        resultString))
    -- End debug

    if (result == ACTION_RESULT_BEGIN) then
        if (Crutch.useCoreV2) then
            Crutch.Core.DisplayChannelAlert(abilityId, hitValue, sourceUnitId, sourceName, sourceType, targetUnitId, targetName, targetType, result)
        else
            Crutch.DisplayNotification(abilityId, GetAbilityName(abilityId), hitValue, sourceUnitId, sourceName, sourceType, targetUnitId, targetName, targetType, result)
        end
    end
end

local function OnChannelFaded(_, changeType, _, _, _, _, _, _, _, _, _, _, _, _, _, abilityId, sourceType)
    if (changeType ~= EFFECT_RESULT_FADED) then return end
    if (sourceType ~= COMBAT_UNIT_TYPE_PLAYER) then return end

    -- Remove the timer if beam gets interrupted
    Crutch.dbgSpam("channel faded (effect)")
    if (Crutch.useCoreV2) then
        Crutch.Core.InterruptChannel(abilityId, true)
    else
        Crutch.InterruptAbility(abilityId)
    end
end


---------------------------------------------------------------------
-- Init
function Crutch.RegisterChannels()
    -- Eventually I should explore only registering these if Fatecarver is even slotted
    -- Also healy beam though
    if (not Crutch.savedOptions.general.beginHideArcanist) then
        Crutch.dbgOther("Registering Fatecarver/Remedy Cascade")
        for abilityId, _ in pairs(arcanistIds) do
            local eventName = "FC" .. tostring(abilityId)

            Crutch.RegisterForCombatEvent(eventName .. "Begin", OnChannel, ACTION_RESULT_BEGIN, abilityId, nil, COMBAT_UNIT_TYPE_PLAYER)
            Crutch.RegisterForCombatEvent(eventName .. "Faded", OnChannel, ACTION_RESULT_EFFECT_FADED, abilityId, nil, COMBAT_UNIT_TYPE_PLAYER)
        end
    end

    -- Jbeam
    if (Crutch.savedOptions.general.showJBeam) then
        Crutch.dbgOther("Registering Radiant Destruction")
        for abilityId, _ in pairs(jbeamIds) do
            local eventName = "JB" .. tostring(abilityId)

            Crutch.RegisterForCombatEvent(eventName .. "Begin", OnChannel, ACTION_RESULT_BEGIN, abilityId, COMBAT_UNIT_TYPE_PLAYER)
            Crutch.RegisterForEffectChanged(eventName .. "Faded", OnChannelFaded, abilityId)
        end
    end

    -- bad breath
    if (Crutch.savedOptions.general.showEngulfing) then
        Crutch.dbgOther("Registering Engulfing Dragonfire")
        local eventName = Crutch.name .. "Engulfing"

        Crutch.RegisterForCombatEvent("EngulfingBegin", OnChannel, ACTION_RESULT_BEGIN, 20930, COMBAT_UNIT_TYPE_PLAYER)
        Crutch.RegisterForEffectChanged("EngulfingFaded", OnChannelFaded, 20930)
    end

    -- werewolf
    if (Crutch.savedOptions.general.showClawFury) then
        Crutch.dbgOther("Registering Claw Fury")

        Crutch.RegisterForCombatEvent("ClawFuryBegin", OnChannel, ACTION_RESULT_BEGIN, 58864, COMBAT_UNIT_TYPE_PLAYER)
        Crutch.RegisterForEffectChanged("ClawFuryFaded", OnChannelFaded, 58864)
    end

    if (Crutch.savedOptions.general.showInsatiableHunger) then
        Crutch.RegisterForCombatEvent("InsatiableHungerBegin", OnChannel, ACTION_RESULT_BEGIN, 33208, COMBAT_UNIT_TYPE_PLAYER)
        Crutch.RegisterForEffectChanged("InsatiableHungerFaded", OnChannelFaded, 33208)
    end
end

-- For use from settings when toggling
function Crutch.UnregisterChannels()
    Crutch.dbgOther("Unregistering channeled attacks")
    for abilityId, _ in pairs(arcanistIds) do
        Crutch.UnregisterForCombatEvent("FC" .. tostring(abilityId) .. "Begin")
        Crutch.UnregisterForCombatEvent("FC" .. tostring(abilityId) .. "Faded")
    end

    for abilityId, _ in pairs(jbeamIds) do
        Crutch.UnregisterForCombatEvent("JB" .. tostring(abilityId) .. "Begin")
        Crutch.UnregisterForEffectChanged("JB" .. tostring(abilityId) .. "Faded")
    end

    Crutch.UnregisterForCombatEvent("EngulfingBegin")
    Crutch.UnregisterForEffectChanged("EngulfingFaded")

    Crutch.UnregisterForCombatEvent("ClawFuryBegin")
    Crutch.UnregisterForEffectChanged("ClawFuryFaded")

    Crutch.UnregisterForCombatEvent("InsatiableHungerBegin")
    Crutch.UnregisterForEffectChanged("InsatiableHungerFaded")
end
