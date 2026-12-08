local Crutch = CrutchAlerts
Crutch.Rockgrove = {
    linesHidden = false,
    PANEL_PORTAL_DIRECTION_INDEX = 5,
    PANEL_PORTAL_COUNT_INDEX = 6,
    PANEL_PORTAL_PLAYERS_INDEX = 7,
    PANEL_PORTAL_TIMER_INDEX = 8,
    PANEL_SCYTHE_INDEX = 10,
    PANEL_CURSED_GROUND_INDEX = 11,
}
local RG = Crutch.Rockgrove
local C = Crutch.Constants

---------------------------------------------------------------------
-- Bahsei
---------------------------------------------------------------------
local function OnKissOfDeath(_, _, _, _, _, _, _, _, _, _, _, _, _, _, _, targetUnitId)
    local unitTag = Crutch.groupIdToTag[targetUnitId]
    Crutch.msg(zo_strformat("Kiss of Death |cFF00FF<<1>>", GetUnitDisplayName(unitTag)))
end


------------------------------------------------------------
-- Curse lines
-- Ideas, curve estimate, data sharing, etc. implementation
-- help from @M0R_Gaming and @Ooki42
------------------------------------------------------------
local CURSE_LINE_Y_OFFSET = 5

local function LineCallback(icon)
    icon:SetTextureHidden(RG.linesHidden)
end

local function DrawConfirmedCurseLines(x, y, z, angle, color, duration)
    local key = Crutch.Drawing.CreateWorldTexture(
        "CrutchAlerts/assets/floor/curse.dds",
        x, y + CURSE_LINE_Y_OFFSET, z,
        44.5, 44.5,
        color,
        false,
        false,
        {-math.pi/2, angle, 0},
        LineCallback)

    -- Needed immediately, otherwise it flashes
    Crutch.Drawing.activeIcons[key]:SetTextureHidden(RG.linesHidden)

    -- Natural expiry
    zo_callLater(function()
        Crutch.Drawing.RemoveWorldTexture(key)
    end, duration)
end

local playerCurseLinesKey
local function DrawInProgressCurseLines()
    EVENT_MANAGER:UnregisterForUpdate(Crutch.name .. "BahseiInProgress")

    -- Remove in progress lines
    if (playerCurseLinesKey) then
        Crutch.Drawing.RemoveWorldTexture(playerCurseLinesKey)
        playerCurseLinesKey = nil
    end

    if (not Crutch.savedOptions.rockgrove.showCursePreview) then return end

    local _, x, y, z = GetUnitRawWorldPosition("player")
    local _, _, heading = GetMapPlayerPosition("player")
    playerCurseLinesKey = Crutch.Drawing.CreateOrientedTexture(
        "CrutchAlerts/assets/floor/curse.dds",
        x, y + CURSE_LINE_Y_OFFSET, z,
        44.5,
        Crutch.savedOptions.rockgrove.cursePreviewColor,
        {-math.pi/2, heading, 0},
        function(icon)
            local _, x, y, z = GetUnitRawWorldPosition("player")
            local _, _, heading = GetMapPlayerPosition("player")
            icon:SetPosition(x, y + CURSE_LINE_Y_OFFSET, z)
            icon:SetOrientation(-math.pi/2, heading, 0)
        end)
end

