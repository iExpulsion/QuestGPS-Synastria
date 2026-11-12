local ADDON, M = ...

-- QuestGPS's Synastria module: the server's own quest verdicts, rewards you can still attune, its quest givers
-- and its warps and instant flights, through QuestGPS's module hooks (QuestGPS's docs/MODULES.md). Everything comes from the Synastria client's own
-- functions; nothing is copied from its files.

local Q = QuestGPS
M.Q = Q
QuestGPSSynastria = M

M.defaults = { hideOff = true, attuneBadge = true, attuneRing = true, attuneRoute = false, warps = true,
    soloQueue = true, autoAccept = true, autoAcceptRouteOnly = false }
-- the green of "(Attunable)" and the ring around givers with a reward to attune
M.ATTUNE = { 0.37, 0.89, 0.42 }
M.stats = { spawnsAdded = 0, startersAdded = 0, requirementsCopied = 0 }

-- Markers, routes and the tracker worked out again after a setting changed
function M.Changed()
    Q.MapPins.Invalidate()
    if WorldMapFrame:IsShown() then
        Q.MapPins.Draw()
    end
    Q.TrackerFrame.Refresh()
end

Q.On("ADDON_LOADED", function(name)
    if name == ADDON then
        QuestGPSSynastriaDB = QuestGPSSynastriaDB or {}
        -- the per-character file follows the name, so a new character reusing a deleted one's name would inherit it
        local guid = UnitGUID("player")
        if not QuestGPSSynastriaCharDB or (guid and QuestGPSSynastriaCharDB.guid and QuestGPSSynastriaCharDB.guid ~= guid) then
            QuestGPSSynastriaCharDB = {}
        end
        QuestGPSSynastriaCharDB.guid = guid or QuestGPSSynastriaCharDB.guid
        QuestGPSSynastriaCharDB.warpLandings = QuestGPSSynastriaCharDB.warpLandings or {}
        M.db, M.charDb = QuestGPSSynastriaDB, QuestGPSSynastriaCharDB
        for k, v in pairs(M.defaults) do
            if M.db[k] == nil then
                M.db[k] = v
            end
        end
    end
end)

SLASH_QUESTGPSSYNASTRIA1 = "/qgpssyn"
SlashCmdList.QUESTGPSSYNASTRIA = function()
    local turnedOff = 0
    for id in pairs(Q.Data.quests) do
        local _, reason = Q.Availability.CanTake(Q.Player.state, id)
        if reason == Q.Availability.REASON.SERVER then
            turnedOff = turnedOff + 1
        end
    end
    Q.Print(("Synastria: %d quests turned off on the server. Its data placed %d givers and targets QuestGPS had no spawns for, added %d quest starters, and changed the requirements of %d quests.")
        :format(turnedOff, M.stats.spawnsAdded, M.stats.startersAdded, M.stats.requirementsCopied))
end
