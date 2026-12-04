local Crutch = CrutchAlerts
Crutch.OsseinCage = {}
local C = Crutch.Constants


---------------------------------------------------------------------
-- Immolating Sphere
---------------------------------------------------------------------
-- there's a 237011 begin cast where the target is already known, then gained with hitvalue > 1. it fades before the damage hits
-- 237030 is accurate for the remove effect, but we still need 237011 fade in case of caster dying
-- probably no need to draw for the begin cast
local IMMOLATING_FIRST_ID = 237011
local IMMOLATING_SECOND_ID = 237030
local immolatingCircles = {}
local immolatingSecondPart = {} -- track 237030

local function RemoveImmolatingCircle(unitTag)
    if (immolatingCircles[unitTag]) then
        Crutch.Drawing.RemoveWorldTexture(immolatingCircles[unitTag])
        immolatingCircles[unitTag] = nil
    end
    immolatingSecondPart[unitTag] = nil -- always do this, in case of unit tag changes
end

local function OnImmolatingSphereGained(_, _, _, _, _, _, _, _, _, _, hitValue, _, _, _, _, targetUnitId, abilityId)
    if (abilityId == IMMOLATING_FIRST_ID and hitValue <= 1) then return end

    local unitTag = Crutch.groupIdToTag[targetUnitId]
    if (not unitTag) then Crutch.dbgOther("|cFF0000couldn't find target for immolating " .. targetUnitId) return end

    if (abilityId == IMMOLATING_SECOND_ID) then
        -- there should already be a circle; just track this so that first id faded doesn't remove circle
        immolatingSecondPart[unitTag] = true
        return
    end

    -- Always remove previous control before creating new so we don't just overwrite and lose the key, but don't touch immolatingSecondPart
    if (immolatingCircles[unitTag]) then
        Crutch.Drawing.RemoveWorldTexture(immolatingCircles[unitTag])
    end

    local function ImmolatingFunc(icon)
        local _, x, y, z = GetUnitRawWorldPosition(unitTag)
        icon:SetPosition(x, y, z)
    end

    local _, x, y, z = GetUnitRawWorldPosition(unitTag)
    local key = Crutch.Drawing.CreateWorldTexture(
        "CrutchAlerts/assets/floor/circle.dds",
        x, y, z,
        7, 7,
        {1, 0.5, 0, 0.6},
        false,
        false,
        C.FLAT_ORIENTATION,
        ImmolatingFunc)

    immolatingCircles[unitTag] = key
end

local function OnImmolatingSphereFaded(_, _, _, _, _, _, _, _, _, _, hitValue, _, _, _, _, targetUnitId, abilityId)
    local unitTag = Crutch.groupIdToTag[targetUnitId]
    if (not unitTag) then Crutch.dbgOther("|cFF0000couldn't find faded target for immolating " .. targetUnitId) return end

    if (abilityId == IMMOLATING_FIRST_ID and immolatingSecondPart[unitTag]) then
        -- if second part is already active, then fading first part should not remove circle
        return
    end

    RemoveImmolatingCircle(unitTag)
end


---------------------------------------------------------------------
-- Stricken
---------------------------------------------------------------------
local function OnStricken(_, changeType, _, _, unitTag, beginTime, endTime, stackCount, _, _, _, _, _, _, unitId, abilityId)
    local atName = GetUnitDisplayName(unitTag)
    local tagId = Crutch.GetGroupTagNumber(unitTag)
    local fakeSourceUnitId = 8880100 + tagId -- TODO: really gotta rework the alerts and stop hacking around like this

    -- Gained
    if (changeType == EFFECT_RESULT_GAINED) then
        if (Crutch.savedOptions.general.showRaidDiag) then
            Crutch.msg(zo_strformat("<<1>> got Stricken", atName))
        end

        -- Event is not registered if NEVER, so the only other option is TANK
        if (Crutch.savedOptions.osseincage.showStricken == "ALWAYS" or GetSelectedLFGRole() == LFG_ROLE_TANK) then
            local label = zo_strformat("|ca361ff<<C:1>>: <<2>>|r", GetAbilityName(abilityId), atName)
            if (Crutch.useCoreV2) then
                Crutch.Core.DisplayEffectAlert(unitTag, abilityId, label, (endTime - beginTime) * 1000, unitId)
            else
                Crutch.DisplayNotification(abilityId, label, (endTime - beginTime) * 1000, fakeSourceUnitId, 0, 0, 0, 0, 0, 0, false)
            end
        end

    -- Faded
    elseif (changeType == EFFECT_RESULT_FADED) then
        if (Crutch.savedOptions.general.showRaidDiag) then
            Crutch.msg(zo_strformat("<<1>> is no longer Stricken", atName))
        end

        if (Crutch.useCoreV2) then
            Crutch.Core.InterruptEffect(unitTag, abilityId, true)
        else
            Crutch.Interrupted(fakeSourceUnitId)
        end
    end
