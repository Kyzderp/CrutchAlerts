local Crutch = CrutchAlerts
local RG = Crutch.Rockgrove
local C = Crutch.Constants


---------------------------------------------------------------------
-- Bahsei
---------------------------------------------------------------------
-- 20s to start
-- 50s after previous finished
local nextPortal = 1
local nextPortalTimer = 20

local effectResults = C.EFFECT_RESULTS

local groupBitterMarrow = {}

local function UpdatePlayersInPortal()
    if (not Crutch.savedOptions.rockgrove.panel.showNumInPortal) then return end
    local count = 0
    local names = ""
    for unitTag, hasMarrow in pairs(groupBitterMarrow) do
        if (hasMarrow == true) then
            count = count + 1
            names = string.format("%s%s ", names, GetUnitDisplayName(unitTag))
        end
    end
    Crutch.InfoPanel.SetLine(RG.PANEL_PORTAL_COUNT_INDEX, "|c9999ff" .. count .. " in portal " .. nextPortal)
    Crutch.InfoPanel.SetLine(RG.PANEL_PORTAL_PLAYERS_INDEX, "|c9999ff" .. names, 0.4)
end

local function OnBitterMarrowChanged(_, changeType, _, _, unitTag, _, _, stackCount, _, _, _, _, _, _, _, abilityId)
    Crutch.dbgOther(string.format("|c8C00FF%s(%s): %d %s|r", GetUnitDisplayName(unitTag), unitTag, stackCount, effectResults[changeType]))

    local changed = false
    if (changeType == EFFECT_RESULT_GAINED) then
        groupBitterMarrow[unitTag] = true
        changed = true
    elseif (changeType == EFFECT_RESULT_FADED) then
        groupBitterMarrow[unitTag] = false
        changed = true
    end

    -- Update suppression
    if (changed) then
        -- If it was the player entering or exiting portal, all units need to be refreshed
        if (AreUnitsEqual("player", unitTag)) then
            Crutch.Drawing.EvaluateAllSuppression()
            RG.linesHidden = groupBitterMarrow[unitTag]
        else
            Crutch.Drawing.EvaluateSuppressionFor(unitTag)
        end

        UpdatePlayersInPortal()
    end
end

-- Player state
local function IsInBahseiPortal(unitTag)
    if (not unitTag) then unitTag = Crutch.playerGroupTag end

    if (groupBitterMarrow[unitTag] == true) then return true end

    return false
end

-- Suppression for attached icons
local PORTAL_SUPPRESSION_FILTER = "CrutchAlertsBahseiPortal"
local function BahseiPortalFilter(unitTag)
    return IsInBahseiPortal(unitTag) == IsInBahseiPortal(Crutch.playerGroupTag)
end


---------------------------------------------------------------------
-- Pre-portal ability icons & portal timers
---------------------------------------------------------------------
local PORTAL_DISPLAY_CHOICES = {
    [2] = {
        [153517] = "Clockwise |t100%:100%:esoui/art/housing/rotation_arrow_reverse.dds:inheritcolor|t", -- CW
        [153518] = "Counter-Clockwise|t100%:100%:esoui/art/housing/rotation_arrow.dds:inheritcolor|t", -- CCW
    },
    [3] = {
        [153517] = "|t100%%:100%%:esoui/art/buttons/large_leftarrow_up.dds:inheritcolor|t LEFT", -- CW
        [153518] = "RIGHT |t100%%:100%%:esoui/art/buttons/large_rightarrow_up.dds:inheritcolor|t", -- CCW
    },
    [4] = {
        [153517] = "RIGHT |t100%%:100%%:esoui/art/buttons/large_rightarrow_up.dds:inheritcolor|t", -- CW
        [153518] = "|t100%%:100%%:esoui/art/buttons/large_leftarrow_up.dds:inheritcolor|t LEFT", -- CCW
    },
}

