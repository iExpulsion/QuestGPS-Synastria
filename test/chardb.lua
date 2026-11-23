-- The module's per-character data lives in its account file by GUID, so characters sharing a name (and the client's
-- per-character file) keep their own warp marks. With the GUID unknown at load (a fresh login), it's found at
-- PLAYER_LOGIN and copied into the tables other files already hold.

local Q, M = NS, QuestGPSSynastria
Q.Fire("ADDON_LOADED", "QuestGPS")
local me = PLAYER_GUID

-- with the GUID known at load, this character's landings are used and another's are left alone
QuestGPSSynastriaDB = { chars = { [me] = { warpLandings = { [5] = { 0, 1, 2 } } },
    ["0x00000000000000B0"] = { warpLandings = { [6] = { 0, 1, 2 } } } } }
Q.Fire("ADDON_LOADED", "QuestGPS_Synastria")
print("own data at load:", tostring(M.charDb.warpLandings[5] ~= nil and M.charDb.warpLandings[6] == nil))
print("same table saved:", tostring(QuestGPSSynastriaDB.chars[me] == M.charDb))
print("account landings ready:", tostring(type(M.db.warpLandings) == "table"))

-- with no GUID at load nothing is saved yet
PLAYER_GUID = nil
QuestGPSSynastriaDB = { chars = { [me] = { warpLandings = { [5] = { 0, 1, 2 } } } } }
Q.Fire("ADDON_LOADED", "QuestGPS_Synastria")
local landings = M.charDb.warpLandings
print("unknown at load, empty:", tostring(next(landings) == nil))
PLAYER_GUID = me
-- what QuestGPS's login handlers need
function GetQuestGreenRange() return 5 end
function UnitRace() return "Human", "Human" end
function UnitClass() return "Warrior", "WARRIOR" end
function UnitLevel() return 1 end
function GetNumQuestLogEntries() return 0 end
function GetQuestTimers() end
function GetTime() return 100 end
function GetNumSkillLines() return 0 end
function GetFactionInfoByID() end
function QueryQuestsCompleted() end
function GetQuestsCompleted() end
function GetQuestResetTime() return 3600 end
function time() return os.time() end
function OpenCalendar() end
function GetRealZoneText() return "Elwynn Forest" end
function GetPlayerFacing() return 0 end
function GetCVar() return "0" end
function GetMinimapShape() return "ROUND" end
function GetQuestDifficultyColor() return { r = 1, g = 1, b = 0 } end
function InCombatLockdown() return false end
function GetQuestLogSpecialItemInfo() end
WorldMapFrame = CreateFrame()
WorldMapFrame:Hide()
WorldMapButton = CreateFrame()
WatchFrame = CreateFrame()
GameTooltip, ItemRefTooltip, WorldMapTooltip = CreateFrame(), CreateFrame(), CreateFrame()
Q.Fire("PLAYER_LOGIN")
-- at PLAYER_LOGIN the saved landings fill the table in place, and the live table is what's saved
print("filled at login in place:", tostring(landings[5] ~= nil and M.charDb.warpLandings == landings
    and QuestGPSSynastriaDB.chars[me] == M.charDb))