end


---------------------------------------------------------------------
-- Icons for Dominator's Chains
---------------------------------------------------------------------
-- Chains start off with an initial debuff, 232773 and 232775
-- 4 seconds later, the real tether starts, 232780 and 232779. The initial debuff fades immediately after
-- We need to account for the possibility of someone dying during the 4 seconds,
-- which means the tether doesn't cast
local CHAIN_UNIQUE_NAME = "CrutchAlertsOCChain"
local chainsDisplaying1, chainsDisplaying2 -- unit tag of player if there is some kind of chains on them

local UNSAFE = 20 -- Chains have red effect when under 20m
local SUS = 25
local SAFE = 30 -- Arbitrary number just for the constant
local prevInThreshold = UNSAFE
local function ChangeLineColor(distance)
    if (distance <= UNSAFE) then
        if (prevInThreshold == UNSAFE) then
            return -- No change, still red
        end
        prevInThreshold = UNSAFE
        Crutch.SetLineColor(1, 0, 0, 0.5, 0.5, Crutch.savedOptions.debugLineDistance)
    elseif (distance <= SUS) then
        if (prevInThreshold == SUS) then
            return -- No change, still yellow
        end
        prevInThreshold = SUS
        Crutch.SetLineColor(1, 1, 0, 0.4, 0.4, Crutch.savedOptions.debugLineDistance)
    else
        if (prevInThreshold == SAFE) then
            return -- No change, still green
        end
        prevInThreshold = SAFE
        Crutch.SetLineColor(0, 1, 0, 0.3, 0.3, Crutch.savedOptions.debugLineDistance)
    end
end

local function AddChainToPlayer(unitTag)
    if (chainsDisplaying1 == unitTag or chainsDisplaying2 == unitTag) then
        -- If this is the same player, do nothing because it's already displaying
        return
    end

    local iconPath = "esoui/art/trials/vitalitydepletion.dds"

    Crutch.dbgSpam(string.format("Setting |t100%%:100%%:%s|t for %s", iconPath, GetUnitDisplayName(unitTag)))
    Crutch.SetAttachedIconForUnit(unitTag, CHAIN_UNIQUE_NAME, C.PRIORITY.MECHANIC_1_PRIORITY, iconPath, 100, {1, 0, 1, 1})


    if (not chainsDisplaying1) then
        -- If no one has chains yet, consider this the first one and save it for later
        chainsDisplaying1 = unitTag
    else
        -- If the other player has already received it, we can draw the line
        chainsDisplaying2 = unitTag
        prevInThreshold = UNSAFE
        Crutch.SetLineColor(1, 0, 0, 0.4, 0.4, Crutch.savedOptions.debugLineDistance)
        Crutch.DrawLineBetweenPlayers(chainsDisplaying1, unitTag, ChangeLineColor)
    end
end
Crutch.AddChainToPlayer = AddChainToPlayer -- /script CrutchAlerts.AddChainToPlayer("group1") CrutchAlerts.AddChainToPlayer("group2")

-- Completely remove it from both players, and remove the line
local function RemoveChain()
    Crutch.RemoveLine()
    Crutch.RemoveAttachedIconForUnit(chainsDisplaying1, CHAIN_UNIQUE_NAME)
    Crutch.RemoveAttachedIconForUnit(chainsDisplaying2, CHAIN_UNIQUE_NAME)
    chainsDisplaying1 = nil
    chainsDisplaying2 = nil
end

local tethered = {} -- Anyone who has the real tether. [@name] = true
local function OnChainsInitial(_, changeType, _, _, unitTag)
    if (changeType == EFFECT_RESULT_GAINED) then
        -- Show the icons and line as soon as the initial debuff starts
        AddChainToPlayer(unitTag)
    elseif (changeType == EFFECT_RESULT_FADED) then
        -- When it fades, check if the real tether is already up. If yes, do nothing.
        if (tethered[unitTag]) then
            return
        end

        -- If not, then the player died before the actual tether appeared, so remove the icons
        RemoveChain()
    end
