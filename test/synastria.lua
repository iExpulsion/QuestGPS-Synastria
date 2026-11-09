-- The Synastria module inside QuestGPS: the server's verdicts hide turned-off and done quests and let multi-class
-- quests through, attunable rewards get a badge, a ring and a route filter, Synastria's spawns place givers QuestGPS
-- can't, Instant Windrider and warps speed up Route to Quest, and the options window gets a Synastria page

local Q, M = NS, QuestGPSSynastria
local A, R = Q.Availability, Q.Availability.REASON
Q.Fire("ADDON_LOADED", "QuestGPS")
Q.Fire("ADDON_LOADED", "QuestGPS_Synastria")
function GetQuestGreenRange() return 5 end
function GetQuestDifficultyColor() return { r = 1, g = 1, b = 0 } end
function GetTime() return 100 end
WorldMapFrame = CreateFrame()
WorldMapFrame:Hide()

-- Synastria's client, as the probe in game saw it: 783 turned off, 5261 done, 3101 (paladins only) allowed by
-- multi-class, 33 refused for its previous quest; a custom giver and a custom starter only Synastria places
local ACCEPT = { [783] = -4, [5261] = -3, [3101] = 1, [33] = -2, [7] = 1 }
function Custom_GetQuestCanAccept(q) return ACCEPT[q] or 1 end
function Custom_GetQuestData(q) return ACCEPT[q] ~= -4 and 5 or nil end
function ItemLocIsLoaded() return 14 end
local REWARDS = { [7] = { 100, 101 }, [33] = { 102 } }
function ItemLocGetObjCount(_, q) return REWARDS[q] and #REWARDS[q] or 0 end
function ItemLocGetObjAt(_, q, i) return 2, REWARDS[q][i], 101, 0 end
local ATTUNABLE, ATTUNED = { [100] = 1, [101] = 1, [102] = -2 }, { [101] = true }
function CanAttuneItemHelper(item) return ATTUNABLE[item] end
function HasAttunedAnyVariantOfItem(item) return ATTUNED[item] or nil end
local SPAWNS = { [990002] = { { 0, -8940, -140 } }, [990004] = { { 0, -8950, -150 }, { 0, -8955, -155 } } }
local NAMES = { [990002] = "Synastria Giver", [990004] = "Synastria Starter" }
function Custom_GetObjLoc(t, id, i)
    if t == 2 then
        if i then return 1, 990004, 0, 0 end
        return id == 990101 and 1 or 0, "quest", 0
    end
    local list = t == 0 and SPAWNS[id]
    if i then return unpack(list[i]) end
    return list and #list or 0, NAMES[id], 0
end

local st = Q.Player.state
st.level, st.race, st.class = 1, Q.RACE_BIT.Human, Q.CLASS_BIT.WARRIOR
st.rewarded, st.log, st.objectives = {}, {}, {}

