local Crutch = CrutchAlerts

local ADD_ICON_SETTINGS = false

local DIVIDER = {
    type = LibHarvensAddonSettings.ST_LABEL,
    label = string.format("|c%s%s|r", ZO_NORMAL_TEXT:ToHex(), string.rep("_", 16)),
}

function Crutch.CreateConsoleContentSettingsMenu()
    local settings = LibHarvensAddonSettings:AddAddon("CrutchAlerts - Trials / Arenas / Dungeons", {
        allowDefaults = true,
        allowRefresh = true,
        defaultsFunction = function()
            Crutch.UnlockUI(true)
        end,
    })

    if (not settings) then
        d("|cFF0000CrutchAlerts - unable to create settings?!|r")
        return
    end

    ---------------------------------------------------------------------
    -- trials
    settings:AddSettings({
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = string.format("|c%s%s|r", ZO_NORMAL_TEXT:ToHex(), string.rep("_", 15)),
            subMenu = false,
        },
        {
            type = LibHarvensAddonSettings.ST_LABEL,
            label = "Trials",
        },
    })

    settings:AddSettings({
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Asylum Sanctorium",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Play sound for cone on self",
            tooltip = "Play a ding sound when Llothis' Defiling Dye Blast targets you",
            default = true,
            getFunction = function() return Crutch.savedOptions.asylumsanctorium.dingSelfCone end,
            setFunction = function(value)
                Crutch.savedOptions.asylumsanctorium.dingSelfCone = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Play sound for cone on others",
            tooltip = "Play a ding sound when Llothis' Defiling Dye Blast targets other players",
            default = false,
            getFunction = function() return Crutch.savedOptions.asylumsanctorium.dingOthersCone end,
            setFunction = function(value)
                Crutch.savedOptions.asylumsanctorium.dingOthersCone = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show minis' health bars",
            tooltip = "Shows Felms' and Llothis' health using the vertical boss health bars",
            default = true,
            getFunction = function() return Crutch.savedOptions.asylumsanctorium.showMinisHp end,
            setFunction = function(value)
                Crutch.savedOptions.asylumsanctorium.showMinisHp = value
                Crutch.OnPlayerActivated()
            end,
            disable = function() return not Crutch.savedOptions.bossHealthBar.enabled end,
        },
        DIVIDER,
        {
            type = LibHarvensAddonSettings.ST_LABEL,
            label = "Info Panel",
        },
    })

    local AS_MINI_PANEL_SETTINGS = {
        {
            name = "Show Llothis name and enrage / respawn",
            tooltip = "Shows a header line for time until Llothis enrages or when he will respawn",
            setting = "showLlothisHeader",
        },
        {
            name = "Show Llothis bolts timer",
            tooltip = "Shows a line for time until Llothis can cast Soul Stained Corruption (the damage it does is Oppressive Bolts)",
            setting = "showLlothisBolts",
        },
        {
            name = "Show Llothis cone timer",
            tooltip = "Shows a line for time until Llothis can cast Defiling Dye Blast",
            setting = "showLlothisCone",
        },
        {
            name = "Show Llothis teleport timer",
            tooltip = "Shows a line for time until Llothis can cast Pernicious Transmission, which is his teleport and fart puddle (Noxious Gas)",
            setting = "showLlothisTeleport",
        },
        {
            name = "Show Felms name and enrage / respawn",
            tooltip = "Shows a header line for time until Felms enrages or when he will respawn",
            setting = "showFelmsHeader",
        },
        {
            name = "Show Felms teleport timer",
            tooltip = "Shows a line for time until Felms can cast Teleport Strike",
            setting = "showFelmsTeleport",
        },
    }

    for _, data in ipairs(AS_MINI_PANEL_SETTINGS) do
        settings:AddSetting({
            type = LibHarvensAddonSettings.ST_DROPDOWN,
            label = data.name,
            tooltip = data.tooltip,
            getFunction = function()
                return Crutch.ConvertRoleValueToConsoleString(Crutch.savedOptions.asylumsanctorium.panel[data.setting])
            end,
            setFunction = function(combobox, name, item)
                Crutch.savedOptions.asylumsanctorium.panel[data.setting] = item.data
            end,
            default = "All roles",
            items = {
                {name = "Off", data = 0},
                {name = "DPS", data = 1},
                {name = "Healer", data = 2},
                {name = "Healer + DPS", data = 3},
                {name = "Tank", data = 4},
                {name = "Tank + DPS", data = 5},
                {name = "Tank + Healer", data = 6},
                {name = "All roles", data = 7},
            },
        })
    end

    settings:AddSettings(Crutch.GetProminentSettingsConsole(1051, Crutch.GetEffectSettingsConsole(1051, {
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Cloudrest",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show spears indicator",
            tooltip = "Show an indicator for how many spears are revealed, sent, and orbs dunked",
            default = true,
            getFunction = function() return Crutch.savedOptions.cloudrest.showSpears end,
            setFunction = function(value)
                Crutch.savedOptions.cloudrest.showSpears = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Spears indicator position X",
            tooltip = "The horizontal position of the spears indicator",
            min = - GuiRoot:GetWidth() / 2,
            max = GuiRoot:GetWidth() / 2,
            step = GuiRoot:GetWidth() / 64,
            default = Crutch.defaultOptions.spearsDisplay.x,
            getFunction = function() return Crutch.savedOptions.spearsDisplay.x end,
            setFunction = function(value)
                Crutch.savedOptions.spearsDisplay.x = value
                CrutchAlertsCloudrest:ClearAnchors()
                CrutchAlertsCloudrest:SetAnchor(CENTER, GuiRoot, CENTER, Crutch.savedOptions.spearsDisplay.x, Crutch.savedOptions.spearsDisplay.y)
                Crutch.UnlockUI(true)
            end,
            disable = function() return not Crutch.savedOptions.cloudrest.showSpears end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Spears indicator position Y",
            tooltip = "The vertical position of the spears indicator",
            min = - GuiRoot:GetHeight() / 2,
            max = GuiRoot:GetHeight() / 2,
            step = GuiRoot:GetHeight() / 64,
            default = Crutch.defaultOptions.spearsDisplay.y,
            getFunction = function() return Crutch.savedOptions.spearsDisplay.y end,
            setFunction = function(value)
                Crutch.savedOptions.spearsDisplay.y = value
                CrutchAlertsCloudrest:ClearAnchors()
                CrutchAlertsCloudrest:SetAnchor(CENTER, GuiRoot, CENTER, Crutch.savedOptions.spearsDisplay.x, Crutch.savedOptions.spearsDisplay.y)
                Crutch.UnlockUI(true)
            end,
            disable = function() return not Crutch.savedOptions.cloudrest.showSpears end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Play spears sound",
            tooltip = "Plays the champion point committed sound when a spear is revealed",
            default = true,
            getFunction = function() return Crutch.savedOptions.cloudrest.spearsSound end,
            setFunction = function(value)
                Crutch.savedOptions.cloudrest.spearsSound = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Voltaic Current timer",
            tooltip = "Plays sounds and shows the time until you will receive Voltaic Overload, so you should swap to your less important bar during this time",
            default = true,
            getFunction = function() return Crutch.savedOptions.cloudrest.showVoltaicAlert end,
            setFunction = function(value)
                Crutch.savedOptions.cloudrest.showVoltaicAlert = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Hoarfrost timer",
            tooltip = "Shows a timer for when you can drop Hoarfrost, and a timer after that for when Overwhelming Hoarfrost would kill you (on veteran)",
            default = true,
            getFunction = function() return Crutch.savedOptions.cloudrest.showFrostAlert end,
            setFunction = function(value)
                Crutch.savedOptions.cloudrest.showFrostAlert = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Hoarfrost icon",
            tooltip = "Shows icons above players who currently have Hoarfrost",
            default = false,
            getFunction = function() return Crutch.savedOptions.cloudrest.showFrostIcons end,
            setFunction = function(value)
                Crutch.savedOptions.cloudrest.showFrostIcons = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show flare sides",
            tooltip = "On Z'Maja during execute with +Siroria, show which side each of the two people with Roaring Flares can go to",
            default = true,
            getFunction = function() return Crutch.savedOptions.cloudrest.showFlaresSides end,
            setFunction = function(value)
                Crutch.savedOptions.cloudrest.showFlaresSides = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show flare icon",
            tooltip = "Shows icons above players who are targeted by Roaring Flare",
            default = true,
            getFunction = function() return Crutch.savedOptions.cloudrest.showFlareIcon end,
            setFunction = function(value)
                Crutch.savedOptions.cloudrest.showFlareIcon = value
                Crutch.OnPlayerActivated()
            end,
        },
        DIVIDER,
        {
            type = LibHarvensAddonSettings.ST_LABEL,
            label = "Info Panel",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show portal timer",
            tooltip = "Shows in the info panel a countdown until the next portal, and a timer for portal wipe",
            default = true,
            getFunction = function() return Crutch.savedOptions.cloudrest.infoPanel.showPortal end,
            setFunction = function(value)
                Crutch.savedOptions.cloudrest.infoPanel.showPortal = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Malicious Sphere tracker",
            tooltip = "Shows in the info panel a countdown until the next Malicious Spheres (orbs, grapes, whatever) will be summoned, a timer for when they will charge, and a visual for how many have been killed or collided",
            default = true,
            getFunction = function() return Crutch.savedOptions.cloudrest.infoPanel.showGrapes end,
            setFunction = function(value)
                Crutch.savedOptions.cloudrest.infoPanel.showGrapes = value
                Crutch.OnPlayerActivated()
            end,
        },
    })))

    settings:AddSetting({
        type = LibHarvensAddonSettings.ST_CHECKBOX,
        label = "Alert drop Hoarfrost",
        tooltip = "Displays a prominent alert and ding sound when you can drop Hoarfrost",
        default = true,
        getFunction = function() return Crutch.savedOptions.cloudrest.dropFrostProminent end,
        setFunction = function(value)
            Crutch.savedOptions.cloudrest.dropFrostProminent = value
        end,
    })

    settings:AddSettings(Crutch.GetProminentSettingsConsole(1344, {
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Dreadsail Reef",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show brand sorting / stacking",
            tooltip = "When you get Firebrand or Frostbrand, shows your suggested stack partner and an icon for your stack spot. Idea credit to Qcell's Dreadsail Reef Helper",
            default = true,
            getFunction = function() return Crutch.savedOptions.dreadsailreef.stackBrands end,
            setFunction = function(value)
                Crutch.savedOptions.dreadsailreef.stackBrands = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Alert Building Static stacks",
            tooltip = "Displays a prominent alert and ding sound if you reach too many Building Static (lightning) stacks",
            default = true,
            getFunction = function() return Crutch.savedOptions.dreadsailreef.alertStaticStacks end,
            setFunction = function(value)
                Crutch.savedOptions.dreadsailreef.alertStaticStacks = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Building Static stacks threshold",
            min = 4,
            max = 20,
            step = 1,
            default = 7,
            getFunction = function() return Crutch.savedOptions.dreadsailreef.staticThreshold end,
            setFunction = function(value)
                Crutch.savedOptions.dreadsailreef.staticThreshold = value
                Crutch.OnPlayerActivated()
            end,
            disable = function() return not Crutch.savedOptions.dreadsailreef.alertStaticStacks end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Alert Volatile Residue stacks",
            tooltip = "Displays a prominent alert and ding sound if you reach too many Volatile Residue (poison) stacks",
            default = true,
            getFunction = function() return Crutch.savedOptions.dreadsailreef.alertVolatileStacks end,
            setFunction = function(value)
                Crutch.savedOptions.dreadsailreef.alertVolatileStacks = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Volatile Residue stacks threshold",
            min = 4,
            max = 20,
            step = 1,
            default = 6,
            getFunction = function() return Crutch.savedOptions.dreadsailreef.volatileThreshold end,
            setFunction = function(value)
                Crutch.savedOptions.dreadsailreef.volatileThreshold = value
                Crutch.OnPlayerActivated()
            end,
            disable = function() return not Crutch.savedOptions.dreadsailreef.alertVolatileStacks end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Brewmaster elixirs",
            tooltip = "Displays icons on where the Dreadsail Brewmaster may have thrown Elixirs of Diminishing",
            default = true,
            getFunction = function() return Crutch.savedOptions.dreadsailreef.showElixirs end,
            setFunction = function(value)
                Crutch.savedOptions.dreadsailreef.showElixirs = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Arcing Cleave guidelines",
            tooltip = "Draws guidelines approximating where Taleria's Arcing Cleave will hit. I'm tired of seeing people stand behind tank!",
            default = false,
            getFunction = function() return Crutch.savedOptions.dreadsailreef.showArcingCleave end,
            setFunction = function(value)
                Crutch.savedOptions.dreadsailreef.showArcingCleave = value
                Crutch.TryEnablingTaleriaCleave()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Crashing Wave telegraphs",
            tooltip = "Draws big ugly rectangles approximating where Crashing Wave targeted on players (usually tanks) will hit, since the ones that follow players only have watery effects and are not highlighted by base-game telegraphs",
            default = false,
            getFunction = function() return Crutch.savedOptions.dreadsailreef.telegraphCrashingWave end,
            setFunction = function(value)
                Crutch.savedOptions.dreadsailreef.telegraphCrashingWave = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Play sound for Lure of the Sea",
            tooltip = "Plays a sound when an Enthralling Matron (siren) starts casting the charm on you",
            default = true,
            getFunction = function() return Crutch.savedOptions.dreadsailreef.lureSound end,
            setFunction = function(value)
                Crutch.savedOptions.dreadsailreef.lureSound = value
                Crutch.OnPlayerActivated()
            end,
        },
        DIVIDER,
        {
            type = LibHarvensAddonSettings.ST_LABEL,
            label = "Info Panel",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Maelstrom timer",
            tooltip = "Shows the approximate time until Taleria can cast Maelstrom",
            default = true,
            getFunction = function() return Crutch.savedOptions.dreadsailreef.infoPanel.showMaelstrom end,
            setFunction = function(value)
                Crutch.savedOptions.dreadsailreef.infoPanel.showMaelstrom = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Winter Storm timer",
            tooltip = "Shows the approximate time until Taleria can cast Winter Storm",
            default = true,
            getFunction = function() return Crutch.savedOptions.dreadsailreef.infoPanel.showWinterStorm end,
            setFunction = function(value)
                Crutch.savedOptions.dreadsailreef.infoPanel.showWinterStorm = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Summon Behemoth timer",
            tooltip = "Shows the approximate time until Taleria will summon a Behemoth",
            default = true,
            getFunction = function() return Crutch.savedOptions.dreadsailreef.infoPanel.showBehemothSpawn end,
            setFunction = function(value)
                Crutch.savedOptions.dreadsailreef.infoPanel.showBehemothSpawn = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Summon Siren timer",
            tooltip = "Shows the approximate time until Taleria will summon Enthralling Matrons",
            default = true,
            getFunction = function() return Crutch.savedOptions.dreadsailreef.infoPanel.showSirenSpawn end,
            setFunction = function(value)
                Crutch.savedOptions.dreadsailreef.infoPanel.showSirenSpawn = value
                Crutch.OnPlayerActivated()
            end,
        },
    }))

    settings:AddSettings(Crutch.GetProminentSettingsConsole(975, {
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Halls of Fabrication",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Shock Field for triplets",
            tooltip = "In the triplets fight, shows the approximate outline of Shock Field even when it's not active",
            default = true,
            getFunction = function() return Crutch.savedOptions.hallsoffabrication.showTripletsIcon end,
            setFunction = function(value)
                Crutch.savedOptions.hallsoffabrication.showTripletsIcon = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Assembly General icons",
            tooltip = "Shows icons in the world for execute positions",
            default = true,
            getFunction = function() return Crutch.savedOptions.hallsoffabrication.showAGIcons end,
            setFunction = function(value)
                Crutch.savedOptions.hallsoffabrication.showAGIcons = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Assembly General icons size",
            min = 20,
            max = 300,
            step = 10,
            default = 150,
            getFunction = function() return Crutch.savedOptions.hallsoffabrication.agIconsSize end,
            setFunction = function(value)
                Crutch.savedOptions.hallsoffabrication.agIconsSize = value
                Crutch.OnPlayerActivated()
            end,
            disable = function() return not Crutch.savedOptions.hallsoffabrication.showAGIcons end,
        },
    }))

    settings:AddSettings({
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Hel Ra Citadel",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show circles on Stone Form",
            tooltip = "On the Warrior hardmode, shows faint circles around players who have Stone Form. The circle approximates the area of the oneshot if the player synergizes to break out of it",
            default = true,
            getFunction = function() return Crutch.savedOptions.helracitadel.showStoneFormCircle end,
            setFunction = function(value)
                Crutch.savedOptions.helracitadel.showStoneFormCircle = value
                Crutch.OnPlayerActivated()
            end,
        },
    })

    settings:AddSettings(Crutch.GetProminentSettingsConsole(1196, {
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Kyne's Aegis",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Exploding Spear landing spot",
            tooltip = "On trash packs with Half-Giant Raiders, shows circles at the approximate locations where Exploding Spears will land (may vary due to latency)",
            default = true,
            getFunction = function() return Crutch.savedOptions.kynesaegis.showSpearIcon end,
            setFunction = function(value)
                Crutch.savedOptions.kynesaegis.showSpearIcon = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Blood Prison icon",
            tooltip = "Shows icon above player who is targeted by Blood Prison, slightly before the bubble even shows up",
            default = true,
            getFunction = function() return Crutch.savedOptions.kynesaegis.showPrisonIcon end,
            setFunction = function(value)
                Crutch.savedOptions.kynesaegis.showPrisonIcon = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Falgravn 2nd floor icons",
            tooltip = "In the Falgravn fight, shows 1~4 DPS in the world for stacks and tank spot suggestions",
            default = true,
            getFunction = function() return Crutch.savedOptions.kynesaegis.showFalgravnIcons end,
            setFunction = function(value)
                Crutch.savedOptions.kynesaegis.showFalgravnIcons = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Falgravn icons size",
            min = 20,
            max = 300,
            step = 10,
            default = 150,
            getFunction = function() return Crutch.savedOptions.kynesaegis.falgravnIconsSize end,
            setFunction = function(value)
                Crutch.savedOptions.kynesaegis.falgravnIconsSize = value
                Crutch.OnPlayerActivated()
            end,
            disable = function() return not Crutch.savedOptions.kynesaegis.showFalgravnIcons end,
        },
    }))

    settings:AddSettings(Crutch.GetProminentSettingsConsole(1478, Crutch.GetEffectSettingsConsole(1478, {
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Lucent Citadel",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Cavot Agnan spawn spot",
            tooltip = "Shows icon for where Cavot Agnan will spawn",
            default = true,
            getFunction = function() return Crutch.savedOptions.lucentcitadel.showCavotIcon end,
            setFunction = function(value)
                Crutch.savedOptions.lucentcitadel.showCavotIcon = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Cavot Agnan icon size",
            min = 20,
            max = 300,
            step = 10,
            default = 100,
            getFunction = function() return Crutch.savedOptions.lucentcitadel.cavotIconSize end,
            setFunction = function(value)
                Crutch.savedOptions.lucentcitadel.cavotIconSize = value
                Crutch.OnPlayerActivated()
            end,
            disable = function() return not Crutch.savedOptions.lucentcitadel.showCavotIcon end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Orphic Shattered Shard mirror icons",
            tooltip = "Shows icons for each mirror on the Orphic Shattered Shard fight",
            default = true,
            getFunction = function() return Crutch.savedOptions.lucentcitadel.showOrphicIcons end,
            setFunction = function(value)
                Crutch.savedOptions.lucentcitadel.showOrphicIcons = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Orphic numbered icons",
            tooltip = "Uses numbers 1~8 instead of cardinal directions N/SW/etc. for the mirror icons",
            default = false,
            getFunction = function() return Crutch.savedOptions.lucentcitadel.orphicIconsNumbers end,
            setFunction = function(value)
                Crutch.savedOptions.lucentcitadel.orphicIconsNumbers = value
                Crutch.OnPlayerActivated()
            end,
            disable = function() return not Crutch.savedOptions.lucentcitadel.showOrphicIcons end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Orphic icons size",
            min = 20,
            max = 300,
            step = 10,
            default = 150,
            getFunction = function() return Crutch.savedOptions.lucentcitadel.orphicIconSize end,
            setFunction = function(value)
                Crutch.savedOptions.lucentcitadel.orphicIconSize = value
                Crutch.OnPlayerActivated()
            end,
            disable = function() return not Crutch.savedOptions.lucentcitadel.showOrphicIcons end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Arcane Conveyance tether",
            tooltip = "Shows a line connecting group members who are about to (or have already received) the Arcane Conveyance tether from Dariel Lemonds",
            default = true,
            getFunction = function() return Crutch.savedOptions.lucentcitadel.showArcaneConveyance end,
            setFunction = function(value)
                Crutch.savedOptions.lucentcitadel.showArcaneConveyance = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_DROPDOWN,
            label = "Show Weakening Charge timer",
            tooltip = "Shows an \"alert\" timer for Weakening Charge. If set to \"Tank Only\" it will display only if your LFG role is tank",
            getFunction = function()
                local names = {
                    ["NEVER"] = "Never",
                    ["TANK"] = "Tank Only",
                    ["ALWAYS"] = "Always",
                }
                return names[Crutch.savedOptions.lucentcitadel.showWeakeningCharge]
            end,
            setFunction = function(combobox, name, item)
                Crutch.savedOptions.lucentcitadel.showWeakeningCharge = item.data
                Crutch.OnPlayerActivated()
            end,
            default = "Tank Only",
            items = {
                {
                    name = "Never",
                    data = "NEVER",
                },
                {
                    name = "Tank Only",
                    data = "TANK",
                },
                {
                    name = "Always",
                    data = "ALWAYS",
                },
            },
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Xoryn Tempest position icons",
            tooltip = "Shows icons for group member positions on the Xoryn fight for Tempest (and at the beginning of the trial, for practice purposes)",
            default = true,
            getFunction = function() return Crutch.savedOptions.lucentcitadel.showTempestIcons end,
            setFunction = function(value)
                Crutch.savedOptions.lucentcitadel.showTempestIcons = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Tempest icons size",
            min = 20,
            max = 300,
            step = 10,
            default = 150,
            getFunction = function() return Crutch.savedOptions.lucentcitadel.tempestIconsSize end,
            setFunction = function(value)
                Crutch.savedOptions.lucentcitadel.tempestIconsSize = value
                Crutch.OnPlayerActivated()
            end,
            disable = function() return not Crutch.savedOptions.lucentcitadel.showTempestIcons end,
        },
        DIVIDER,
        {
            type = LibHarvensAddonSettings.ST_LABEL,
            label = "Info Panel",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Fate Sealer timer",
            tooltip = "Shows a timer in the info panel for when Fate Sealer may next occur",
            default = false,
            getFunction = function() return Crutch.savedOptions.lucentcitadel.infoPanel.showFateSealer end,
            setFunction = function(value)
                Crutch.savedOptions.lucentcitadel.infoPanel.showFateSealer = value
                Crutch.OnPlayerActivated()
            end,
        },
    })))

    settings:AddSettings(Crutch.GetProminentSettingsConsole(725, Crutch.GetEffectSettingsConsole(725, {
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Maw of Lorkhaj",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Zhaj'hassa cleanse pad cooldowns",
            tooltip = "In the Zhaj'hassa fight, shows tiles with cooldown timers for 25 seconds (veteran)",
            default = true,
            getFunction = function() return Crutch.savedOptions.mawoflorkhaj.showPads end,
            setFunction = function(value)
                Crutch.savedOptions.mawoflorkhaj.showPads = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Cleanse pads position X",
            tooltip = "The horizontal position of the cleanse pads indicator",
            min = - GuiRoot:GetWidth() / 2,
            max = GuiRoot:GetWidth() / 2,
            step = GuiRoot:GetWidth() / 64,
            default = Crutch.defaultOptions.cursePadsDisplay.x,
            getFunction = function() return Crutch.savedOptions.cursePadsDisplay.x end,
            setFunction = function(value)
                Crutch.savedOptions.cursePadsDisplay.x = value
                CrutchAlertsMawOfLorkhaj:ClearAnchors()
                CrutchAlertsMawOfLorkhaj:SetAnchor(CENTER, GuiRoot, CENTER, Crutch.savedOptions.cursePadsDisplay.x, Crutch.savedOptions.cursePadsDisplay.y)
                Crutch.UnlockUI(true)
            end,
            disable = function() return not Crutch.savedOptions.mawoflorkhaj.showPads end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Cleanse pads position Y",
            tooltip = "The vertical position of the cleanse pads indicator",
            min = - GuiRoot:GetHeight() / 2,
            max = GuiRoot:GetHeight() / 2,
            step = GuiRoot:GetHeight() / 64,
            default = Crutch.defaultOptions.cursePadsDisplay.y,
            getFunction = function() return Crutch.savedOptions.cursePadsDisplay.y end,
            setFunction = function(value)
                Crutch.savedOptions.cursePadsDisplay.y = value
                CrutchAlertsMawOfLorkhaj:ClearAnchors()
                CrutchAlertsMawOfLorkhaj:SetAnchor(CENTER, GuiRoot, CENTER, Crutch.savedOptions.cursePadsDisplay.x, Crutch.savedOptions.cursePadsDisplay.y)
                Crutch.UnlockUI(true)
            end,
            disable = function() return not Crutch.savedOptions.mawoflorkhaj.showPads end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Twins Aspect icons",
            tooltip = "In the Vashai + S'kinrai fight, shows icons above players' heads with their Shadow or Lunar Aspect",
            default = true,
            getFunction = function() return Crutch.savedOptions.mawoflorkhaj.showTwinsIcons end,
            setFunction = function(value)
                Crutch.savedOptions.mawoflorkhaj.showTwinsIcons = value
            end,
        },
    })))

    settings:AddSetting({
        type = LibHarvensAddonSettings.ST_CHECKBOX,
        label = "Show Twins color swap",
        tooltip = "In the twins fight, shows a prominent alert when you receive Shadow/Lunar Conversion",
        default = true,
        getFunction = function() return Crutch.savedOptions.mawoflorkhaj.prominentColorSwap end,
        setFunction = function(value)
            Crutch.savedOptions.mawoflorkhaj.prominentColorSwap = value
        end,
    })

    settings:AddSettings(Crutch.GetEffectSettingsConsole(1565, {
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Opulent Ordeal",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Affinity icons",
            tooltip = "Shows icons above players' heads with their respective Affinity debuffs",
            default = true,
            getFunction = function() return Crutch.savedOptions.opulentordeal.showAffinityIcons end,
            setFunction = function(value)
                Crutch.savedOptions.opulentordeal.showAffinityIcons = value
                Crutch.OnPlayerActivated()
            end,
        },
        DIVIDER,
        {
            type = LibHarvensAddonSettings.ST_LABEL,
            label = "Info Panel",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Essence timer",
            tooltip = "Shows which Essence is being run and the time until wipe",
            default = true,
            getFunction = function() return Crutch.savedOptions.opulentordeal.showEssence end,
            setFunction = function(value)
                Crutch.savedOptions.opulentordeal.showEssence = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Essence announcement text",
            tooltip = "Writes the announcement text, e.g. \"Web Eater Essence Appeared in the Eclipse,\" in the info panel. Note: other add-ons that interfere with center-screen announcements may conflict with this",
            default = true,
            getFunction = function() return Crutch.savedOptions.opulentordeal.showFullText end,
            setFunction = function(value)
                Crutch.savedOptions.opulentordeal.showFullText = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Turn-brain-off mode",
            tooltip = "Shows the order of the areas the Essence must be relayed through, and the direction of the run. Note: other add-ons that interfere with center-screen announcements may conflict with this",
            default = true,
            getFunction = function() return Crutch.savedOptions.opulentordeal.showBrainless end,
            setFunction = function(value)
                Crutch.savedOptions.opulentordeal.showBrainless = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Bombs timer",
            tooltip = "In the post-relay phase, shows approximate time until the next Bombs can occur",
            default = true,
            getFunction = function() return Crutch.savedOptions.opulentordeal.showBombs end,
            setFunction = function(value)
                Crutch.savedOptions.opulentordeal.showBombs = value
                Crutch.OnPlayerActivated()
            end,
        },
    }))

    settings:AddSettings(Crutch.GetProminentSettingsConsole(1548, {
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Ossein Cage",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show group-wide Caustic Carrion",
            tooltip = "Shows a progress bar for the group member with the highest number (and tick progress) of Caustic Carrion stacks. Changes color based on number of stacks, with a lower threshold on Jynorah + Skorkhif at 5 stacks for red",
            default = true,
            getFunction = function() return Crutch.savedOptions.osseincage.showCarrion end,
            setFunction = function(value)
                Crutch.savedOptions.osseincage.showCarrion = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Carrion position X",
            tooltip = "The horizontal position of the Carrion progress bar",
            min = - GuiRoot:GetWidth() / 2,
            max = GuiRoot:GetWidth() / 2,
            step = GuiRoot:GetWidth() / 64,
            default = Crutch.defaultOptions.carrionDisplay.x,
            getFunction = function() return Crutch.savedOptions.carrionDisplay.x end,
            setFunction = function(value)
                Crutch.savedOptions.carrionDisplay.x = value
                CrutchAlertsCausticCarrion:ClearAnchors()
                CrutchAlertsCausticCarrion:SetAnchor(TOPLEFT, GuiRoot, CENTER, Crutch.savedOptions.carrionDisplay.x, Crutch.savedOptions.carrionDisplay.y)
                Crutch.UnlockUI(true)
            end,
            disable = function() return not Crutch.savedOptions.osseincage.showCarrion end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Carrion position Y",
            tooltip = "The vertical position of the Carrion progress bar",
            min = - GuiRoot:GetHeight() / 2,
            max = GuiRoot:GetHeight() / 2,
            step = GuiRoot:GetHeight() / 64,
            default = Crutch.defaultOptions.carrionDisplay.y,
            getFunction = function() return Crutch.savedOptions.carrionDisplay.y end,
            setFunction = function(value)
                Crutch.savedOptions.carrionDisplay.y = value
                CrutchAlertsCausticCarrion:ClearAnchors()
                CrutchAlertsCausticCarrion:SetAnchor(TOPLEFT, GuiRoot, CENTER, Crutch.savedOptions.carrionDisplay.x, Crutch.savedOptions.carrionDisplay.y)
                Crutch.UnlockUI(true)
            end,
            disable = function() return not Crutch.savedOptions.osseincage.showCarrion end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Immolating Sphere circle",
            tooltip = "Draws circles on the ground following players who are targeted by Immolating Sphere",
            default = true,
            getFunction = function() return Crutch.savedOptions.osseincage.showImmolating end,
            setFunction = function(value)
                Crutch.savedOptions.osseincage.showImmolating = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show titans' health bars",
            tooltip = "Shows Blazeforged Valneer's and Sparkstorm Myrinax's health using the vertical boss health bars",
            default = true,
            getFunction = function() return Crutch.savedOptions.osseincage.showTitansHp end,
            setFunction = function(value)
                Crutch.savedOptions.osseincage.showTitansHp = value
                Crutch.OnPlayerActivated()
            end,
            disable = function() return not Crutch.savedOptions.bossHealthBar.enabled end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show curse positioning icons",
            tooltip = "In the Jynorah + Skorkhif fight, shows icons in the world for close positioning",
            default = true,
            getFunction = function() return Crutch.savedOptions.osseincage.showTwinsIcons end,
            setFunction = function(value)
                Crutch.savedOptions.osseincage.showTwinsIcons = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show middle icons",
            tooltip = "Additionally shows a set of icons for positioning in the middle of the arena",
            default = Crutch.defaultOptions.osseincage.useMiddleIcons,
            getFunction = function() return Crutch.savedOptions.osseincage.useMiddleIcons end,
            setFunction = function(value)
                Crutch.savedOptions.osseincage.useMiddleIcons = value
                Crutch.OnPlayerActivated()
            end,
            disable = function() return not Crutch.savedOptions.osseincage.showTwinsIcons end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Curse positioning icons size",
            min = 20,
            max = 300,
            step = 10,
            default = 100,
            getFunction = function() return Crutch.savedOptions.osseincage.twinsIconsSize end,
            setFunction = function(value)
                Crutch.savedOptions.osseincage.twinsIconsSize = value
                Crutch.OnPlayerActivated()
            end,
            disable = function() return not Crutch.savedOptions.osseincage.showTwinsIcons end,
        },
        {
            type = LibHarvensAddonSettings.ST_DROPDOWN,
            label = "Show Enfeeblement debuffs",
            tooltip = "Shows icons on players afflicted by Sparking Enfeeblement, Blazing Enfeeblement, or both",
            getFunction = function()
                local names = {
                    ["NEVER"] = "Never",
                    ["HM"] = "Hardmode only",
                    ["VET"] = "Veteran + Hardmode",
                    ["ALWAYS"] = "Always",
                }
                return names[Crutch.savedOptions.osseincage.showEnfeeblementIcons]
            end,
            setFunction = function(combobox, name, item)
                Crutch.savedOptions.osseincage.showEnfeeblementIcons = item.data
                Crutch.OnPlayerActivated()
            end,
            default = "Hardmode only",
            items = {
                {
                    name = "Never",
                    data = "NEVER",
                },
                {
                    name = "Hardmode only",
                    data = "HM",
                },
                {
                    name = "Veteran + Hardmode",
                    data = "VET",
                },
                {
                    name = "Always",
                    data = "ALWAYS",
                },
            },
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Print titan damage on HM",
            tooltip = "On hardmode, prints to chat when you damage a titan, which would proc Reflective Scales",
            default = true,
            getFunction = function() return Crutch.savedOptions.osseincage.printHMReflectiveScales end,
            setFunction = function(value)
                Crutch.savedOptions.osseincage.printHMReflectiveScales = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_DROPDOWN,
            label = "Show Stricken timer",
            tooltip = "Shows an \"alert\" timer for Stricken. If set to \"Tank Only\" it will display only if your LFG role is tank",
            getFunction = function()
                local names = {
                    ["NEVER"] = "Never",
                    ["TANK"] = "Tank Only",
                    ["ALWAYS"] = "Always",
                }
                return names[Crutch.savedOptions.osseincage.showStricken]
            end,
            setFunction = function(combobox, name, item)
                Crutch.savedOptions.osseincage.showStricken = item.data
                Crutch.OnPlayerActivated()
            end,
            default = "Tank Only",
            items = {
                {
                    name = "Never",
                    data = "NEVER",
                },
                {
                    name = "Tank Only",
                    data = "TANK",
                },
                {
                    name = "Always",
                    data = "ALWAYS",
                },
            },
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Dominator's Chains tether",
            tooltip = "Shows a line connecting group members who are about to (or have already received) the Dominator's Chains tether from Overfiend Kazpian",
            default = true,
            getFunction = function() return Crutch.savedOptions.osseincage.showChains end,
            setFunction = function(value)
                Crutch.savedOptions.osseincage.showChains = value
                Crutch.OnPlayerActivated()
            end,
        },
        DIVIDER,
        {
            type = LibHarvensAddonSettings.ST_LABEL,
            label = "Info Panel",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show time until Titanic Leap",
            tooltip = "Shows an approximate time until the titans may leap again",
            default = Crutch.defaultOptions.osseincage.panel.showLeap,
            getFunction = function() return Crutch.savedOptions.osseincage.panel.showLeap end,
            setFunction = function(value)
                Crutch.savedOptions.osseincage.panel.showLeap = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show timer for Titanic Clash",
            tooltip = "Shows the time until Titanic Clash would damage any remaining players",
            default = Crutch.defaultOptions.osseincage.panel.showClash,
            getFunction = function() return Crutch.savedOptions.osseincage.panel.showClash end,
            setFunction = function(value)
                Crutch.savedOptions.osseincage.panel.showClash = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show target / portal on twins HM",
            tooltip = "On hardmode Jynorah + Skorkhif, shows text in the info panel indicating the side you should be on, as a non-tank. For example, if you got Sparking Enfeeblement on the first curse phase, it will display to target Skorkhif / go to orange portal, persisting through death, so you don't forget where you're going. This is based on the very first Enfeeblement you receive, alternating afterwards, so it could be incorrect if initial curses are assigned unusually",
            default = Crutch.defaultOptions.osseincage.panel.showTarget,
            getFunction = function() return Crutch.savedOptions.osseincage.panel.showTarget end,
            setFunction = function(value)
                Crutch.savedOptions.osseincage.panel.showTarget = value
            end,
        },
    }))

    local ocSelectedDangerousAbility = next(Crutch.savedOptions.osseincage.abilitiesToReplace) or 0
    local ocDangerousAbilityItems = {}
    settings:AddSettings({
        DIVIDER,
        {
            type = LibHarvensAddonSettings.ST_LABEL,
            label = "Mark Dangerous Abilities",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Enable portal ability overlay",
            tooltip = "Some AOE abilities are dangerous to have active when in Jynorah HM titan portals, because you may accidentally cleave the titan and cause Reflective Scales. This feature can be configured to show a warning icon on the ability when it's almost time for portal",
            default = Crutch.defaultOptions.osseincage.enableAbilityOverlay,
            getFunction = function() return Crutch.savedOptions.osseincage.enableAbilityOverlay end,
            setFunction = function(value)
                Crutch.savedOptions.osseincage.enableAbilityOverlay = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_EDIT,
            label = "Add dangerous ability",
            tooltip = "The ID of the ability to add to the list.\nUse |c99FF99/crutch printskills|r to see your currently equipped skill IDs",
            getFunction = function() return "" end,
            setFunction = function(text)
                if (text == "") then return end
                local num = tonumber(text)
                if (not num) then
                    Crutch.msg("Ability ID must be a number")
                    return
                end
                Crutch.savedOptions.osseincage.abilitiesToReplace[num] = true
                Crutch.msg(zo_strformat("Added <<C:1>> (<<2>>) to abilities to replace.", GetAbilityName(num), num))

                if (ocSelectedDangerousAbility == 0) then
                    ocSelectedDangerousAbility = num
                end
            end,
            disable = function() return not Crutch.savedOptions.osseincage.enableAbilityOverlay end,
        },
        {
            type = LibHarvensAddonSettings.ST_DROPDOWN,
            label = "Dangerous abilities",
            tooltip = "Select an ability from this list and use the button below to remove it from the list",
            getFunction = function()
                if (ocSelectedDangerousAbility == 0) then
                    return "None"
                end
                return zo_strformat("<<C:1>> (<<2>>)", GetAbilityName(ocSelectedDangerousAbility) or "", ocSelectedDangerousAbility)
            end,
            setFunction = function(combobox, name, item)
                ocSelectedDangerousAbility = item.data
            end,
            default = next(Crutch.savedOptions.osseincage.abilitiesToReplace),
            items = function()
                ZO_ClearTable(ocDangerousAbilityItems)
                for id, _ in pairs(Crutch.savedOptions.osseincage.abilitiesToReplace) do
                    table.insert(ocDangerousAbilityItems, {
                        name = zo_strformat("<<C:1>> (<<2>>)", GetAbilityName(id) or "", id),
                        data = id,
                    })
                end

                -- why empty "dropdowns" gotta be such a pita?
                if (ZO_IsTableEmpty(ocDangerousAbilityItems)) then
                    table.insert(ocDangerousAbilityItems, {name = "None", data = 0})
                end
                return ocDangerousAbilityItems
            end,
            disable = function() return not Crutch.savedOptions.osseincage.enableAbilityOverlay end,
        },
        {
            type = LibHarvensAddonSettings.ST_BUTTON,
            label = "Remove selected ability",
            tooltip = function() return ocSelectedDangerousAbility and "Remove " .. ocSelectedDangerousAbility .. " from the dangerous abilities list" or "" end,
            clickHandler = function()
                Crutch.savedOptions.osseincage.abilitiesToReplace[ocSelectedDangerousAbility] = nil
                ocSelectedDangerousAbility = next(Crutch.savedOptions.osseincage.abilitiesToReplace) or 0
            end,
            disable = function() return not Crutch.savedOptions.osseincage.enableAbilityOverlay or ocSelectedDangerousAbility == 0 end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Portal percent margin",
            tooltip = "The target health percent above the portal threshold for which the dangerous abilities start showing overlay icons. For example, setting it to 5 means that from Jynorah+Skorkhif combined health at 80% until Titanic Clash finishes, the overlays would show on your abilities",
            min = 0,
            max = 20,
            step = 1,
            default = 5,
            getFunction = function() return Crutch.savedOptions.osseincage.portalPercentMargin end,
            setFunction = function(value)
                Crutch.savedOptions.osseincage.portalPercentMargin = value
            end,
            disable = function() return not Crutch.savedOptions.osseincage.enableAbilityOverlay end,
        },
    })

    settings:AddSettings(Crutch.GetProminentSettingsConsole(1263, Crutch.GetEffectSettingsConsole(1263, {
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Rockgrove",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Noxious Sludge sides",
            tooltip = "Displays who should go left and who should go right for Noxious Sludge, matching Qcell's Rockgrove Helper",
            default = true,
            getFunction = function() return Crutch.savedOptions.rockgrove.sludgeSides end,
            setFunction = function(value)
                Crutch.savedOptions.rockgrove.sludgeSides = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Noxious Sludge icons",
            tooltip = "Shows icons above players who receive Noxious Sludge from Oaxiltso",
            default = Crutch.defaultOptions.rockgrove.showSludgeIcons,
            getFunction = function() return Crutch.savedOptions.rockgrove.showSludgeIcons end,
            setFunction = function(value)
                Crutch.savedOptions.rockgrove.showSludgeIcons = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_DROPDOWN,
            label = "Show Bleeding timer",
            tooltip = "Shows an \"alert\" timer for Bleeding from Flesh Abominations' Hemorrhaging Smack. If set to \"Self/Heal Only\" it will display only if your LFG role is healer or if the bleed is on yourself",
            getFunction = function()
                local names = {
                    ["NEVER"] = "Never",
                    ["HEAL"] = "Self/Heal Only",
                    ["ALWAYS"] = "Always",
                }
                return names[Crutch.savedOptions.rockgrove.showBleeding]
            end,
            setFunction = function(combobox, name, item)
                Crutch.savedOptions.rockgrove.showBleeding = item.data
                Crutch.OnPlayerActivated()
            end,
            default = "Self/Heal Only",
            items = {
                {
                    name = "Never",
                    data = "NEVER",
                },
                {
                    name = "Self/Heal Only",
                    data = "HEAL",
                },
                {
                    name = "Always",
                    data = "ALWAYS",
                },
            },
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Death Touch icons",
            tooltip = "Shows icons above group members' heads when they have Death Touch (Bahsei curse), counting down to when they would explode",
            default = true,
            getFunction = function() return Crutch.savedOptions.rockgrove.showCurseIcons end,
            setFunction = function(value)
                Crutch.savedOptions.rockgrove.showCurseIcons = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_DROPDOWN,
            label = "Show portal direction override",
            tooltip = "Shows a general \"alert\" for the portal direction on HM, with overridden text",
            getFunction = function()
                local names = {
                    [1] = "None",
                    [2] = "Clockwise / Counter-Clockwise",
                    [3] = "Left / Right",
                    [4] = "Right / Left",
                }
                return names[Crutch.savedOptions.rockgrove.portalDirectionText]
            end,
            setFunction = function(combobox, name, item)
                Crutch.savedOptions.rockgrove.portalDirectionText = item.data
            end,
            default = "Clockwise / Counter-Clockwise",
            items = {
                {
                    name = "None",
                    data = 1,
                },
                {
                    name = "Clockwise / Counter-Clockwise",
                    data = 2,
                },
                {
                    name = "Left / Right",
                    data = 3,
                },
                {
                    name = "Right / Left",
                    data = 4,
                },
            },
        },
    })))

    settings:AddSettings({
        DIVIDER,
        {
            type = LibHarvensAddonSettings.ST_LABEL,
            label = "Info Panel",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show time until Blistering Smash",
            tooltip = "Shows the time until Oaxiltso may cast the big slam AOE",
            default = Crutch.defaultOptions.rockgrove.panel.showSmash,
            getFunction = function() return Crutch.savedOptions.rockgrove.panel.showSmash end,
            setFunction = function(value)
                Crutch.savedOptions.rockgrove.panel.showSmash = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show time until Noxious Sludge",
            tooltip = "Shows the time until Oaxiltso may cast the next Noxious Sludge",
            default = Crutch.defaultOptions.rockgrove.panel.showSludge,
            getFunction = function() return Crutch.savedOptions.rockgrove.panel.showSludge end,
            setFunction = function(value)
                Crutch.savedOptions.rockgrove.panel.showSludge = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show time until Savage Blitz",
            tooltip = "Shows the time until Oaxiltso may make you flat. Hee hee.",
            default = Crutch.defaultOptions.rockgrove.panel.showBlitz,
            getFunction = function() return Crutch.savedOptions.rockgrove.panel.showBlitz end,
            setFunction = function(value)
                Crutch.savedOptions.rockgrove.panel.showBlitz = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show time until portal",
            tooltip = "Shows portal number and time until Bahsei can spawn the next portal on HM",
            default = Crutch.defaultOptions.rockgrove.panel.showTimeToPortal,
            getFunction = function() return Crutch.savedOptions.rockgrove.panel.showTimeToPortal end,
            setFunction = function(value)
                Crutch.savedOptions.rockgrove.panel.showTimeToPortal = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show portal direction",
            tooltip = "Shows the direction of the current portal on Bahsei HM",
            default = Crutch.defaultOptions.rockgrove.panel.showPortalDirection,
            getFunction = function() return Crutch.savedOptions.rockgrove.panel.showPortalDirection end,
            setFunction = function(value)
                Crutch.savedOptions.rockgrove.panel.showPortalDirection = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show number of players in portal",
            tooltip = "Shows the current number of players in portal on Bahsei HM",
            default = Crutch.defaultOptions.rockgrove.panel.showNumInPortal,
            getFunction = function() return Crutch.savedOptions.rockgrove.panel.showNumInPortal end,
            setFunction = function(value)
                Crutch.savedOptions.rockgrove.panel.showNumInPortal = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show time until Sickle Strike",
            tooltip = "Shows the time until Bahsei may cast scythe",
            default = Crutch.defaultOptions.rockgrove.panel.showScythe,
            getFunction = function() return Crutch.savedOptions.rockgrove.panel.showScythe end,
            setFunction = function(value)
                Crutch.savedOptions.rockgrove.panel.showScythe = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show time until Cursed Ground",
            tooltip = "Shows the time until Bahsei may cast Cursed Ground",
            default = Crutch.defaultOptions.rockgrove.panel.showCursedGround,
            getFunction = function() return Crutch.savedOptions.rockgrove.panel.showCursedGround end,
            setFunction = function(value)
                Crutch.savedOptions.rockgrove.panel.showCursedGround = value
                Crutch.OnPlayerActivated()
            end,
        },
        DIVIDER,
        {
            type = LibHarvensAddonSettings.ST_LABEL,
            label = "[BETA] Curse Lines",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show your curse preview lines",
            tooltip = "Shows lines for potential curse AoE trajectories when you have Death Touch, so you can try to position them away from the group. All 4 possible directions are shown, but only 2 directions will have real AoEs",
            default = Crutch.defaultOptions.rockgrove.showCursePreview,
            getFunction = function() return Crutch.savedOptions.rockgrove.showCursePreview end,
            setFunction = function(value)
                Crutch.savedOptions.rockgrove.showCursePreview = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_COLOR,
            label = "Preview lines color",
            tooltip = "Color of the preview lines for yourself",
            default = Crutch.defaultOptions.rockgrove.cursePreviewColor,
            getFunction = function() return unpack(Crutch.savedOptions.rockgrove.cursePreviewColor) end,
            setFunction = function(r, g, b, a)
                Crutch.savedOptions.rockgrove.cursePreviewColor = {r, g, b, a}
            end,
            disable = function() return not Crutch.savedOptions.rockgrove.showCursePreview end
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Preview line duration",
            tooltip = "How long before Death Touch expiration to show the preview lines, in milliseconds. Death Touch lasts for 9 seconds, so setting this to 9000 means you will see the lines as soon as you're cursed",
            min = 0,
            max = 9000,
            step = 500,
            default = 9000 - Crutch.defaultOptions.rockgrove.curseLineDelay,
            getFunction = function() return 9000 - Crutch.savedOptions.rockgrove.curseLineDelay end,
            setFunction = function(value)
                Crutch.savedOptions.rockgrove.curseLineDelay = 9000 - value
            end,
            disable = function() return not Crutch.savedOptions.rockgrove.showCursePreview end
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show your curse lines",
            tooltip = "Shows lines for potential curse AoE trajectories when your Death Touch expires. All 4 possible directions are shown, but only 2 directions have real AoEs. The trajectory could be slightly inaccurate due to desync, especially if you're moving fast",
            default = Crutch.defaultOptions.rockgrove.showCurseLines,
            getFunction = function() return Crutch.savedOptions.rockgrove.showCurseLines end,
            setFunction = function(value)
                Crutch.savedOptions.rockgrove.showCurseLines = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_COLOR,
            label = "Curse lines color",
            tooltip = "Color of the curse lines for yourself",
            default = Crutch.defaultOptions.rockgrove.curseLineColor,
            getFunction = function() return unpack(Crutch.savedOptions.rockgrove.curseLineColor) end,
            setFunction = function(r, g, b, a)
                Crutch.savedOptions.rockgrove.curseLineColor = {r, g, b, a}
            end,
            disable = function() return not Crutch.savedOptions.rockgrove.showCurseLines end
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show group members' curse lines",
            tooltip = "Shows lines for potential curse AoE trajectories when another player's Death Touch expires. All 4 possible directions are shown, but only 2 directions have real AoEs. The trajectory could be inaccurate due to desync, especially if the player is moving fast. Requires LibGroupBroadcast, and the other players must also have this version of CrutchAlerts with LibGroupBroadcast (they do not need to have curse lines on)",
            default = Crutch.defaultOptions.rockgrove.showOthersCurseLines,
            getFunction = function() return Crutch.savedOptions.rockgrove.showOthersCurseLines end,
            setFunction = function(value)
                Crutch.savedOptions.rockgrove.showOthersCurseLines = value
            end,
            disable = function() return LibGroupBroadcast == nil end,
        },
        {
            type = LibHarvensAddonSettings.ST_COLOR,
            label = "Group curse lines color",
            tooltip = "Color of the curse lines for other group members",
            default = Crutch.defaultOptions.rockgrove.othersCurseLineColor,
            getFunction = function() return unpack(Crutch.savedOptions.rockgrove.othersCurseLineColor) end,
            setFunction = function(r, g, b, a)
                Crutch.savedOptions.rockgrove.othersCurseLineColor = {r, g, b, a}
            end,
            disable = function() return LibGroupBroadcast == nil or not Crutch.savedOptions.rockgrove.showOthersCurseLines end
        },
        DIVIDER,
        {
            type = LibHarvensAddonSettings.ST_LABEL,
            label = "Mark Dangerous Abilities",
        },
        {
            type = LibHarvensAddonSettings.ST_DROPDOWN,
            label = "Portal number",
            tooltip = "Some AOE abilities are dangerous to have active when in Bahsei HM portals, because they may kill multiple ghosts at once. This feature can be configured to show a warning icon on the ability when it's almost time for your portal. For example, Solar Barrage lasts for 20s, and the margin (configure below) is 4s, so Solar Barrage's icon will have a warning at 16s before your portal spawns.",
            getFunction = function()
                local names = {
                    [0] = "None",
                    [1] = "Portal 1",
                    [2] = "Portal 2",
                }
                return names[Crutch.savedOptions.rockgrove.portalNumber]
            end,
            setFunction = function(combobox, name, item)
                Crutch.savedOptions.rockgrove.portalNumber = item.data
            end,
            default = "None",
            items = {
                {
                    name = "None",
                    data = 0,
                },
                {
                    name = "Portal 1",
                    data = 1,
                },
                {
                    name = "Portal 2",
                    data = 2,
                },
            },
        },
    })

    local selectedDangerousAbility = next(Crutch.savedOptions.rockgrove.abilitiesToReplace) or 0
    local dangerousAbilityItems = {}
    settings:AddSettings({
        {
            type = LibHarvensAddonSettings.ST_EDIT,
            label = "Add dangerous ability",
            tooltip = "The ID of the ability to add to the list.\nUse |c99FF99/crutch printskills|r to see your currently equipped skill IDs",
            getFunction = function() return "" end,
            setFunction = function(text)
                if (text == "") then return end
                local num = tonumber(text)
                if (not num) then
                    Crutch.msg("Ability ID must be a number")
                    return
                end
                Crutch.savedOptions.rockgrove.abilitiesToReplace[num] = true
                Crutch.msg(zo_strformat("Added <<C:1>> (<<2>>) to abilities to replace.", GetAbilityName(num), num))

                if (selectedDangerousAbility == 0) then
                    selectedDangerousAbility = num
                end
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_DROPDOWN,
            label = "Dangerous abilities",
            tooltip = "Select an ability from this list and use the button below to remove it from the list",
            getFunction = function()
                if (selectedDangerousAbility == 0) then
                    return "None"
                end
                return zo_strformat("<<C:1>> (<<2>>)", GetAbilityName(selectedDangerousAbility) or "", selectedDangerousAbility)
            end,
            setFunction = function(combobox, name, item)
                selectedDangerousAbility = item.data
            end,
            default = next(Crutch.savedOptions.rockgrove.abilitiesToReplace),
            items = function()
                ZO_ClearTable(dangerousAbilityItems)
                for id, _ in pairs(Crutch.savedOptions.rockgrove.abilitiesToReplace) do
                    table.insert(dangerousAbilityItems, {
                        name = zo_strformat("<<C:1>> (<<2>>)", GetAbilityName(id) or "", id),
                        data = id,
                    })
                end

                -- why empty "dropdowns" gotta be such a pita?
                if (ZO_IsTableEmpty(dangerousAbilityItems)) then
                    table.insert(dangerousAbilityItems, {name = "None", data = 0})
                end
                return dangerousAbilityItems
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_BUTTON,
            label = "Remove selected ability",
            tooltip = function() return selectedDangerousAbility and "Remove " .. selectedDangerousAbility .. " from the dangerous abilities list" or "" end,
            clickHandler = function()
                Crutch.savedOptions.rockgrove.abilitiesToReplace[selectedDangerousAbility] = nil
                selectedDangerousAbility = next(Crutch.savedOptions.rockgrove.abilitiesToReplace) or 0
            end,
            disable = function() return selectedDangerousAbility == 0 end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Portal time margin",
            tooltip = "The target number of milliseconds after portal spawns, for which you want the dangerous abilities to expire by. For example, setting it to 4000 means your Solar Barrage will be changed at 16 seconds before your portal, because the margin is 4 seconds and Solar Barrage lasts for 20 seconds",
            min = 0,
            max = 60000,
            step = 500,
            default = 4000,
            getFunction = function() return Crutch.savedOptions.rockgrove.portalTimeMargin end,
            setFunction = function(value)
                Crutch.savedOptions.rockgrove.portalTimeMargin = value
            end,
        },
    })

    settings:AddSettings(Crutch.GetProminentSettingsConsole(1427, {
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Sanity's Edge",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Chimera puzzle numbers",
            tooltip = "In the Twelvane + Chimera fight, shows numbers on the puzzle glyphics",
            default = true,
            getFunction = function() return Crutch.savedOptions.sanitysedge.showChimeraIcons end,
            setFunction = function(value)
                Crutch.savedOptions.sanitysedge.showChimeraIcons = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Chimera icons size",
            min = 20,
            max = 300,
            step = 10,
            default = 150,
            getFunction = function() return Crutch.savedOptions.sanitysedge.chimeraIconsSize end,
            setFunction = function(value)
                Crutch.savedOptions.sanitysedge.chimeraIconsSize = value
                Crutch.OnPlayerActivated()
            end,
            disable = function() return not Crutch.savedOptions.sanitysedge.showChimeraIcons end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show center of Ansuul arena",
            tooltip = "In the Ansuul fight, shows an icon in the world on the center of the arena",
            default = true,
            getFunction = function() return Crutch.savedOptions.sanitysedge.showAnsuulIcon end,
            setFunction = function(value)
                Crutch.savedOptions.sanitysedge.showAnsuulIcon = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Ansuul icon size",
            min = 20,
            max = 300,
            step = 10,
            default = 150,
            getFunction = function() return Crutch.savedOptions.sanitysedge.ansuulIconSize end,
            setFunction = function(value)
                Crutch.savedOptions.sanitysedge.ansuulIconSize = value
                Crutch.OnPlayerActivated()
            end,
            disable = function() return not Crutch.savedOptions.sanitysedge.showAnsuulIcon end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Poisoned Mind icons",
            tooltip = "In the Ansuul fight, shows icons above players who have Poisoned Mind",
            default = true,
            getFunction = function() return Crutch.savedOptions.sanitysedge.showPoisonedMindIcons end,
            setFunction = function(value)
                Crutch.savedOptions.sanitysedge.showPoisonedMindIcons = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Poisoned Mind icons size",
            min = 20,
            max = 300,
            step = 10,
            default = 150,
            getFunction = function() return Crutch.savedOptions.sanitysedge.poisonedMindIconsSize end,
            setFunction = function(value)
                Crutch.savedOptions.sanitysedge.poisonedMindIconsSize = value
                Crutch.OnPlayerActivated()
            end,
            disable = function() return not Crutch.savedOptions.sanitysedge.showPoisonedMindIcons end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Breakdown health bars",
            tooltip = "Shows the health of the clones during the split phase of the Ansuul fight, using the vertical boss health bars",
            default = true,
            getFunction = function() return Crutch.savedOptions.sanitysedge.showSplitHp end,
            setFunction = function(value)
                Crutch.savedOptions.sanitysedge.showSplitHp = value
                Crutch.OnPlayerActivated()
            end,
            disable = function() return not Crutch.savedOptions.bossHealthBar.enabled end,
        },
        DIVIDER,
        {
            type = LibHarvensAddonSettings.ST_LABEL,
            label = "Info Panel",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Frost Bomb timer",
            tooltip = "In the Yaseyla fight, shows approximate time until Frost Bombs in the info panel",
            default = true,
            getFunction = function() return Crutch.savedOptions.sanitysedge.infoPanel.showFrostBomb end,
            setFunction = function(value)
                Crutch.savedOptions.sanitysedge.infoPanel.showFrostBomb = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Arctic Shred timer",
            tooltip = "In the Twelvane + Chimera fight, shows approximate time until Arctic Shred in the info panel",
            default = true,
            getFunction = function() return Crutch.savedOptions.sanitysedge.showArcticShred end,
            setFunction = function(value)
                Crutch.savedOptions.sanitysedge.showArcticShred = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Wrathstorm timer",
            tooltip = "In the Ansuul fight, shows approximate time until Wrathstorm in the info panel",
            default = true,
            getFunction = function() return Crutch.savedOptions.sanitysedge.infoPanel.showWrathstorm end,
            setFunction = function(value)
                Crutch.savedOptions.sanitysedge.infoPanel.showWrathstorm = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Calamity timer",
            tooltip = "In the Ansuul fight, shows approximate time until Calamity in the info panel",
            default = true,
            getFunction = function() return Crutch.savedOptions.sanitysedge.infoPanel.showCalamity end,
            setFunction = function(value)
                Crutch.savedOptions.sanitysedge.infoPanel.showCalamity = value
                Crutch.OnPlayerActivated()
            end,
        },
    }))

    settings:AddSettings(Crutch.GetProminentSettingsConsole(1121, {
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Sunspire",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Lokkestiiz HM beam position icons",
            tooltip = "During flight phase on Lokkestiiz hardmode, shows 1~8 DPS and 2 healer positions in the world for Storm Fury",
            default = true,
            getFunction = function() return Crutch.savedOptions.sunspire.showLokkIcons end,
            setFunction = function(value)
                Crutch.savedOptions.sunspire.showLokkIcons = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Lokkestiiz solo heal icons",
            tooltip = "Use solo healer positions for the Lokkestiiz hardmode icons. This is for 9 damage dealers and 1 healer. If you change this option while at the Lokkestiiz fight, the new icons will show up the next time icons are displayed",
            default = false,
            getFunction = function() return Crutch.savedOptions.sunspire.lokkIconsSoloHeal end,
            setFunction = function(value)
                Crutch.savedOptions.sunspire.lokkIconsSoloHeal = value
            end,
            disable = function() return not Crutch.savedOptions.sunspire.showLokkIcons end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Lokkestiiz HM icons size",
            min = 20,
            max = 300,
            step = 10,
            default = 150,
            getFunction = function() return Crutch.savedOptions.sunspire.lokkIconsSize end,
            setFunction = function(value)
                Crutch.savedOptions.sunspire.lokkIconsSize = value
            end,
            disable = function() return not Crutch.savedOptions.sunspire.showLokkIcons end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show some Lokkestiiz HM Storm Breath telegraphs",
            tooltip = "During flight phase on Lokkestiiz hardmode, shows approximate telegraphs for some of the Storm Breaths and Storm Trails afterwards, mainly the ones that people tend to stand in...",
            default = false,
            getFunction = function() return Crutch.savedOptions.sunspire.telegraphStormBreath end,
            setFunction = function(value)
                Crutch.savedOptions.sunspire.telegraphStormBreath = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Yolnahkriin position icons",
            tooltip = "During flight phase on Yolnahkriin, shows icons in the world for where the next head stack and (right) wing stack will be when Yolnahkriin lands",
            default = true,
            getFunction = function() return Crutch.savedOptions.sunspire.showYolIcons end,
            setFunction = function(value)
                Crutch.savedOptions.sunspire.showYolIcons = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Yolnahkriin left position icons",
            tooltip = "Use left icons instead of right icons during flight phase on Yolnahkriin",
            default = false,
            getFunction = function() return Crutch.savedOptions.sunspire.yolLeftIcons end,
            setFunction = function(value)
                Crutch.savedOptions.sunspire.yolLeftIcons = value
            end,
            disable = function() return not Crutch.savedOptions.sunspire.showYolIcons end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Yolnahkriin icons size",
            min = 20,
            max = 300,
            step = 10,
            default = 150,
            getFunction = function() return Crutch.savedOptions.sunspire.yolIconsSize end,
            setFunction = function(value)
                Crutch.savedOptions.sunspire.yolIconsSize = value
            end,
            disable = function() return not Crutch.savedOptions.sunspire.showYolIcons end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show players without Focused Fire",
            tooltip = "When Yolnahkriin starts casting Focus Fire, show icons above players who do not have the Focused Fire debuff. This is mainly to help the OT not go to the wrong stack",
            default = true,
            getFunction = function() return Crutch.savedOptions.sunspire.yolFocusedFire end,
            setFunction = function(value)
                Crutch.savedOptions.sunspire.yolFocusedFire = value
            end,
        },
        DIVIDER,
        {
            type = LibHarvensAddonSettings.ST_LABEL,
            label = "Info Panel",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show time until Focus Fire",
            tooltip = "Shows the time until Yolnahkriin may cast Focus Fire AKA Flare",
            default = Crutch.defaultOptions.sunspire.panel.showFocusFire,
            getFunction = function() return Crutch.savedOptions.sunspire.panel.showFocusFire end,
            setFunction = function(value)
                Crutch.savedOptions.sunspire.panel.showFocusFire = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show next Eternal Servant mechanic",
            tooltip = "Shows the upcoming Eternal Servant mechanics in Nahviintaas portal. Note: if you enter portal much later than the first person, the first few mechanics shown may be incorrect as it catches up",
            default = Crutch.defaultOptions.sunspire.panel.showPortalNext,
            getFunction = function() return Crutch.savedOptions.sunspire.panel.showPortalNext end,
            setFunction = function(value)
                Crutch.savedOptions.sunspire.panel.showPortalNext = value
                Crutch.OnPlayerActivated()
            end,
        },
    }))

    ---------------------------------------------------------------------
    -- arenas
    settings:AddSettings({
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = string.format("|c%s%s|r", ZO_NORMAL_TEXT:ToHex(), string.rep("_", 15)),
            subMenu = false,
        },
        {
            type = LibHarvensAddonSettings.ST_LABEL,
            label = "Arenas",
        },
    })

    settings:AddSettings(Crutch.GetProminentSettingsConsole(1082, {
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Blackrose Prison",
        },
    }))

    settings:AddSettings(Crutch.GetProminentSettingsConsole(635, {
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Dragonstar Arena",
        },
    }))

    settings:AddSettings(Crutch.GetProminentSettingsConsole(1436, {
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Infinite Archive",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Auto mark Fabled",
            tooltip = "When your reticle passes over Fabled enemies, automatically marks them with basegame target markers to make them easier to focus. It may sometimes mark incorrectly if you move too quickly and particularly if an NPC or your group member walks in front, but is otherwise mostly accurate",
            default = true,
            getFunction = function() return Crutch.savedOptions.endlessArchive.markFabled end,
            setFunction = function(value)
                Crutch.savedOptions.endlessArchive.markFabled = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Auto mark Negate casters",
            tooltip = "The same as auto marking Fabled above, but for enemies that can cast Negate Magic (Silver Rose Stormcaster, Dro-m'Athra Conduit, Dremora Conduit). They only cast Negate when you are close enough to them",
            default = false,
            getFunction = function() return Crutch.savedOptions.endlessArchive.markNegate end,
            setFunction = function(value)
                Crutch.savedOptions.endlessArchive.markNegate = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Brewmaster elixir spot",
            tooltip = "Displays an icon on where the Fabled Brewmaster may have thrown an Elixir of Diminishing. Note that it will not work on elixirs that are thrown at your group members' pets, but should for yourself, your pets, your companion, and your actual group member",
            default = true,
            getFunction = function() return Crutch.savedOptions.endlessArchive.potionIcon end,
            setFunction = function(value)
                Crutch.savedOptions.endlessArchive.potionIcon = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show meteor timer",
            tooltip = "When a Fabled Mystic spawns a Meteor, shows a radial timer for when it would explode, colored according to the debuffs on it: |cFF0000None|r, |cFFFF00Minor Cowardice|r, |c00FF00Major Cowardice|r, |c00FFFFMajor + Minor Cowardice|r",
            default = true,
            getFunction = function() return Crutch.savedOptions.endlessArchive.showMeteorRadial end,
            setFunction = function(value)
                Crutch.savedOptions.endlessArchive.showMeteorRadial = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Meteor timer position X",
            tooltip = "The horizontal position of the meteor timers",
            min = - GuiRoot:GetWidth() / 2,
            max = GuiRoot:GetWidth() / 2,
            step = GuiRoot:GetWidth() / 64,
            default = Crutch.defaultOptions.radialDisplay.x,
            getFunction = function() return Crutch.savedOptions.radialDisplay.x end,
            setFunction = function(value)
                Crutch.savedOptions.radialDisplay.x = value
                CrutchAlertsRadialContainer:ClearAnchors()
                CrutchAlertsRadialContainer:SetAnchor(CENTER, GuiRoot, CENTER, Crutch.savedOptions.radialDisplay.x, Crutch.savedOptions.radialDisplay.y)
                Crutch.UnlockUI(true)
            end,
            disable = function() return not Crutch.savedOptions.endlessArchive.showMeteorRadial end,
        },
        {
            type = LibHarvensAddonSettings.ST_SLIDER,
            label = "Meteor timer position Y",
            tooltip = "The vertical position of the meteor timers",
            min = - GuiRoot:GetHeight() / 2,
            max = GuiRoot:GetHeight() / 2,
            step = GuiRoot:GetHeight() / 64,
            default = Crutch.defaultOptions.radialDisplay.y,
            getFunction = function() return Crutch.savedOptions.radialDisplay.y end,
            setFunction = function(value)
                Crutch.savedOptions.radialDisplay.y = value
                CrutchAlertsRadialContainer:ClearAnchors()
                CrutchAlertsRadialContainer:SetAnchor(CENTER, GuiRoot, CENTER, Crutch.savedOptions.radialDisplay.x, Crutch.savedOptions.radialDisplay.y)
                Crutch.UnlockUI(true)
            end,
            disable = function() return not Crutch.savedOptions.endlessArchive.showMeteorRadial end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Play sound for Uppercut / Power Bash",
            tooltip = "Plays a ding sound when you are targeted by an Uppercut from 2-hander enemies or Power Bash from sword-n-board enemies, e.g. Ascendant Vanguard, Dro-m'Athra Sentinel, etc. Requires \"Begin\" casts on",
            default = false,
            getFunction = function() return Crutch.savedOptions.endlessArchive.dingUppercut end,
            setFunction = function(value)
                Crutch.savedOptions.endlessArchive.dingUppercut = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Play sound for dangerous abilities",
            tooltip = "Plays a ding sound for particularly dangerous abilities. Requires \"Begin\" casts on. Currently, this only includes:\n\n- Heavy Slash from Nerien'eth\n- Obliterate from Anka-Ra Destroyers on the Warrior encounter, because if you don't block or dodge it, the CC cannot be broken free of\n- Elixir of Diminishing from Brewmasters, which also stuns you for a duration",
            default = true,
            getFunction = function() return Crutch.savedOptions.endlessArchive.dingDangerous end,
            setFunction = function(value)
                Crutch.savedOptions.endlessArchive.dingDangerous = value
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Print verses and visions",
            tooltip = "Prints a message in chat when you obtain a verse or vision buff. This can be spammy when reentering the arena or interacting with the quests",
            default = false,
            getFunction = function() return Crutch.savedOptions.endlessArchive.printBuffs end,
            setFunction = function(value)
                Crutch.savedOptions.endlessArchive.printBuffs = value
                Crutch.OnPlayerActivated()
            end,
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Print puzzle solution",
            tooltip = "In the Corridor Puzzle room, when you get close to a switch, prints to chat the solution, if known, numbered from left to right. Works only for highest difficulty",
            default = true,
            getFunction = function() return Crutch.savedOptions.endlessArchive.printPuzzleSolution end,
            setFunction = function(value)
                Crutch.savedOptions.endlessArchive.printPuzzleSolution = value
                Crutch.OnPlayerActivated()
            end,
        },
    }))

    settings:AddSettings(Crutch.GetProminentSettingsConsole(677, {
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Maelstrom Arena",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show the current round",
            tooltip = "Displays a message in chat when a round starts. Also shows a message for final round soonTM, 15 seconds after the start of the second-to-last round",
            default = true,
            getFunction = function() return Crutch.savedOptions.maelstrom.showRounds end,
            setFunction = function(value)
                Crutch.savedOptions.maelstrom.showRounds = value
            end,
        },
    }))

    settings:AddSettings(Crutch.GetProminentSettingsConsole(1227, {
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Vateshran Hollows",
        },
    }))

    ---------------------------------------------------------------------
    -- dungeons
    settings:AddSettings({
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = string.format("|c%s%s|r", ZO_NORMAL_TEXT:ToHex(), string.rep("_", 15)),
            subMenu = false,
        },
        {
            type = LibHarvensAddonSettings.ST_LABEL,
            label = "Dungeons",
        },
    })

    settings:AddSettings({
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Black Gem Foundry",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Show Rupture preview line",
            tooltip = "Shows a line during the ping pong phase on Quarrymaster Saldezaar, to help preview where you would get ponged to",
            default = true,
            getFunction = function() return Crutch.savedOptions.blackGemFoundry.showRuptureLine end,
            setFunction = function(value)
                Crutch.savedOptions.blackGemFoundry.showRuptureLine = value
                Crutch.OnPlayerActivated()
            end,
        },
    })

    settings:AddSettings({
        {
            type = LibHarvensAddonSettings.ST_SECTION,
            label = "Shipwright's Regret",
        },
        {
            type = LibHarvensAddonSettings.ST_CHECKBOX,
            label = "Suggest stacks for Soul Bomb",
            tooltip = "Displays a notification for suggested person to stack on for Soul Bomb on Foreman Bradiggan hardmode when there are 2 bombs. Also shows an icon above that person's head. The suggested stack is alphabetical based on @ name",
            default = true,
            getFunction = function() return Crutch.savedOptions.shipwrightsRegret.showBombStacks end,
            setFunction = function(value)
                Crutch.savedOptions.shipwrightsRegret.showBombStacks = value
                Crutch.OnPlayerActivated()
            end,
        },
    })
end