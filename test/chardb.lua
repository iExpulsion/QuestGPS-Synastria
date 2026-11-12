-- The module's per-character file follows the character GUID: one left by another character with this name (a
-- deleted character's name reused) loses its warp landings, at load or at PLAYER_LOGIN when the GUID isn't known
-- at load (a fresh login), and this character's own keeps them.

local Q, M = NS, QuestGPSSynastria
Q.Fire("ADDON_LOADED", "QuestGPS")

QuestGPSSynastriaCharDB = { guid = "0x00000000000000B0", warpLandings = { [5] = { 0, 1, 2 } } }
Q.Fire("ADDON_LOADED", "QuestGPS_Synastria")
print("other character's file reset:", tostring(M.charDb.warpLandings[5] == nil and M.charDb.guid == PLAYER_GUID))

QuestGPSSynastriaCharDB = { guid = PLAYER_GUID, warpLandings = { [5] = { 0, 1, 2 } } }
Q.Fire("ADDON_LOADED", "QuestGPS_Synastria")
print("own file kept:", tostring(M.charDb.warpLandings[5] ~= nil and QuestGPSSynastriaCharDB == M.charDb))

local me = PLAYER_GUID
PLAYER_GUID = nil
QuestGPSSynastriaCharDB = { guid = "0x00000000000000B0", warpLandings = { [5] = { 0, 1, 2 } } }
Q.Fire("ADDON_LOADED", "QuestGPS_Synastria")
local landings = M.charDb.warpLandings
print("unknown at load, kept:", tostring(landings[5] ~= nil))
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
print("reset at login in place:", tostring(landings[5] == nil and M.charDb.warpLandings == landings and M.charDb.guid == me))