-- Keep track of timestamps of explosions, setting an expiry of 8 seconds
-- If the LGB curse event isn't received within the expire time, remove
-- the tracked explosion. Otherwise, assume the received event corresponds
-- to the first in the queue.
local explosions = {} -- {[unitTag] = {12343254, 12323567}}
local function OnGroupMemberCurseReceived(unitTag, x, y, z, heading)
    -- Don't do self
    if (AreUnitsEqual("player", unitTag)) then return end

    local explosionTimes = explosions[unitTag]
    if (not explosionTimes) then
        Crutch.dbgOther("|cFF0000Didn't find explosion for " .. GetUnitDisplayName(unitTag))
        return
    end

    local currentTime = GetTimeStamp()

    -- Pop off queue and check it's within range
    local explosion
    while (#explosionTimes > 0) do
        local explosionTime = table.remove(explosionTimes, 1)
        if (currentTime - explosionTime < 8) then
            explosion = explosionTime
            break
        end
    end

    -- Check setting. This is after clearing queue intentionally
    if (not Crutch.savedOptions.rockgrove.showOthersCurseLines) then return end

    if (not explosion) then
        Crutch.dbgOther("|cFF0000Curse event for " .. GetUnitDisplayName(unitTag) .. " received out of range of known explosions")
        return
    end

    local remainingDuration = (explosion + 9 - GetTimeStamp()) * 1000 -- would be full seconds, but good enough (+1 second for safety)
    if (remainingDuration < 0) then
        Crutch.dbgOther("|cFF0000Curse event for " .. GetUnitDisplayName(unitTag) .. " has < 0 remaining duration?! Should not be possible")
        return
    end

    DrawConfirmedCurseLines(x, y, z, heading, Crutch.savedOptions.rockgrove.othersCurseLineColor, remainingDuration)
end
Crutch.OnGroupMemberCurseReceived = OnGroupMemberCurseReceived

local function OnDeathTouchLinesTimeout(changeType, unitTag, playerX, playerY, playerZ, playerHeading)
    EVENT_MANAGER:UnregisterForUpdate(Crutch.name .. "CurseLineTimeout" .. unitTag)

    -- Group member curse
    if (not AreUnitsEqual("player", unitTag)) then
        -- Save the explosion timestamp
        if (changeType == EFFECT_RESULT_FADED) then
            if (not explosions[unitTag]) then
                explosions[unitTag] = {}
            end
            table.insert(explosions[unitTag], GetTimeStamp())
        end
        return
    end

    -- Self curse
    if (changeType == EFFECT_RESULT_GAINED) then
        if (Crutch.savedOptions.rockgrove.curseLineDelay > 0) then
            EVENT_MANAGER:RegisterForUpdate(Crutch.name .. "BahseiInProgress", Crutch.savedOptions.rockgrove.curseLineDelay, DrawInProgressCurseLines)
        else
            DrawInProgressCurseLines()
        end
    elseif (changeType == EFFECT_RESULT_FADED) then
        EVENT_MANAGER:UnregisterForUpdate(Crutch.name .. "BahseiInProgress")

        -- Remove in progress lines
        if (playerCurseLinesKey) then
            Crutch.Drawing.RemoveWorldTexture(playerCurseLinesKey)
            playerCurseLinesKey = nil
        end

        -- Draw confirmed lines for self
        if (Crutch.savedOptions.rockgrove.showCurseLines) then
            DrawConfirmedCurseLines(playerX, playerY, playerZ, playerHeading, Crutch.savedOptions.rockgrove.curseLineColor, 8000)
        end

        -- Always send to group members
        CrutchAlerts.Broadcast.SendCurseExplosion()
    end
end

-- EFFECT_RESULT_FADED fires when you aren't previously cursed, but you walk into cursed ground aoe, it keeps refreshing
-- So add a very short timeout to make sure it's actually an explosion
local function OnDeathTouchLines(_, changeType, _, _, unitTag)
    -- We get the positions here to avoid being... 10ms off
    local _, playerX, playerY, playerZ = GetUnitRawWorldPosition("player")
    local _, _, playerHeading = GetMapPlayerPosition("player")
    if (changeType == EFFECT_RESULT_FADED) then
        EVENT_MANAGER:RegisterForUpdate(Crutch.name .. "CurseLineTimeout" .. unitTag, 10, function()
            OnDeathTouchLinesTimeout(changeType, unitTag, playerX, playerY, playerZ, playerHeading)
        end)
    else
        EVENT_MANAGER:UnregisterForUpdate(Crutch.name .. "CurseLineTimeout" .. unitTag)
        OnDeathTouchLinesTimeout(changeType, unitTag, playerX, playerY, playerZ, playerHeading)
    end
end

local function TestCurseLines()
    Crutch.RegisterForEffectChanged("DeathTouchLinesTest", OnDeathTouchLines, 61509, "group")
end
Crutch.TestCurseLines = TestCurseLines
-- /script CrutchAlerts.TestCurseLines()
-- /script CrutchAlerts.savedOptions.drawing.placedOriented.useDepthBuffers = false


------------------------------------------------------------
-- Curse icons
------------------------------------------------------------
local CURSE_UNIQUE_NAME = "CrutchAlertsRGDeathTouch"

local cycleTime = 700
local function DeathTouchIconUpdate(icon, unitTag, endTime)
    local duration = endTime * 1000 - GetGameTimeMilliseconds()
    if (duration < -1000) then
        Crutch.RemoveAttachedIconForUnit(unitTag, CURSE_UNIQUE_NAME)
        return
    end

    -- Countdown text
    local text
    if (duration <= 0) then
        text = "!"
    elseif (duration <= 1100) then
        text = string.format("%.1f", duration / 1000)
    else
        text = tostring(math.ceil(duration / 1000))
    end
    icon:SetText(text)

    -- Pulsing animation in last few seconds
    if (duration <= 2500) then
        local t = ((2500 - duration) % cycleTime) / cycleTime

        -- Color
        if (duration < 1000) then
            Crutch.Drawing.Animation.PulseUpdate(icon:GetCompositeTexture(), t, C.RED)
        else
            Crutch.Drawing.Animation.PulseUpdate(icon:GetCompositeTexture(), t, C.REDORANGE)
        end
    end
end

local function OnDeathTouch(_, changeType, _, _, unitTag, beginTime, endTime)
    if (changeType == EFFECT_RESULT_GAINED or changeType == EFFECT_RESULT_UPDATED) then
        local duration = (endTime - beginTime) * 1000
        Crutch.SetAttachedIconForUnit(unitTag, CURSE_UNIQUE_NAME, C.PRIORITY.MECHANIC_1_PRIORITY, nil, 120, nil, false, function(icon)
            DeathTouchIconUpdate(icon, unitTag, endTime)
        end,
        {
            label = {
                text = "9",
                size = 45,
                color = {1, 1, 1, 0.8},
            },
            composite = {
                size = 1.7,
                init = function(composite)
                    Crutch.Drawing.Animation.PulseInitial(composite, "CrutchAlerts/assets/shape/diamond.dds", 0.5, {1, 0.5, 0, 1})
                    composite:SetAlpha(0.8)
                end,
            },
        })
    elseif (changeType == EFFECT_RESULT_FADED) then
        Crutch.RemoveAttachedIconForUnit(unitTag, CURSE_UNIQUE_NAME)
    end
end
Crutch.OnDeathTouch = OnDeathTouch
-- /script CrutchAlerts.OnDeathTouch(nil, EFFECT_RESULT_GAINED, nil, nil, "player", GetGameTimeMilliseconds() / 1000, GetGameTimeMilliseconds() / 1000 + 9) zo_callLater(function() CrutchAlerts.OnDeathTouch(nil, EFFECT_RESULT_FADED, nil, nil, "player") end, 9000)
-- /script CrutchAlerts.OnDeathTouch(nil, EFFECT_RESULT_GAINED, nil, nil, "player", GetGameTimeMilliseconds() / 1000, GetGameTimeMilliseconds() / 1000 + 9)
-- /script CrutchAlerts.OnDeathTouch(nil, EFFECT_RESULT_FADED, nil, nil, "player")


------------------------------------------------------------
-- Bleeding
------------------------------------------------------------
local numBleeds = 0
local function OnBleeding(_, changeType, _, _, unitTag, beginTime, endTime)
    local atName = GetUnitDisplayName(unitTag)
    local tagId = Crutch.GetGroupTagNumber(unitTag)
    local fakeSourceUnitId = 8880080 + tagId + numBleeds -- TODO: really gotta rework the alerts and stop hacking around like this
    -- numBleeds is added just to get a unique number, because core can only display one per source id * ability id

    -- Gained only; don't cancel it when FADED because it would only happen on death, and the hacky source ID wouldn't match anyway
    if (changeType ~= EFFECT_RESULT_GAINED) then
        return
    end

    numBleeds = numBleeds + 1

    -- Event is not registered if NEVER, so the only other option is HEAL (which includes self)
    if (Crutch.savedOptions.rockgrove.showBleeding == "ALWAYS"
        or atName == GetUnitDisplayName("player")
        or GetSelectedLFGRole() == LFG_ROLE_HEAL) then
        local label = zo_strformat("|cfff1ab<<C:1>>|cAAAAAA on <<2>>|r", GetAbilityName(153179), atName)
        if (Crutch.useCoreV2) then
            Crutch.Core.DisplayGenericAlert(153179, label, (endTime - beginTime) * 1000)
        else
            Crutch.DisplayNotification(153179, label, (endTime - beginTime) * 1000, fakeSourceUnitId, 0, 0, 0, 0, 0, 0, false)
        end
    end
end


---------------------------------------------------------------------
-- Info Panel
---------------------------------------------------------------------
local CURSED_GROUND_PREFIX = zo_strformat("|c8ef5f5<<C:1>>: ", GetAbilityName(152475))
local SCYTHE_PREFIX = zo_strformat("|c64c200<<C:1>>: ", GetAbilityName(150067))
local function OnCursedGround()
    -- 27.2
    Crutch.InfoPanel.CountDownDuration(RG.PANEL_CURSED_GROUND_INDEX, CURSED_GROUND_PREFIX, 27200)
end

local function OnScythe()
    Crutch.InfoPanel.CountDownDuration(RG.PANEL_SCYTHE_INDEX, SCYTHE_PREFIX, 15000)
end

local function OnEnteredCombat()
    -- Check that it's Bahsei
    local _, maxHp = GetUnitPower("boss1", COMBAT_MECHANIC_FLAGS_HEALTH)
    if (maxHp ~= 123882576 -- HM
        and maxHp ~= 65201356 -- Vet
        and maxHp ~= 21812840 -- Norm
        ) then
        return
    end

    if (Crutch.savedOptions.rockgrove.panel.showCursedGround) then
        -- Vet testing: 14.1, 22.9 (had salvo), 17.6 (salvo); 11.4
        Crutch.InfoPanel.CountDownDuration(RG.PANEL_CURSED_GROUND_INDEX, CURSED_GROUND_PREFIX, 11400)
    end
    if (Crutch.savedOptions.rockgrove.panel.showScythe) then
        Crutch.InfoPanel.CountDownDuration(RG.PANEL_SCYTHE_INDEX, SCYTHE_PREFIX, 15000)
    end
end


---------------------------------------------------------------------
-- Abom spoofing
---------------------------------------------------------------------
local ABOM_SUMMONED_ID = 150030
local trackedAboms = {} -- {unitId = index}
local lastAbomEvents = {} -- {unitId = timeMs}
local numAboms = 0

local ABOM_MAX_HP = {
    [123882576] = 7044070, -- HM
    [65201356] = 3234192, -- vet
    [21812840] = 2011820, -- norm
}
local function GetAbomMaxHp()
    local _, maxHp = GetUnitPower("boss1", COMBAT_MECHANIC_FLAGS_HEALTH)
    return ABOM_MAX_HP[maxHp] or 100
end

-- If no relevant combat events have been received for an abom id for X seconds, treat it as abom died
local function OnAbomCombatEvent(_, _, _, _, _, _, _, _, _, _, _, _, _, _, _, targetUnitId)
    if (trackedAboms[targetUnitId]) then
        lastAbomEvents[targetUnitId] = GetGameTimeMilliseconds()
    end
end

local function UntrackAbom(targetUnitId)
    Crutch.UntrackUnitForSpoofing(targetUnitId)
    if (trackedAboms[targetUnitId]) then
        Crutch.BossHealthBar.StopExtraInfoCount(trackedAboms[targetUnitId])
        Crutch.dbgOther("abom " .. trackedAboms[targetUnitId] .. " died " .. targetUnitId)
    end
    trackedAboms[targetUnitId] = nil
    lastAbomEvents[targetUnitId] = nil
end

local function MaybeStopUpdatingAboms()
    if (not next(lastAbomEvents)) then
        EVENT_MANAGER:UnregisterForUpdate("CrutchAlertsAbomUpdate")
    end
end

-- Run every 5 seconds, check if aboms expired
local function UpdateAboms()
    local now = GetGameTimeMilliseconds()
    for unitId, lastTime in pairs(lastAbomEvents) do
        if (now - lastTime > 8000) then
            Crutch.dbgOther("|cFF0000abom expired " .. unitId)
            UntrackAbom(unitId)
        end
    end
    MaybeStopUpdatingAboms()
end

local function OnAbomSummoned(_, _, _, _, _, _, _, _, _, _, _, _, _, _, _, targetUnitId)
    numAboms = numAboms + 1
    Crutch.TrackUnitForSpoofing(targetUnitId, "Abomination " .. numAboms, "boss" .. (numAboms + 1), GetAbomMaxHp())
    trackedAboms[targetUnitId] = numAboms + 1
    lastAbomEvents[targetUnitId] = GetGameTimeMilliseconds()
    Crutch.BossHealthBar.CountDownExtraInfoDuration(numAboms + 1, 0)
    Crutch.dbgOther("abom " .. numAboms .. " summoned " .. targetUnitId)
    EVENT_MANAGER:RegisterForUpdate("CrutchAlertsAbomUpdate", 5000, UpdateAboms)
end

local function OnUnitDied(_, _, _, _, _, _, _, _, _, _, _, _, _, _, _, targetUnitId)
    UntrackAbom(targetUnitId)
end

local function UntrackAllAboms()
    for unitId, _ in pairs(trackedAboms) do
        UntrackAbom(unitId)
    end
    ZO_ClearTable(lastAbomEvents)
end

-- TODO: 19.416, 21.471, 20.681
local function OnAbomSlam(_, _, _, _, _, _, _, _, _, _, _, _, _, _, _, targetUnitId)
    if (not trackedAboms[targetUnitId]) then
        Crutch.dbgOther("|cFF0000not an abom? " .. targetUnitId)
        return
    end

    Crutch.BossHealthBar.CountDownExtraInfoDuration(trackedAboms[targetUnitId], 19400)
end


---------------------------------------------------------------------
---------------------------------------------------------------------
-- This seems to work fine enough for upstairs. When already in portal or when going into portal with buttons active, this procs the event. So I guess the ID is the same for portal pads, which is probably fine to have an alert for the buttons being ready?
-- But it also re-procs when exiting portal (after successful beaming), need to check that
local RAY_OF_HOPE_ID = 153561
local function OnRayOfHope(_, result, _, _, _, _, sourceName, sourceType, targetName, targetType, hitValue, _, _, _, sourceUnitId, targetUnitId, abilityId)
    if (result == ACTION_RESULT_EFFECT_GAINED) then
        if (Crutch.useCoreV2) then
            Crutch.Core.DisplayGeneralAlert(RAY_OF_HOPE_ID, Crutch.FormatAbilityName(RAY_OF_HOPE_ID), 10000, sourceUnitId, sourceName, sourceType, targetUnitId, targetName, targetType, result, false)
        else
            Crutch.DisplayNotification(RAY_OF_HOPE_ID, zo_strformat("<<1>>", GetAbilityName(RAY_OF_HOPE_ID)), 10000, sourceUnitId, 0, 0, targetUnitId, 0, 0, 0, false)
        end
    elseif (result == ACTION_RESULT_EFFECT_FADED) then
        if (Crutch.useCoreV2) then
            Crutch.Core.InterruptAbility(RAY_OF_HOPE_ID, true)
        else
            Crutch.InterruptAbility(RAY_OF_HOPE_ID, true)
        end
    end
end


---------------------------------------------------------------------
---------------------------------------------------------------------
local function CleanUp()
    Crutch.InfoPanel.StopCount(RG.PANEL_CURSED_GROUND_INDEX)
    Crutch.InfoPanel.StopCount(RG.PANEL_SCYTHE_INDEX)
    numBleeds = 0
    ZO_ClearTable(explosions)
    EVENT_MANAGER:UnregisterForUpdate(Crutch.name .. "BahseiInProgress")

    numAboms = 0
    UntrackAllAboms()
end


---------------------------------------------------------------------
-- Register/Unregister
---------------------------------------------------------------------
local origOSIUnitErrorCheck = nil

function Crutch.RegisterRockgrove()
    Crutch.dbgOther("|c88FFFF[CT]|r Registered Rockgrove")

    Crutch.RegisterEnteredGroupCombatListener("RockgroveEnteredCombat", OnEnteredCombat)
    Crutch.RegisterExitedGroupCombatListener("RockgroveExitedCombat", CleanUp)

    RG.RegisterOax()
    RG.RegisterBahseiPortal()

    -- Register for Kiss of Death
    if (Crutch.savedOptions.general.showRaidDiag) then
        Crutch.RegisterForCombatEvent("KissOfDeath", OnKissOfDeath, nil, 152654)
    end

    -- Register for Bleeding
    if (Crutch.savedOptions.rockgrove.showBleeding ~= "NEVER") then
        Crutch.RegisterForEffectChanged("Bleeding", OnBleeding, 153179, "group")
    end

    -- Register for Death Touch
    if (Crutch.savedOptions.rockgrove.showCurseIcons) then
        Crutch.RegisterForEffectChanged("DeathTouch", OnDeathTouch, 150078, "group")
    end

    -- Register for Death Touch lines
    Crutch.RegisterForEffectChanged("DeathTouchLines", OnDeathTouchLines, 150078, "group")

    -- Cursed Ground timer
    if (Crutch.savedOptions.rockgrove.panel.showCursedGround) then
        Crutch.RegisterForCombatEvent("CursedGround", OnCursedGround, ACTION_RESULT_BEGIN, 152475)
    end

    -- Sickle Strike timer
    if (Crutch.savedOptions.rockgrove.panel.showScythe) then
        Crutch.RegisterForCombatEvent("Scythe", OnScythe, ACTION_RESULT_BEGIN, 150067)
    end

    -- Abom spoofing
    if (Crutch.savedOptions.experimental) then
        -- gained duration fires with a different id when coming back from portal. probably best to just remove an abom when there haven't been any events for it in X seconds
        Crutch.RegisterForCombatEvent("AbomSummoned", OnAbomSummoned, ACTION_RESULT_EFFECT_GAINED, ABOM_SUMMONED_ID)
        Crutch.RegisterForCombatEvent("AbomDied", OnUnitDied, ACTION_RESULT_DIED)
        Crutch.RegisterForCombatEvent("AbomSlam", OnAbomSlam, ACTION_RESULT_BEGIN, 149922)
        Crutch.RegisterForCombatEvent("AbomCombat", OnAbomCombatEvent, nil, nil, nil, COMBAT_UNIT_TYPE_NONE)
    end

    -- Synergy
    if (Crutch.savedOptions.experimental) then
        Crutch.RegisterForCombatEvent("RayOfHope", OnRayOfHope, nil, RAY_OF_HOPE_ID)
    end
end

function Crutch.UnregisterRockgrove()
    -- Clean up in case of PTE; unit tags may change
    if (playerCurseLinesKey) then
        Crutch.Drawing.RemoveWorldTexture(playerCurseLinesKey)
        playerCurseLinesKey = nil
    end

    Crutch.UnregisterEnteredGroupCombatListener("RockgroveEnteredCombat")
    Crutch.UnregisterExitedGroupCombatListener("RockgroveExitedCombat")

    CleanUp()

    RG.UnregisterOax()
    RG.UnregisterBahseiPortal()

    Crutch.UnregisterForCombatEvent("KissOfDeath")
    Crutch.UnregisterForEffectChanged("Bleeding")
    Crutch.UnregisterForEffectChanged("DeathTouch")
    Crutch.UnregisterForEffectChanged("DeathTouchLines")
    Crutch.UnregisterForCombatEvent("CursedGround")
    Crutch.UnregisterForCombatEvent("Scythe")
    Crutch.UnregisterForCombatEvent("AbomSummoned")
    Crutch.UnregisterForCombatEvent("AbomDied")
    Crutch.UnregisterForCombatEvent("AbomSlam")
    Crutch.UnregisterForCombatEvent("AbomCombat")
    Crutch.UnregisterForCombatEvent("RayOfHope")

    Crutch.dbgOther("|c88FFFF[CT]|r Unregistered Rockgrove")
end
