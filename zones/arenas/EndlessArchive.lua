local Crutch = CrutchAlerts

---------------------------------------------------------------------
-- Meteor
---------------------------------------------------------------------
local SCALING_ID = 227772
local meteorRadials = {}

local function OnScalingGained(_, _, _, _, _, _, _, _, _, _, _, _, _, _, _, targetUnitId)
    if (meteorRadials[targetUnitId]) then return end -- there's hitvalue 0 and 1, but we don't want dupe displays anyway
    local index = Crutch.Radial.DoCooldown(10000, GetAbilityIcon(211976), 1, 0, 0)
    meteorRadials[targetUnitId] = index
    Crutch.dbgOther(zo_strformat("meteor scaling <<1>> on index <<2>>", targetUnitId, index))
end

local function UpdateMeteorColor(unitId)
    local index = meteorRadials[unitId]
    if (not index) then return end

    local hasMajor = Crutch.majorCowardiceUnitIds[unitId]
    local hasMinor = Crutch.minorCowardiceUnitIds[unitId]
    local r, g, b = 0, 0, 0
    if (hasMajor and hasMinor) then
        r, g, b = 0, 1, 1
    elseif (hasMajor) then
        r, g, b = 0, 1, 0
    elseif (hasMinor) then
        r, g, b = 1, 1, 0
    end

    Crutch.Radial.SetColor(index, r, g, b)
end

local function OnMeteorDied(_, _, _, _, _, _, _, _, _, _, _, _, _, _, _, targetUnitId)
    local index = meteorRadials[targetUnitId]
    if (not index) then return end

    Crutch.dbgOther(zo_strformat("meteor <<1>> index <<2>> died", targetUnitId, index))
    Crutch.Radial.RemoveCooldown(index)

    -- TODO: interrupt luminous eruption alert too?
end


---------------------------------------------------------------------
-- Track Major Cowardice to decide whether to display prominent alert
---------------------------------------------------------------------
Crutch.majorCowardiceUnitIds = {}
Crutch.minorCowardiceUnitIds = {}

local function OnMajorCowardice(_, changeType, _, _, _, _, _, _, _, _, _, _, _, unitName, unitId)
    if (changeType == EFFECT_RESULT_GAINED or changeType == EFFECT_RESULT_UPDATED) then
        Crutch.majorCowardiceUnitIds[unitId] = true
        Crutch.dbgSpam(zo_strformat("|c00FF00<<1>> (<<2>>) got major cowardice|r", unitName, unitId))
        UpdateMeteorColor(unitId, true)
    elseif (changeType == EFFECT_RESULT_FADED) then
        Crutch.majorCowardiceUnitIds[unitId] = nil
        UpdateMeteorColor(unitId, false)
    end
end

local function OnMinorCowardice(_, changeType, _, _, _, _, _, _, _, _, _, _, _, unitName, unitId)
    if (changeType == EFFECT_RESULT_GAINED or changeType == EFFECT_RESULT_UPDATED) then
        Crutch.minorCowardiceUnitIds[unitId] = true
        Crutch.dbgSpam(zo_strformat("|c00FF00<<1>> (<<2>>) got minor cowardice|r", unitName, unitId))
        UpdateMeteorColor(unitId, true)
    elseif (changeType == EFFECT_RESULT_FADED) then
        Crutch.minorCowardiceUnitIds[unitId] = nil
        UpdateMeteorColor(unitId, false)
    end
end


---------------------------------------------------------------------
-- Automatic Fabled markers
---------------------------------------------------------------------
local availableMarkers = {
    -- I put them in this order because I think 7 and 8 (swords and skull) are harder to see
    TARGET_MARKER_TYPE_ONE,
    TARGET_MARKER_TYPE_FIVE,
    TARGET_MARKER_TYPE_TWO,
    TARGET_MARKER_TYPE_SEVEN,
    TARGET_MARKER_TYPE_SIX,
    TARGET_MARKER_TYPE_FOUR,
    TARGET_MARKER_TYPE_THREE,
    TARGET_MARKER_TYPE_EIGHT,
}

