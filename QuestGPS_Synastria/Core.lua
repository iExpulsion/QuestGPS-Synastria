local ADDON, M = ...

-- QuestGPS's Synastria module: the server's own quest verdicts, rewards you can still attune, its quest givers
-- and its warps and instant flights, through QuestGPS's module hooks (QuestGPS's docs/MODULES.md). Everything comes from the Synastria client's own
-- functions; nothing is copied from its files.

local Q = QuestGPS
M.Q = Q
QuestGPSSynastria = M

M.defaults = { hideOff = true, attuneBadge = true, attuneRing = true, attuneRoute = false, warps = true,
    soloQueue = true, autoAccept = true, autoAcceptRouteOnly = false, perkTasks = true }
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

-- The client stores the per-character file by name, so a new character reusing a deleted one's name would inherit
-- it. UnitGUID("player") is nil at ADDON_LOADED on a fresh login, so this runs again at PLAYER_LOGIN, when other
-- files already hold its subtables: a reset empties them in place.
local function claimCharFile(t)
    local guid = UnitGUID("player")
    if guid and t.guid and t.guid ~= guid then
        for k, v in pairs(t) do
            if type(v) == "table" then
                for key in pairs(v) do v[key] = nil end
            else
                t[k] = nil
            end
        end
    end
    t.guid = guid or t.guid
end

Q.On("PLAYER_LOGIN", function()
    claimCharFile(M.charDb)
end)

Q.On("ADDON_LOADED", function(name)
    if name == ADDON then
        QuestGPSSynastriaDB = QuestGPSSynastriaDB or {}
        QuestGPSSynastriaCharDB = QuestGPSSynastriaCharDB or {}
        claimCharFile(QuestGPSSynastriaCharDB)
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