-- Until Synastria's quest data comes in, no quest reads as turned off, so QuestGPS decides alone
local questData = Custom_GetQuestData
Custom_GetQuestData = function() return nil end
check("waits for data", select(2, A.CanTake(st, 783)) ~= R.SERVER and not M.Ready())
Custom_GetQuestData = questData
check("data in", M.Ready())
-- /qgps debug map says whether the data is in, through QuestGPS's debug line hook
check("debug line", Q.debugLines[#Q.debugLines]() == "Synastria's quest data is in.")

-- Turned off and done quests are refused for Synastria's reasons, even where QuestGPS has a reason of its own
local _, why = A.CanTake(st, 783)
check("turned off", why == R.SERVER)
_, why = A.CanTake(st, 5261)
check("done", why == R.DONE)
-- A class-only refusal gives way to Synastria's accept; other reasons of QuestGPS's stay
check("multi-class", A.CanTake(st, 3101) == true)
check("previous kept", select(2, A.CanTake(st, 33)) == R.PREVIOUS)
-- Quests in the log keep QuestGPS's reason
st.log[783] = Q.STATUS.INCOMPLETE
check("log kept", select(2, A.CanTake(st, 783)) == R.STATUS)
st.log[783] = nil
-- A made-up state (a route's follow-ups) only takes the turned-off verdict
local sim = { rewarded = {}, log = {}, level = 1, race = st.race, class = st.class, objectives = {} }
check("route state", select(2, A.CanTake(sim, 783)) == R.SERVER and select(2, A.CanTake(sim, 5261)) ~= R.DONE)
-- With the option off, QuestGPS decides alone
M.db.hideOff = false
check("option off", A.CanTake(st, 783) == true)
M.db.hideOff = true

-- Before Synastria's attune check exists, nothing is counted, so no zero is kept for later
local attuneHelper = CanAttuneItemHelper
CanAttuneItemHelper = nil
check("attunes wait for the API", M.ToAttune(7) == 0 and M.LeadsToAttune(7) == false)
CanAttuneItemHelper = attuneHelper
check("attunes counted once there", M.ToAttune(7) == 1)

-- A quest with a reward still to attune gets "(Attunable)" and a green ring; attuned or unattunable ones don't count
local text, ring = Q.QuestBadge(7)
check("attune badge", text:find("(Attunable)", 1, true) ~= nil and ring == M.ATTUNE, text)
check("no attune", Q.QuestBadge(33) == "" and M.ToAttune(33) == 0)
M.db.attuneRing = false
check("ring off", select(2, Q.QuestBadge(7)) == nil)
M.db.attuneRing = true
-- The route filter keeps only quests with attunes, when it's on
check("filter off", Q.Router.pickupFilters[1](33) == true)
M.db.attuneRoute = true
check("filter on", Q.Router.pickupFilters[1](33) == false and Q.Router.pickupFilters[1](7) == true)
-- A Threat Within has nothing to attune but opens Kobold Camp Cleanup, which does, so the route takes it too
check("chain kept", M.ToAttune(783) == 0 and Q.Router.pickupFilters[1](783) == true)
M.db.attuneRoute = false

-- Synastria's spawns place a giver QuestGPS has no record of, and a quest whose own starter can't be placed
-- takes Synastria's starter
Q.Data.quests[990100] = { "Custom Quest", 5, 1, 0, 12, 0, 0, 0, { 990002 } }
Q.Data.quests[990101] = { "Moved Quest", 5, 1, 0, 12, 0, 0, 0, { 990003 } }
-- At login the spawn data and Synastria's UI code aren't there yet, so nothing is filled or hooked; both happen
-- once the data is in, which a state change notices
local objLocLoaded = false
function Custom_IsObjLocLoaded() return objLocLoaded end
local hookedNames = {}
function hooksecurefunc(name) hookedNames[#hookedNames + 1] = name end
M.TryFillAll()
M.HookTeleport()
check("no fill before spawn data", Q.Data.npcs[990002] == nil and #hookedNames == 0)
objLocLoaded = true
function CustomTeleportDo() end
Q.Fire("QGPS_STATE_CHANGED")
check("teleport hooked once ready", hookedNames[1] == "CustomTeleportDo" and #hookedNames == 1)
M.TryFillAll()
local giver = Q.Data.npcs[990002]
check("custom giver placed", giver and giver[Q.NPC.NAME] == "Synastria Giver" and giver[Q.NPC.SPAWNS][0] ~= nil
    and giver[Q.NPC.QUEST_GIVER] == 1)
local starters = Q.Data.quests[990101][Q.Q.START_NPCS]
check("starter added", starters[2] == 990004 and #Q.Spawns.Unpack(Q.Data.npcs[990004][Q.NPC.SPAWNS][0]) == 4)
check("known spawns untouched", M.stats.spawnsAdded == 2, M.stats.spawnsAdded)
-- Filling runs once: a second try adds no starter twice
check("filled once", #starters == 2)

-- A quest picked up mid-session whose target only Synastria places: the markers are worked out again once it's placed
SPAWNS[990005] = { { 0, -8960, -160 } }
NAMES[990005] = "Synastria Target"
Q.Data.quests[990102] = { "Hunt Quest", 5, 1, 0, 12, 0, 0, 0, { 990002 }, [Q.Q.NPC_OBJECTIVES] = { { 990005, 1, 0 } } }
function Custom_IsObjLocLoaded() return true end
local markersChanged, realInvalidate = 0, Q.MapPins.Invalidate
Q.MapPins.Invalidate = function() markersChanged = markersChanged + 1 realInvalidate() end
st.log[990102] = Q.STATUS.INCOMPLETE
Q.Fire("QGPS_STATE_CHANGED")
local withPlacing = markersChanged
Q.Fire("QGPS_STATE_CHANGED")
local without = markersChanged - withPlacing
-- QuestGPS invalidates on every state change; placing a new spawn adds more, after the spawn is in
check("mid-session target placed", Q.Data.npcs[990005] ~= nil and withPlacing > without, withPlacing .. " vs " .. without)
Q.MapPins.Invalidate = realInvalidate
st.log[990102] = nil

-- Instant Windrider makes flights instant only while the perk is on
local flightHook = Q.Travel.flightTimeHooks[#Q.Travel.flightTimeHooks]
local perkOn = false
function GetPerkActive(id) return id == 806 and perkOn or nil end
check("flight timed", flightHook(90) == 90)
perkOn = true
check("instant windrider", flightHook(90) == 0)
perkOn = false

-- Warps: Westfall's is attuned and Thunder Bluff's learned, and both land where they were seen landing; Durotar's
-- isn't learned. The warp's zone is matched like Synastria's frame does it.
TPortData = {
    { index = 22, cat = 1, name = "Westfall", icon = 80589, map = "#" },
    { index = 36, cat = 2, name = "Thunder Bluff", icon = 80603, map = "#" },
    { index = 40, cat = 2, name = "Durotar", icon = 80607, map = "#" },
    { index = 21, cat = 1, name = "Stormwind City", icon = 80588, map = "$" },
}
local LEVELS = { [22] = 3, [36] = 1, [40] = 0, [21] = 1 }
-- Standing in Northshire, Elwynn
local elwynn = Q.Spawns.MapArea(31)
local zx, zy = Q.Spawns.ToZone(elwynn, -8933, -136)
function GetPlayerMapPosition() return zx, zy end
function GetCurrentMapAreaID() return 31 end
function GetCurrentMapZone() return 12 end
function GetCurrentMapDungeonLevel() return 0 end
function CustomHasTeleport(i) return LEVELS[i] or 0 end
local sent = {}
function NotifyServer(a, b, msg) sent[#sent + 1] = a .. ":" .. b .. ":" .. tostring(msg) end
function CustomTeleportDo(i) sent[#sent + 1] = "do:" .. i end
function GetSpellInfo(id) return "Warp spell " .. id end
check("warp zones", M.WarpArea(TPortData[1])[8] == "Westfall" and M.WarpArea(TPortData[2])[8] == "Thunder Bluff"
    and M.WarpArea(TPortData[4])[3] == "Stormwind", M.WarpArea(TPortData[4]) and M.WarpArea(TPortData[4])[3])
-- A warp isn't offered until it has been seen landing, attuned or not; a cast of its spell teaches where
check("attuned unknown", M.WarpOption(TPortData[1], 0) == nil)
check("learned unknown", M.WarpOption(TPortData[2], 1) == nil)
check("unlearned", M.WarpOption(TPortData[3], 1) == nil)
Q.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Warp spell 80589")
M.WarpLanded(-10500, 1050, 0)
local westfall = M.WarpOption(TPortData[1], 0)
check("attuned lands where seen", westfall and westfall.x == -10500 and westfall.label == "Warp to Westfall"
    and westfall.seconds > 10, westfall and westfall.x)
-- Casting it is Synastria's own warp, never one aimed at a point
westfall.cast()
check("attuned cast", sent[#sent] == "do:22" and #sent == 1, sent[#sent])
Q.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Warp spell 80603")
M.WarpLanded(-1280, 130, 1)
local bluff = M.WarpOption(TPortData[2], 1)
check("learned lands where seen", bluff and bluff.x == -1280 and bluff.y == 130, bluff and bluff.x)
bluff.cast()
check("learned cast", sent[#sent] == "do:36")
check("never aimed", not table.concat(sent, ","):find("11:3"))
-- The travel hook lists them, and not with Use Warps off
check("hook", #Q.Travel.Teleports(1, -1197, 26) == 1)
M.db.warps = false
check("warps off", #Q.Travel.Teleports(1, -1197, 26) == 0)
M.db.warps = true

-- The arrow's warp button: any learned warp into the zone, landing known or not; none for an unlearned one, and
-- none with Use Warps off
local _, durotarKey = M.WarpArea(TPortData[3])
local _, bluffKey = M.WarpArea(TPortData[2])
M.charDb.warpLandings[36] = nil
local short = Q.Travel.Shortcut(bluffKey)
check("shortcut without landing", short and short.label == "Warp to Thunder Bluff", short and short.label)
short.cast()
check("shortcut casts", sent[#sent] == "do:36")
check("no shortcut unlearned", Q.Travel.Shortcut(durotarKey) == nil)
M.db.warps = false
check("no shortcut warps off", Q.Travel.Shortcut(bluffKey) == nil)
M.db.warps = true

-- A warp cast from Synastria's own frame (CustomTeleportDo, hooked) is learned: the loading screen's long first
-- frame doesn't use up the watch, and the warp spell's own event arriving after the jump doesn't restart it
M.TeleportDone(40)
local tick = M.watch:GetScript("OnUpdate")
tick(M.watch, 45)
check("watch outlasts loading", M.watch:IsShown())
function GetCurrentMapAreaID() return 5 end
function GetPlayerMapPosition() return 0.5, 0.5 end
Q.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Warp spell 80607")
tick(M.watch, 0.1)
local durotar = M.charDb.warpLandings[40]
check("frame warp learned", durotar and durotar[1] == 1 and not M.watch:IsShown(), durotar and durotar[1])
function GetCurrentMapAreaID() return 31 end
function GetPlayerMapPosition() return zx, zy end

-- The solo queue is a way to Scarlet Monastery's Library door: queuing for the Library, unless it's locked or the
-- setting is off; somewhere that isn't a door gets nothing
local library = Q.Data.wings[189][4]
local qopt = M.QueueOption(library[5], library[6], library[7])
check("solo queue", qopt and qopt.label == "Queue for Scarlet Monastery - Library" and qopt.cast ~= nil, qopt and qopt.label)
check("not a door", M.QueueOption(0, -8933, -136) == nil)
LFGLockList = { [library[1]] = 1 }
check("locked queue", M.QueueOption(library[5], library[6], library[7]) == nil)
LFGLockList = nil
M.db.soloQueue = false
check("solo queue off", M.QueueOption(library[5], library[6], library[7]) == nil)
M.db.soloQueue = true

-- The options window has a Synastria page with the module's six settings
local page
for _, p in ipairs(Q.Options.PAGES) do
    if p.key == "synastria" then page = p end
end
local settings = {}
for _, s in ipairs(page and page.settings or {}) do
    if s.kind ~= "section" then settings[#settings + 1] = s end
end
check("options page", page and page.group == "Modules" and #settings == 6 and settings[1].get() == true)
-- Reset This Page puts the module's settings back to its defaults
M.db.attuneRing = false
for _, s in ipairs(settings) do s.reset() end
check("module reset", M.db.attuneRing == true and M.db.attuneRoute == false)