local function OnPortalSummoned(_, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, abilityId)
    Crutch.InfoPanel.StopCount(RG.PANEL_PORTAL_TIMER_INDEX)
    UpdatePlayersInPortal()

    local alertText = PORTAL_DISPLAY_CHOICES[Crutch.savedOptions.rockgrove.portalDirectionText][abilityId]
    if (alertText) then
        if (Crutch.useCoreV2) then
            Crutch.Core.DisplayGenericAlert(abilityId, alertText, 5000)
        else
            Crutch.DisplayNotification(abilityId, alertText, 5000, 0, "", 0, 0, "", 0, 0, false)
        end
    end

    if (Crutch.savedOptions.rockgrove.panel.showPortalDirection) then
        local display = PORTAL_DISPLAY_CHOICES[2][abilityId]
        Crutch.InfoPanel.SetLine(RG.PANEL_PORTAL_DIRECTION_INDEX, "|c9999ff" .. display)
    end
end

local spoofedAbilities = {} -- Just for cleanup. {abilityId = true}

local function SpoofIcon(abilityId)
    EVENT_MANAGER:UnregisterForUpdate(Crutch.name .. "BahseiIconChange" .. abilityId)
    spoofedAbilities[abilityId] = true
    Crutch.SetAbilityOverlay(abilityId)
    Crutch.dbgOther("Changing " .. GetAbilityName(abilityId))
end

local function UnspoofAllIcons()
    for abilityId, _ in pairs(spoofedAbilities) do
        EVENT_MANAGER:UnregisterForUpdate(Crutch.name .. "BahseiIconChange" .. abilityId)
        Crutch.RemoveAbilityOverlay(abilityId)
    end
end

-- Target time after portal spawns, e.g. Quick Cloak lasts 30s, margin is 4s, so icon should be changed at 26s before next portal
local function MaybeChangeIconLater(abilityId, msUntilPortal)
    if (not Crutch.savedOptions.rockgrove.abilitiesToReplace[abilityId]) then return end

    -- Time in ms until icon change
    local delay = msUntilPortal + Crutch.savedOptions.rockgrove.portalTimeMargin - GetAbilityDuration(abilityId)
    Crutch.dbgOther("Will change " .. GetAbilityName(abilityId) .. " icon in " .. delay .. "ms")
    EVENT_MANAGER:RegisterForUpdate(Crutch.name .. "BahseiIconChange" .. abilityId, delay, function() SpoofIcon(abilityId) end)
end

local function IsMyPortal(nextPortal)
    local myPortal = Crutch.savedOptions.rockgrove.portalNumber
    if (myPortal == 0) then return false end

    return myPortal == nextPortal
end

local function OnPortalEnded()
    nextPortal = (nextPortal == 1) and 2 or 1

    Crutch.InfoPanel.RemoveLine(RG.PANEL_PORTAL_COUNT_INDEX)
    Crutch.InfoPanel.RemoveLine(RG.PANEL_PORTAL_PLAYERS_INDEX)
    Crutch.InfoPanel.RemoveLine(RG.PANEL_PORTAL_DIRECTION_INDEX)

    if (Crutch.savedOptions.rockgrove.panel.showTimeToPortal) then
        Crutch.InfoPanel.CountDownDuration(RG.PANEL_PORTAL_TIMER_INDEX, "|c9999ffPortal " .. nextPortal .. ": ", 50000)
    end

    UnspoofAllIcons()

    if (not IsMyPortal(nextPortal)) then return end

    -- Check if any skills are slotted
    for i = 3, 8 do
        MaybeChangeIconLater(GetSlotBoundId(i, HOTBAR_CATEGORY_PRIMARY), 50000)
        MaybeChangeIconLater(GetSlotBoundId(i, HOTBAR_CATEGORY_BACKUP), 50000)
    end
end

local function OnEnteredCombat()
    -- Check that it's Bahsei HM
    local _, maxHp = GetUnitPower("boss1", COMBAT_MECHANIC_FLAGS_HEALTH)
    if (maxHp ~= 123882576) then
        return
    end

    if (Crutch.savedOptions.rockgrove.panel.showTimeToPortal) then
        Crutch.InfoPanel.CountDownDuration(RG.PANEL_PORTAL_TIMER_INDEX, "|c9999ffPortal 1: ", 20000)
    end

    if (not IsMyPortal(1)) then return end

    -- Check if any skills are slotted
    for i = 3, 8 do
        MaybeChangeIconLater(GetSlotBoundId(i, HOTBAR_CATEGORY_PRIMARY), 20000)
        MaybeChangeIconLater(GetSlotBoundId(i, HOTBAR_CATEGORY_BACKUP), 20000)
    end