local usedMarkers = {} -- [TARGET_MARKER_TYPE_EIGHT] = true,

-- Pick a marker that we haven't used recently. It gets reset upon leaving combat
local function GetUnusedMarker()
    for i = 1, 8 do
        -- If group leader, start at top
        local index = i
        if (not IsUnitGroupLeader("player")) then
            -- If not, start at 5. This hopefully makes it so they don't overlap
            index = i + 4
        end
        if (index > 8) then
            index = index - 8
        end

        local marker = availableMarkers[index]
        if (not usedMarkers[marker]) then
            return marker
        end
    end

    -- If it hits the end without finding one, then uhh idk, just start over
    usedMarkers = {}
    return IsUnitGroupLeader("player") and availableMarkers[1] or availableMarkers[5]
end

local NEGATE_CASTERS = {
    ["silver rose stormcaster"] = true,
    ["dro-m'athra conduit"] = true,
    ["dremora conduit"] = true,
    -- de
    ["silberrosen-sturmwirker"] = true,
    ["silberrosen-sturmwirkerin"] = true,
    ["dro-m'athra-medium"] = true,
    ["dremora-medium"] = true,
    -- es
    ["lanzador de tormentas de la rosa plateada"] = true,
    ["lanzadora de tormentas de la rosa plateada"] = true,
    ["conductor dro-m'athra"] = true,
    ["conductora dro-m'athra"] = true,
    ["dremora conductor"] = true,
    ["dremora conductora"] = true,
    -- fr
    ["lance-tempête de la rose d'argent"] = true,
    ["canalisateur dro-m'athra"] = true,
    ["conduit drémora"] = true,
    -- jp
    ["銀の薔薇のストームキャスター"] = true,
    ["ドロ・マスラの伝送者"] = true,
    ["ドレモラ・コンデュイット"] = true,
    -- ru
    ["призыватель бури серебряной розы"] = true,
    ["призывательница бури серебряной розы"] = true,
    ["проводник дро-м’атра"] = true,
    ["дремора-проводник"] = true,
    -- zh
    ["银玫瑰风暴法师"] = true,
    ["堕落虎人导能者"] = true,
    ["魔人导能法师"] = true,
}

-- When reticle changes...
local function OnReticleChanged()
    -- ... check if it's valid
    if (not DoesUnitExist("reticleover")
        or IsUnitDead("reticleover")
        or GetUnitReaction("reticleover") ~= UNIT_REACTION_HOSTILE
        or GetUnitTargetMarkerType("reticleover") ~= TARGET_MARKER_TYPE_NONE) then
        return
    end

    -- I THINK only Fabled are HARD difficulty, i.e. 2 square thingies. Bosses are DEADLY, trash is EASY besides some NORMAL like lurchers
    if (GetUnitDifficulty("reticleover") == MONSTER_DIFFICULTY_HARD) then
        -- Fabled
        -- Conduits on Taupezu Azzida are also HARD, but that's ok I think. I could do a mapId check but meh
        if (not Crutch.savedOptions.endlessArchive.markFabled) then
            return
        end
    elseif (NEGATE_CASTERS[string.lower(zo_strformat("<<1>>", GetUnitName("reticleover")))]) then
        -- Negate caster
        if (not Crutch.savedOptions.endlessArchive.markNegate) then
            return
        end
    else
        -- Anything else
        return
    end

    -- If so, find an unused marker
    local marker = GetUnusedMarker()

    -- And assign it to the reticle
    usedMarkers[marker] = true
    AssignTargetMarkerToReticleTarget(marker)
    Crutch.dbgSpam(string.format("Assigned %s to %s", marker, GetUnitName("reticleover")))
end

-- Reset used markers when exiting combat
local function OnCombatStateChanged(_, inCombat)
    if (not inCombat) then
        usedMarkers = {}
        Crutch.dbgSpam("Cleared usedMarkers")
        Crutch.majorCowardiceUnitIds = {}
        Crutch.minorCowardiceUnitIds = {}
    end
end


