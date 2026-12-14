local ADDON, M = ...

-- QuestGPS's Synastria module: the server's own quest verdicts, rewards you can still attune, its quest givers
-- and its warps and instant flights, through QuestGPS.Module, the table QuestGPS gives server modules (QuestGPS's
-- docs/MODULES.md), and nothing else of QuestGPS's. Everything comes from the Synastria client's own functions;
-- nothing is copied from its files.

local Q = QuestGPS.Module
M.Q = Q
QuestGPSSynastria = M

M.defaults = { hideOff = true, attuneBadge = true, attuneRing = true, attuneRoute = false, warps = true,
    soloQueue = true, autoAccept = true, autoAcceptRouteOnly = false, perkTasks = true, questTokens = true }
-- the green of "(Attunable)" and the ring around givers with a reward to attune
M.ATTUNE = { 0.37, 0.89, 0.42 }
M.stats = { spawnsAdded = 0, startersAdded = 0, requirementsCopied = 0, questsAdded = 0 }

-- Markers, routes and the tracker worked out again after a setting changed
function M.Changed()
    Q.Changed("display")
end

-- Each character's data lives in the account file by GUID: characters can share a name, and with it the client's
-- per-character file. UnitGUID("player") is nil at ADDON_LOADED on a fresh login, so the data is found again at
-- PLAYER_LOGIN, when other files already hold its subtables: the saved entries are copied into them.
local function claimCharData()
    local guid = UnitGUID("player")
    local saved = guid and M.db.chars[guid]
    if saved and saved ~= M.charDb then
        for k, v in pairs(saved) do
            local live = M.charDb[k]
            if type(v) == "table" and type(live) == "table" then
                for key, value in pairs(v) do live[key] = value end
            else
                M.charDb[k] = v
            end
        end
    end
    if guid then M.db.chars[guid] = M.charDb end
end

Q.On("PLAYER_LOGIN", claimCharData)

Q.On("ADDON_LOADED", function(name)
    if name == ADDON then
        QuestGPSSynastriaDB = QuestGPSSynastriaDB or {}
        QuestGPSSynastriaDB.chars = QuestGPSSynastriaDB.chars or {}
        QuestGPSSynastriaDB.warpLandings = QuestGPSSynastriaDB.warpLandings or {}
        M.db, M.charDb = QuestGPSSynastriaDB, {}
        claimCharData()
        M.charDb.warpLandings = M.charDb.warpLandings or {}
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
        local _, reason = Q.CanTake(id)
        if reason == Q.REASON.SERVER then
            turnedOff = turnedOff + 1
        end
    end
    Q.Print(("Synastria: %d quests turned off on the server. Its data placed %d givers and targets QuestGPS had no spawns for, added %d quest starters, changed the requirements of %d quests, and added %d of its own quests from the log.")
        :format(turnedOff, M.stats.spawnsAdded, M.stats.startersAdded, M.stats.requirementsCopied,
            M.stats.questsAdded))
end
