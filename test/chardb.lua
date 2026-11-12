-- The module's per-character file follows the character GUID: one left by another character with this name (a
-- deleted character's name reused) loses its warp landings at load, and this character's own keeps them.

local Q, M = NS, QuestGPSSynastria
Q.Fire("ADDON_LOADED", "QuestGPS")

QuestGPSSynastriaCharDB = { guid = "0x00000000000000B0", warpLandings = { [5] = { 0, 1, 2 } } }
Q.Fire("ADDON_LOADED", "QuestGPS_Synastria")
print("other character's file reset:", tostring(M.charDb.warpLandings[5] == nil and M.charDb.guid == PLAYER_GUID))

QuestGPSSynastriaCharDB = { guid = PLAYER_GUID, warpLandings = { [5] = { 0, 1, 2 } } }
Q.Fire("ADDON_LOADED", "QuestGPS_Synastria")
print("own file kept:", tostring(M.charDb.warpLandings[5] ~= nil and QuestGPSSynastriaCharDB == M.charDb))