end

-- The actual tether when it's active
local function OnChainsTether(_, changeType, _, _, unitTag)
    if (changeType == EFFECT_RESULT_GAINED) then
        tethered[unitTag] = true
        AddChainToPlayer(unitTag) -- This shouldn't be needed, but idk, do it anyway
    elseif (changeType == EFFECT_RESULT_FADED) then
        tethered[unitTag] = nil
        RemoveChain()
    end
end


---------------------------------------------------------------------
---------------------------------------------------------------------
local function CleanUp()
    for i = 1, MAX_GROUP_SIZE_THRESHOLD do
        RemoveImmolatingCircle("group" .. i)
    end
end


---------------------------------------------------------------------
-- Register/Unregister
---------------------------------------------------------------------
function Crutch.RegisterOsseinCage()
    Crutch.dbgOther("|c88FFFF[CT]|r Registered Ossein Cage")

    Crutch.OsseinCage.RegisterCarrion()
    Crutch.OsseinCage.RegisterOCZoneTwins()

    Crutch.RegisterExitedGroupCombatListener("CrutchOsseinCageExitedCombat", CleanUp)

    -- Immolating Sphere
    if (Crutch.savedOptions.osseincage.showImmolating) then
        Crutch.RegisterForCombatEvent("ImmolatingGained1", OnImmolatingSphereGained, ACTION_RESULT_EFFECT_GAINED, IMMOLATING_FIRST_ID)
        Crutch.RegisterForCombatEvent("ImmolatingGained2", OnImmolatingSphereGained, ACTION_RESULT_EFFECT_GAINED, IMMOLATING_SECOND_ID)
        Crutch.RegisterForCombatEvent("ImmolatingFaded1", OnImmolatingSphereFaded, ACTION_RESULT_EFFECT_FADED, IMMOLATING_FIRST_ID)
        Crutch.RegisterForCombatEvent("ImmolatingFaded2", OnImmolatingSphereFaded, ACTION_RESULT_EFFECT_FADED, IMMOLATING_SECOND_ID)
    end

    -- Stricken (tank swap)
    if (Crutch.savedOptions.osseincage.showStricken ~= "NEVER") then
        Crutch.RegisterForEffectChanged("Stricken", OnStricken, 235594, "group")
    end

    -- Icons/line for Dominator's Chains
    if (Crutch.savedOptions.osseincage.showChains) then
        Crutch.RegisterForEffectChanged("ChainsInitial1", OnChainsInitial, 232773, "group")
        Crutch.RegisterForEffectChanged("ChainsInitial2", OnChainsInitial, 232775, "group")
        Crutch.RegisterForEffectChanged("ChainsTether1", OnChainsTether, 232779, "group")
        Crutch.RegisterForEffectChanged("ChainsTether2", OnChainsTether, 232780, "group")
    end
end

function Crutch.UnregisterOsseinCage(isSameZone)
    Crutch.OsseinCage.UnregisterCarrion()
    Crutch.OsseinCage.UnregisterOCZoneTwins()

    Crutch.UnregisterExitedGroupCombatListener("CrutchOsseinCageExitedCombat")

    Crutch.UnregisterForCombatEvent("ImmolatingGained1")
    Crutch.UnregisterForCombatEvent("ImmolatingGained2")
    Crutch.UnregisterForCombatEvent("ImmolatingFaded1")
    Crutch.UnregisterForCombatEvent("ImmolatingFaded2")
    Crutch.UnregisterForEffectChanged("Stricken")
    Crutch.UnregisterForEffectChanged("ChainsInitial1")
    Crutch.UnregisterForEffectChanged("ChainsInitial2")
    Crutch.UnregisterForEffectChanged("ChainsTether1")
    Crutch.UnregisterForEffectChanged("ChainsTether2")

    -- Clean up in case of PTE; unit tags may change
    Crutch.RemoveAllAttachedIcons(ENFEEBLEMENT_UNIQUE_NAME)
    Crutch.RemoveAllAttachedIcons(CHAIN_UNIQUE_NAME)
    RemoveChain()

    -- Might be possible for someone to have incoming, but then player steps through a portal and has loadscreen?
    if (not isSameZone) then
        for i = 1, MAX_GROUP_SIZE_THRESHOLD do
            RemoveImmolatingCircle("group" .. i)
        end
    end

    Crutch.dbgOther("|c88FFFF[CT]|r Unregistered Ossein Cage")
end