---------------------------------------------------------------------
-- Icon for Elixir of Diminishing
---------------------------------------------------------------------
local function OnElixir(_, _, _, _, _, _, _, _, targetName, _, _, _, _, _, _, targetUnitId)
    local unitTag = Crutch.groupIdToTag[targetUnitId]

    if (not unitTag) then
        Crutch.dbgOther(zo_strformat("|cFF0000Couldn't find unit tag for <<1>> ID <<2>>", targetName, targetUnitId))
        return
    end

    -- Put an icon on the ground (get the position after the actual cast, 500ms)
    Crutch.dbgSpam(zo_strformat("Elixir on <<1>> (<<2>>)", unitTag, targetName))
    local _, x, y, z = GetUnitRawWorldPosition(unitTag)
    local key = Crutch.Drawing.CreatePlacedIcon("/esoui/art/inventory/inventory_consumables_tabicon_active.dds", x, y + 50, z, 100, {1, 0, 1})
    zo_callLater(function() Crutch.Drawing.RemovePlacedIcon(key) end, 16300)
end


---------------------------------------------------------------------
-- Puzzle cheating
---------------------------------------------------------------------
local puzzleSolutions = {
    [203317] = "3 1 4 6 5 2 -- left",
    [203319] = "3 1 4 6 5 2 -- left",
    [203321] = "3 1 4 6 5 2 -- left",
    [203323] = "3 1 4 6 5 2 -- left",
    [203325] = "3 1 4 6 5 2 -- left",
    [203327] = "3 1 4 6 5 2 -- left",

    [210720] = "1 6 2 4 5 3 -- right",
    [210722] = "1 6 2 4 5 3 -- right",
    [210724] = "1 6 2 4 5 3 -- right",
    [210726] = "1 6 2 4 5 3 -- right",
    [210728] = "1 6 2 4 5 3 -- right",
    [210730] = "1 6 2 4 5 3 -- right",

    [210778] = "5 1 4 2 3 6",
    [210780] = "5 1 4 2 3 6",
    [210782] = "5 1 4 2 3 6",
    [210784] = "5 1 4 2 3 6",
    [210786] = "5 1 4 2 3 6",
    [210788] = "5 1 4 2 3 6",

    [210739] = "2 5 1 4 3",
    [210741] = "2 5 1 4 3",
    [210743] = "2 5 1 4 3",
    [210745] = "2 5 1 4 3",
    [210747] = "2 5 1 4 3",
    [210749] = "2 5 1 4 3",

    [192440] = "5 3 4 1 2 6 -- right, right",
    [197209] = "5 3 4 1 2 6 -- right, right",
    [197216] = "5 3 4 1 2 6 -- right, right",
    [197219] = "5 3 4 1 2 6 -- right, right",
    [197222] = "5 3 4 1 2 6 -- right, right",
    [197226] = "5 3 4 1 2 6 -- right, right",

    [210759] = "5 2 6 4 3 1 -- left, right",
    [210761] = "5 2 6 4 3 1 -- left, right",
    [210763] = "5 2 6 4 3 1 -- left, right",
    [210765] = "5 2 6 4 3 1 -- left, right",
    [210767] = "5 2 6 4 3 1 -- left, right",
    [210769] = "5 2 6 4 3 1 -- left, right",

    [210798] = "1 5 4 2 3 6 -- left",
    [210800] = "1 5 4 2 3 6 -- left",
    [210802] = "1 5 4 2 3 6 -- left",
    [210804] = "1 5 4 2 3 6 -- left",
    [210806] = "1 5 4 2 3 6 -- left",
    [210808] = "1 5 4 2 3 6 -- left",

    [210702] = "3 5 1 4 2 6 -- left",
    [210704] = "3 5 1 4 2 6 -- left",
    [210706] = "3 5 1 4 2 6 -- left",
    [210708] = "3 5 1 4 2 6 -- left",
    [210710] = "3 5 1 4 2 6 -- left",
    [210712] = "3 5 1 4 2 6 -- left",
}