end


---------------------------------------------------------------------
local function CleanUp()
    nextPortal = 1
    nextPortalTimer = 20
    UnspoofAllIcons()
    ZO_ClearTable(groupBitterMarrow)
    RG.linesHidden = false
    Crutch.InfoPanel.StopCount(RG.PANEL_PORTAL_TIMER_INDEX)
    Crutch.InfoPanel.RemoveLine(RG.PANEL_PORTAL_COUNT_INDEX)
    Crutch.InfoPanel.RemoveLine(RG.PANEL_PORTAL_PLAYERS_INDEX)
    Crutch.InfoPanel.RemoveLine(RG.PANEL_PORTAL_DIRECTION_INDEX)
end


---------------------------------------------------------------------
-- Register/Unregister
---------------------------------------------------------------------
local origOSIUnitErrorCheck = nil

function RG.RegisterBahseiPortal()
    Crutch.RegisterEnteredGroupCombatListener("RockgroveBahseiPortalEnteredCombat", OnEnteredCombat)

    Crutch.RegisterExitedGroupCombatListener("RockgroveBahseiPortalExitedCombat", CleanUp)

    -- Register for Bahsei portal effect gained/faded
    Crutch.RegisterForEffectChanged("BitterMarrowEffect", OnBitterMarrowChanged, 153423, "group")

    -- Register for Portal summon and end
    Crutch.RegisterForCombatEvent("Clockwise", OnPortalSummoned, ACTION_RESULT_EFFECT_GAINED, 153517)
    Crutch.RegisterForCombatEvent("CounterClockwise", OnPortalSummoned, ACTION_RESULT_EFFECT_GAINED, 153518)
    Crutch.RegisterForCombatEvent("PortalExplode", OnPortalEnded, ACTION_RESULT_EFFECT_GAINED, 153662)

    -- Override OdySupportIcons to also check whether the group member is in the same portal vs not portal
    if (OSI and OSI.UnitErrorCheck) then
        Crutch.dbgOther("|c88FFFF[CT]|r Overriding OSI.UnitErrorCheck")
        origOSIUnitErrorCheck = OSI.UnitErrorCheck
        OSI.UnitErrorCheck = function(unitTag, allowSelf)
            local error = origOSIUnitErrorCheck(unitTag, allowSelf)
            if (error ~= 0) then
                return error
            end
            if (IsInBahseiPortal(Crutch.playerGroupTag) == IsInBahseiPortal(unitTag)) then
                return 0
            else
                return 8
            end
        end
    end

    -- Suppress attached icons when in different portal
    Crutch.Drawing.RegisterSuppressionFilter(PORTAL_SUPPRESSION_FILTER, BahseiPortalFilter)
end

function RG.UnregisterBahseiPortal()
    Crutch.UnregisterEnteredGroupCombatListener("RockgroveBahseiPortalEnteredCombat", OnEnteredCombat)

    Crutch.UnregisterExitedGroupCombatListener("RockgroveBahseiPortalExitedCombat")
    CleanUp()

    Crutch.UnregisterForEffectChanged("BitterMarrowEffect")
    Crutch.UnregisterForCombatEvent("Clockwise")
    Crutch.UnregisterForCombatEvent("CounterClockwise")
    Crutch.UnregisterForCombatEvent("PortalExplode")

    if (OSI and origOSIUnitErrorCheck) then
        Crutch.dbgOther("|c88FFFF[CT]|r Restoring OSI.UnitErrorCheck")
        OSI.UnitErrorCheck = origOSIUnitErrorCheck
    end

    Crutch.Drawing.UnregisterSuppressionFilter(PORTAL_SUPPRESSION_FILTER)
end