local function OnPuzzleSolution(_, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, abilityId)
    if (puzzleSolutions[abilityId]) then
        Crutch.msg(puzzleSolutions[abilityId])
        Crutch.UnregisterForCombatEvent("Puzzle")
    end
end


---------------------------------------------------------------------
-- Boogers interrupt/die
---------------------------------------------------------------------
local SEEKING_SPHERES_ID = 192517
local function OnSeekingSpheresFaded()
    if (Crutch.useCoreV2) then
        Crutch.Core.InterruptAbility(SEEKING_SPHERES_ID, true)
    else
        Crutch.InterruptAbility(SEEKING_SPHERES_ID)
    end
end


---------------------------------------------------------------------
-- Chat Messages
---------------------------------------------------------------------
-- * EVENT_ENDLESS_DUNGEON_BUFF_STACK_COUNT_UPDATED (*[EndlessDungeonBuffType|#EndlessDungeonBuffType]* _buffType_, *integer* _abilityId_, *integer* _stackCount_)
local function OnBuffUpdated(_, buffType, abilityId, stackCount)
    if (stackCount == 0) then return end
    local type = (buffType == ENDLESS_DUNGEON_BUFF_TYPE_VERSE) and "verse" or ((buffType == ENDLESS_DUNGEON_BUFF_TYPE_VISION) and "vision" or "???")
    Crutch.msg(zo_strformat("Obtained <<1>>: |t100%:100%:<<2>>|t|r |cFFFFFF<<C:3>>|r |cAAAAAAx<<4>> (<<5>>)", type, GetAbilityIcon(abilityId), GetAbilityName(abilityId), stackCount, abilityId))
end


---------------------------------------------------------------------
-- Marauder encountered
---------------------------------------------------------------------
local MARAUDER_PANEL_INDEX = 5
local function UpdateMarauderPanel()
    local lastMarauder = Crutch.savedOptions.endlessArchive.lastMarauder
    if (not lastMarauder) then
        Crutch.InfoPanel.RemoveLine(MARAUDER_PANEL_INDEX)
    else
        local currentArc = GetEndlessDungeonCounterValue(ENDLESS_DUNGEON_COUNTER_TYPE_ARC)
        local color = "3bdb5e"
        if (currentArc > lastMarauder[1]) then
            color = "d63a3a"
        end
        Crutch.InfoPanel.SetLine(MARAUDER_PANEL_INDEX, string.format("|c%sLast Marauder: %d-%d-%d", color, lastMarauder[1], lastMarauder[2], lastMarauder[3]), 0.7)
    end
end

local function OnBossChanged()
    if (not DoesUnitExist("boss1")) then return end
    local stage = GetEndlessDungeonCounterValue(ENDLESS_DUNGEON_COUNTER_TYPE_STAGE)
    if (stage == 1 or stage == 2) then
        local arc = GetEndlessDungeonCounterValue(ENDLESS_DUNGEON_COUNTER_TYPE_ARC)
        local cycle = GetEndlessDungeonCounterValue(ENDLESS_DUNGEON_COUNTER_TYPE_CYCLE)
        Crutch.msg(zo_strformat("Encountered |cFF00FF<<C:1>>|r |cAAAAAAat <<2>>-<<3>>-<<4>>", GetUnitName("boss1"), arc, cycle, stage))
        Crutch.savedOptions.endlessArchive.lastMarauder = {arc, cycle, stage}
        UpdateMarauderPanel()
    end
end

local function ResetLastMarauder()
    Crutch.savedOptions.endlessArchive.lastMarauder = nil
    UpdateMarauderPanel()
end


---------------------------------------------------------------------
-- Register/Unregister
---------------------------------------------------------------------
function Crutch.RegisterEndlessArchive()
    usedMarkers = {}

    EVENT_MANAGER:RegisterForEvent(Crutch.name .. "EACombatState", EVENT_PLAYER_COMBAT_STATE, OnCombatStateChanged)

    Crutch.RegisterForEffectChanged("IAMajorCowardice", OnMajorCowardice, 147643)
    Crutch.RegisterForEffectChanged("IAMinorCowardice", OnMinorCowardice, 79867)

    if (Crutch.savedOptions.endlessArchive.markFabled or Crutch.savedOptions.endlessArchive.markNegate) then
        EVENT_MANAGER:RegisterForEvent(Crutch.name .. "EAReticle", EVENT_RETICLE_TARGET_CHANGED, OnReticleChanged)
    end

    if (Crutch.savedOptions.endlessArchive.potionIcon) then
        Crutch.RegisterForCombatEvent("IAElixir", OnElixir, ACTION_RESULT_EFFECT_GAINED, 221794)
    end

    if (Crutch.savedOptions.endlessArchive.printPuzzleSolution) then
        Crutch.RegisterForCombatEvent("Puzzle", OnPuzzleSolution, ACTION_RESULT_EFFECT_GAINED_DURATION)
    end

    if (Crutch.savedOptions.endlessArchive.printBuffs) then
        EVENT_MANAGER:RegisterForEvent("CrutchIABuffUpdated", EVENT_ENDLESS_DUNGEON_BUFF_STACK_COUNT_UPDATED, OnBuffUpdated)
    end

    if (Crutch.savedOptions.experimental) then
        Crutch.RegisterBossChangedListener("CrutchIABossCreated", OnBossChanged)
        EVENT_MANAGER:RegisterForEvent("CrutchIAStarted", EVENT_ENDLESS_DUNGEON_STARTED, ResetLastMarauder)
        EVENT_MANAGER:RegisterForEvent("CrutchIAEnded", EVENT_ENDLESS_DUNGEON_COMPLETED, ResetLastMarauder)
        UpdateMarauderPanel()
    end

    if (Crutch.savedOptions.endlessArchive.showMeteorRadial) then
        Crutch.RegisterForCombatEvent("IAMeteorScaling", OnScalingGained, ACTION_RESULT_EFFECT_GAINED, SCALING_ID)
        Crutch.RegisterForCombatEvent("IAMeteorDied", OnMeteorDied, ACTION_RESULT_DIED) -- TODO: filter unit type?
    end

    -- Interrupt Seeking Spheres (Tho'at Shard)
    Crutch.RegisterForCombatEvent("SeekingSpheresFaded", OnSeekingSpheresFaded, ACTION_RESULT_EFFECT_FADED, SEEKING_SPHERES_ID)

    Crutch.dbgOther("|c88FFFF[CT]|r Registered Endless Archive")
end

function Crutch.UnregisterEndlessArchive()
    EVENT_MANAGER:UnregisterForEvent(Crutch.name .. "EACombatState", EVENT_PLAYER_COMBAT_STATE)
    Crutch.UnregisterForEffectChanged("IAMajorCowardice")
    Crutch.UnregisterForEffectChanged("IAMinorCowardice")
    EVENT_MANAGER:UnregisterForEvent(Crutch.name .. "EAReticle", EVENT_RETICLE_TARGET_CHANGED)
    Crutch.UnregisterForCombatEvent("IAElixir")
    Crutch.UnregisterForCombatEvent("Puzzle")
    Crutch.UnregisterForCombatEvent("SeekingSpheresFaded")
    EVENT_MANAGER:UnregisterForEvent("CrutchIABuffUpdated", EVENT_ENDLESS_DUNGEON_BUFF_STACK_COUNT_UPDATED)
    EVENT_MANAGER:UnregisterForEvent("CrutchIABossCreated", EVENT_UNIT_CREATED)
    EVENT_MANAGER:UnregisterForEvent("CrutchIAStarted", EVENT_ENDLESS_DUNGEON_STARTED)
    EVENT_MANAGER:UnregisterForEvent("CrutchIAEnded", EVENT_ENDLESS_DUNGEON_COMPLETED)
    Crutch.UnregisterForCombatEvent("IAMeteorScaling")
    Crutch.UnregisterForCombatEvent("IAMeteorDied")

    Crutch.InfoPanel.RemoveLine(MARAUDER_PANEL_INDEX)

    Crutch.dbgOther("|c88FFFF[CT]|r Unregistered Endless Archive")
end
