-- The Synastria module inside QuestGPS: the server's verdicts hide turned-off and done quests and let multi-class
-- quests through, attunable rewards get a badge, a ring and a route filter, Synastria's spawns place givers QuestGPS
-- can't and its requirements correct QuestGPS's, the auto-accept perk takes the route's quests, Instant Windrider
-- and warps speed up routes and focused quests, Resource Bank stock counts as held, and the options window gets a Synastria
-- page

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
-- Custom_GetQuestData's returns: qflags, data mask, races, classes, min and max level, exclusive group, next chain
-- quest, skill and points, min reputation faction and value. 990103 is a Horde quest, 990104 invalid, 990105 has
-- the server's own requirements (exclusive group -5 as an unsigned number), and 3101 keeps its paladin class mask.
local QUEST_DATA = {
    [990103] = { 6 }, [990104] = { 13 },
    [990105] = { 5, 0, 1101, 0, 10, 0, 4294967291, 990100, 0, 0, 72, 3000 },
    [3101] = { 5, 0, 0, 2 },
}
local VALID, NOTHING = { 5 }, {}
function Custom_GetQuestData(q) return unpack(QUEST_DATA[q] or (ACCEPT[q] ~= -4 and VALID) or NOTHING) end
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
-- On Synastria the module also waits for SynastriaSafeInvoke to call its global, with the quest data in or not
M.luaReady = false
check("waits for safe invoke", type(QuestGPSSynastria_OnReady) == "function" and not M.CheckReady())
-- /qgps debug map says whether the data is in, through QuestGPS's debug line hook
check("debug line", Q.debugLines[#Q.debugLines]() == "Synastria's quest data is in.")

-- Turned off and done quests are refused for Synastria's reasons, even where QuestGPS has a reason of its own
local _, why = A.CanTake(st, 783)
check("turned off", why == R.SERVER)
_, why = A.CanTake(st, 5261)
check("done", why == R.DONE)
-- A repeatable quest Synastria calls done once handed in (Fish in a Bucket) can still be taken
ACCEPT[5421] = -3
st.log[5386] = Q.STATUS.INCOMPLETE
check("repeatable not done", select(2, A.CanTake(st, 5421)) ~= R.DONE)
st.log[5386], ACCEPT[5421] = nil, nil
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
-- A Horde quest and an invalid one whose givers only Synastria places, and a quest with the server's requirements
Q.Data.quests[990103] = { "Horde Quest", 5, 1, 0, 12, 0, 0, 0, { 990006 } }
Q.Data.quests[990104] = { "Invalid Quest", 5, 1, 0, 12, 0, 0, 0, { 990007 } }
Q.Data.quests[990105] = { "Required Quest", 5, 1, 0, 12, 0, 0, 0, { 990002 } }
SPAWNS[990006], SPAWNS[990007] = { { 0, -8970, -170 } }, { { 0, -8980, -180 } }
-- A giver that only spawns during a game event (the Darkmoon Faire's barkers), which Synastria's spawns list too
Q.Data.quests[990106] = { "Event Quest", 5, 1, 0, 12, 0, 0, 0, { 990008 } }
Q.Data.npcs[990008] = { "Event Giver", nil, 1, 1, nil, 1 }
Q.Data.npcs[990008][Q.NPC.EVENT_SPAWNS] = { [71] = { [0] = "AAAAAA" } }
SPAWNS[990008] = { { 0, -8990, -190 } }
-- At login the spawn data and Synastria's UI code aren't there yet, so nothing is filled or hooked; both happen
-- once SynastriaSafeInvoke calls the module's global, not on a state change before it
local objLocLoaded = false
function Custom_IsObjLocLoaded() return objLocLoaded end
local hookedNames = {}
function hooksecurefunc(name) hookedNames[#hookedNames + 1] = name end
M.TryFillAll()
M.HookTeleport()
check("no fill before spawn data", Q.Data.npcs[990002] == nil and #hookedNames == 0)
objLocLoaded = true
function CustomTeleportDo() end
function ShouldAutoAcceptQuest(id, want) return want[id] end
local stockAutoAccept = ShouldAutoAcceptQuest
Q.Fire("QGPS_STATE_CHANGED")
check("state change waits for safe invoke", Q.Data.npcs[990002] == nil and #hookedNames == 0 and not M.isReady)
local realSoon, replanned = Q.Router.Soon, nil
Q.Router.Soon = function(_, force) replanned = force end
QuestGPSSynastria_OnReady()
Q.Router.Soon = realSoon
check("teleport hooked once ready", hookedNames[1] == "CustomTeleportDo" and #hookedNames == 1 and M.isReady)
-- the route is planned again once the warps are known, not first when the player moves
check("route replanned with warps", replanned == true)
M.TryFillAll()
local giver = Q.Data.npcs[990002]
check("custom giver placed", giver and giver[Q.NPC.NAME] == "Synastria Giver" and giver[Q.NPC.SPAWNS][0] ~= nil
    and giver[Q.NPC.QUEST_GIVER] == 1)
local starters = Q.Data.quests[990101][Q.Q.START_NPCS]
check("starter added", starters[2] == 990004 and #Q.Spawns.Unpack(Q.Data.npcs[990004][Q.NPC.SPAWNS][0]) == 4)
check("known spawns untouched", M.stats.spawnsAdded == 2, M.stats.spawnsAdded)
-- An event-only giver keeps its event spawns alone, so it shows only while the calendar runs its event
check("event giver untouched", Q.Data.npcs[990008][Q.NPC.SPAWNS] == nil)
-- Filling runs once: a second try adds no starter twice
check("filled once", #starters == 2)
-- Quests for the other faction and invalid ones aren't filled
check("faction and validity", Q.Data.npcs[990006] == nil and Q.Data.npcs[990007] == nil)

-- The server's nonzero requirements replace QuestGPS's; zeros leave its own alone
local QF = Q.Q
local req = Q.Data.quests[990105]
check("requirements copied", req[QF.RACES] == 1101 and req[QF.CLASSES] == 0 and req[QF.MIN_LEVEL] == 10
    and req[QF.MAX_LEVEL] == 0 and req[QF.MIN_REP_FACTION] == 72 and req[QF.MIN_REP_VALUE] == 3000)
-- An unsigned exclusive group reads as the negative one it is
check("signed group", req[QF.EXCLUSIVE] == -5, req[QF.EXCLUSIVE])
-- A new next chain quest lists this one as its previous chain quest
local prevChain = Q.Data.quests[990100][QF.PREV_CHAIN]
check("chain linked", req[QF.NEXT_CHAIN] == 990100 and prevChain and prevChain[#prevChain] == 990105)
-- The new minimum level is what refuses it now
check("requirements used", select(2, A.CanTake(st, 990105)) == R.LEVEL_LOW)
-- A paladin-only quest the server lists as paladin-only still passes for multi-class characters
check("multi-class after copy", Q.Data.quests[3101][QF.CLASSES] == 2 and A.CanTake(st, 3101) == true)
-- Quests left unfilled keep QuestGPS's own values
check("others untouched", Q.Data.quests[990103][QF.RACES] == 0 and M.stats.requirementsCopied >= 1)
-- A quest Synastria files for the other faction is refused for race though the server's accept says yes (it accepted
-- WANTED: Murkdeep!, an Alliance poster, for a Blood Elf), in a route's made-up state too; the faction's own pass
check("other faction refused", ACCEPT[990103] == nil and select(2, A.CanTake(st, 990103)) == R.RACE
    and select(2, A.CanTake(sim, 990103)) == R.RACE and M.OtherSide(990103) and not M.OtherSide(7))
-- A follow-up filed for both factions whose only earlier quest is the other faction's is refused for race too
-- (Buzzbox 411 after the Alliance's Buzzbox 827); one with an open earlier quest besides keeps its own reason
Q.Data.quests[990107] = { "After Horde Quest", 5, 1, 0, 12, 0, 0, 0, { 990006 } }
Q.Data.quests[990107][QF.PREV] = { 990103 }
Q.Data.quests[990108] = { "After Either", 5, 1, 0, 12, 0, 0, 0, { 990006 } }
Q.Data.quests[990108][QF.PREV] = { 990103, 7 }
check("barred chain", select(2, A.CanTake(st, 990107)) == R.RACE and select(2, A.CanTake(st, 990108)) == R.PREVIOUS,
    tostring(select(2, A.CanTake(st, 990108))))

-- Synastria's auto-accept takes the Item Tracker's quests as before, and quests the route picks up while the
-- option is on
check("auto-accept wrapped", ShouldAutoAcceptQuest ~= stockAutoAccept)
local want = { [33] = true }
local RT = Q.Router
RT.active, RT.route, RT.skipped = true, { { key = "p7", kind = "pickup", qid = 7 } }, {}
check("auto-accept tracker", ShouldAutoAcceptQuest(33, want) == true)
check("auto-accept route", ShouldAutoAcceptQuest(7, want) == true and not ShouldAutoAcceptQuest(5261, want))
M.db.autoAccept = false
check("auto-accept off", not ShouldAutoAcceptQuest(7, want) and ShouldAutoAcceptQuest(33, want) == true)
M.db.autoAccept = true
-- Route Quests Only takes the route's pickups and nothing from the Item Tracker; it does nothing while
-- Auto-Accept Route Quests is off
M.db.autoAcceptRouteOnly = true
check("route quests only", ShouldAutoAcceptQuest(7, want) == true and ShouldAutoAcceptQuest(33, want) == false)
M.db.autoAccept = false
check("route only needs auto-accept", ShouldAutoAcceptQuest(33, want) == true and not ShouldAutoAcceptQuest(7, want))
M.db.autoAccept, M.db.autoAcceptRouteOnly = true, false
-- Hooking again doesn't wrap the wrapper
local wrapped = ShouldAutoAcceptQuest
M.HookAutoAccept()
check("auto-accept wrapped once", ShouldAutoAcceptQuest == wrapped)
-- Another addon replacing the check outright (as ScootsSpeedrun does) is wrapped again within a second: its picks
-- still count, the route's are added, and Route Quests Only holds its picks back too
ShouldAutoAcceptQuest = function(id, list) return list[id] or id == 44 end
M.rehook:GetScript("OnUpdate")(M.rehook, 1)
check("rewrapped after replace", ShouldAutoAcceptQuest == wrapped and ShouldAutoAcceptQuest(44, want) == true
    and ShouldAutoAcceptQuest(7, want) == true)
M.db.autoAcceptRouteOnly = true
check("route only holds the other addon back", ShouldAutoAcceptQuest(44, want) == false)
M.db.autoAcceptRouteOnly = false
-- Holding QuestGPS's Hold to Skip key (Alt) takes nothing, the route's pickups and the other addon's picks alike
do
    local saved = IsAltKeyDown
    IsAltKeyDown = function() return 1 end
    check("skip key holds back", ShouldAutoAcceptQuest(7, want) == false and ShouldAutoAcceptQuest(44, want) == false
        and ShouldAutoAcceptQuest(33, want) == false)
    IsAltKeyDown = saved
end
-- The once-a-second check makes no garbage
local tick = M.rehook:GetScript("OnUpdate")
collectgarbage("collect")
collectgarbage("stop")
local rehookBefore = collectgarbage("count")
for _ = 1, 3600 do tick(M.rehook, 1) end
local rehookMade = collectgarbage("count") - rehookBefore
collectgarbage("restart")
check("rehook check makes none", rehookMade < 1, rehookMade)
-- Asked twice a second for every nearby quest, it makes no garbage
for _ = 1, 100 do ShouldAutoAcceptQuest(7, want) end
collectgarbage("collect")
collectgarbage("stop")
local before = collectgarbage("count")
for _ = 1, 7200 do
    ShouldAutoAcceptQuest(7, want)
    ShouldAutoAcceptQuest(8, want)
end
local made = collectgarbage("count") - before
collectgarbage("restart")
check("auto-accept makes none", made < 1, made)
RT.active, RT.route = false, {}

-- The item source data counts as loaded only for a positive ItemLocIsLoaded, as Synastria's own code reads it
function ItemLocIsLoaded() return -1 end
check("item data not loaded", not M.CanCount())
function ItemLocIsLoaded() return 14 end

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

-- A credit creature AzerothCore places by another source (Cold Hearted's prisoners) isn't placed from Synastria's spot
-- for it, where it's summoned once earned
SPAWNS[990009] = { { 0, -8970, -170 } }
Q.Data.quests[990110] = { "Credit Quest", 5, 1, 0, 12, 0, 0, 0, { 990002 },
    [Q.Q.NPC_OBJECTIVES] = { { 990009, 1, 0, 990002 } } }
st.log[990110] = Q.STATUS.INCOMPLETE
Q.Fire("QGPS_STATE_CHANGED")
check("credit creature left unplaced", Q.Data.npcs[990009] == nil)
st.log[990110] = nil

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
-- A learned warp never seen landing is offered as landing in the middle of its zone (marked estimated); an
-- unlearned one isn't offered; a cast of its spell teaches where it really lands
local function Middle(area) return (area[6] + area[7]) / 2, (area[4] + area[5]) / 2 end
local guess = M.WarpOption(TPortData[1], 0)
local wmx, wmy = Middle(M.WarpArea(TPortData[1]))
check("attuned unknown: zone middle", guess and guess.estimated and guess.x == wmx and guess.y == wmy)
local bluffGuess = M.WarpOption(TPortData[2], 1)
check("learned unknown: zone middle", bluffGuess and bluffGuess.estimated and bluffGuess.map == 1)
check("unlearned", M.WarpOption(TPortData[3], 1) == nil)
-- So a focused quest on another continent is reached by a learned warp before any landing is saved
check("other continent before any landing", #Q.Travel.Teleports(1, -1197, 26) >= 1)
Q.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Warp spell 80589")
M.WarpLanded(-10500, 1050, 0)
local westfall = M.WarpOption(TPortData[1], 0)
check("attuned lands where seen", westfall and westfall.x == -10500 and westfall.label == "Warp to Westfall"
    and westfall.seconds > 10 and not westfall.estimated, westfall and westfall.x)
-- Casting it is Synastria's own warp, never one aimed at a point
westfall.cast()
check("attuned cast", sent[#sent] == "do:22" and #sent == 1, sent[#sent])
Q.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Warp spell 80603")
M.WarpLanded(-1280, 130, 1)
local bluff = M.WarpOption(TPortData[2], 1)
check("learned lands where seen", bluff and bluff.x == -1280 and bluff.y == 130, bluff and bluff.x)
bluff.cast()
check("learned cast", sent[#sent] == "do:36")
-- A learned warp's landing is the fixed spot, kept for the account; an attuned one's may be the character's mark
check("learned landing account-wide", M.db.warpLandings[36] ~= nil and M.charDb.warpLandings[36] == nil)
check("attuned landing per character", M.charDb.warpLandings[22] ~= nil and M.db.warpLandings[22] == nil)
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
M.db.warpLandings[36] = nil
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
local durotar = M.Landings(40)[40]
check("frame warp learned", durotar and durotar[1] == 1 and not M.watch:IsShown(), durotar and durotar[1])
function GetCurrentMapAreaID() return 31 end
function GetPlayerMapPosition() return zx, zy end

-- The solo queue is a way to Scarlet Monastery's Library door: queuing for the Library, unless it's locked or the
-- setting is off; somewhere that isn't a door gets nothing
local library = Q.Data.wings[189][4]
local qopt = M.QueueOption(library[5], library[6], library[7])
check("solo queue", qopt and qopt.label == "Queue for Scarlet Monastery - Library" and qopt.cast ~= nil, qopt and qopt.label)
-- It's started wherever the player stands, so it needn't save time over a flight to be taken
check("queue needs no saving", qopt and qopt.saving == 0)
check("not a door", M.QueueOption(0, -8933, -136) == nil)
LFGLockList = { [library[1]] = 1 }
check("locked queue", M.QueueOption(library[5], library[6], library[7]) == nil)
LFGLockList = nil
M.db.soloQueue = false
check("solo queue off", M.QueueOption(library[5], library[6], library[7]) == nil)
M.db.soloQueue = true

-- A raid can't be queued for, only entered at its door: Molten Core's door gets no queue
local moltenCore = Q.Data.wings[409][1]
check("raid not queued", M.QueueOption(moltenCore[5], moltenCore[6], moltenCore[7]) == nil, moltenCore[2])

-- Blackrock Depths' two wings share a door: the queue is for the one the route goes there for. Upper Blackrock Spire, a
-- raid behind Lower's door, gets no queue for Lower.
local upper, ubrs = Q.Data.wings[230][2], Q.Data.wings[229][2]
local toUpper = M.QueueOption(upper[5], upper[6], upper[7], upper)
check("queue for the wing headed to", toUpper and toUpper.label == "Queue for Blackrock Depths - Upper City",
    toUpper and toUpper.label)
check("no queue for the raid's neighbor", M.QueueOption(ubrs[5], ubrs[6], ubrs[7], ubrs) == nil)

-- The options window has a Synastria page with the module's ten settings
local page
for _, p in ipairs(Q.Options.PAGES) do
    if p.key == "synastria" then page = p end
end
local settings = {}
for _, s in ipairs(page and page.settings or {}) do
    if s.kind ~= "section" then settings[#settings + 1] = s end
end
check("options page", page and page.group == "Modules" and #settings == 10 and settings[1].get() == true)
-- Reset This Page puts the module's settings back to its defaults
M.db.attuneRing, M.db.autoAccept = false, false
for _, s in ipairs(settings) do s.reset() end
check("module reset", M.db.attuneRing == true and M.db.attuneRoute == false and M.db.autoAccept == true)

-- Resource Bank stock counts as held for a quest not yet in the log, so a route plans no stop to gather it; a
-- quest in the log keeps following the log's own count
local bank = { [2318] = 12 }
GetCustomGameData = function(kind, id) return kind == 13 and bank[id] or 0 end
local leather = Q.Objectives.Targets(768)[1]
local fresh = { log = {} }
check("bank counts as held", Q.Router.Held(fresh, 768, leather) and Q.Router.HeldCount(2318) == 12)
bank[2318] = 11
check("too few banked", not Q.Router.Held(fresh, 768, leather))
bank[2318] = 12
check("log quest not held", not Q.Router.Held({ log = { [768] = Q.STATUS.INCOMPLETE } }, 768, leather))
GetCustomGameData = nil
check("no bank before the API", Q.Router.HeldCount(2318) == 0)

-- Loot the auto-send perk banks brings no BAG_UPDATE: Synastria's bank refresh is hooked once its UI code is
-- there, and a changed banked count of a log quest's item reads the log again
function UpdateResourceSummary() end
hookedNames = {}
M.HookBank()
M.HookBank()
check("bank refresh hooked once", hookedNames[1] == "UpdateResourceSummary" and #hookedNames == 1)
local readLog, reads = Q.Player.ReadLog, 0
Q.Player.ReadLog = function() reads = reads + 1 end
st.log[768] = Q.STATUS.INCOMPLETE
bank = { [2318] = 3 }
GetCustomGameData = function(kind, id) return kind == 13 and bank[id] or 0 end
M.BankChanged()
local first = reads
M.BankChanged()
bank[2318] = 4
M.BankChanged()
check("bank change rereads the log", first == 1 and reads == 2, first .. " " .. reads)
-- ...but plans the route again only when it finishes a stop, not on every refresh (each banked loot stuttered)
local soon, soons = Q.Router.Soon, 0
Q.Router.Soon = function() soons = soons + 1 end
M.BankChanged()
Q.Router.Soon = soon
check("bank refresh plans nothing", soons == 0, soons)

-- Reputation locks at Exalted on Synastria: with the Gelkis Exalted, the Magram side (Magram Alliance, 1367) is picked
-- up though Gelkis stands higher, and below Exalted it isn't
local rep = st.rep
st.rep = { [92] = 42999, [93] = -42000 }
local open = not Q.Router.RivalSide(1367)
st.rep[92] = 41000
local closed = Q.Router.RivalSide(1367)
st.rep = rep
check("exalted rival locked", open and closed)
Q.Player.ReadLog, st.log[768], GetCustomGameData = readLog, nil, nil

-- Synastria's own quests aren't in QuestGPS's data: one in the log (The Violet Hold: Test of Magic) gets a record
-- from the server's name and requirements, and its objective is the Violet Hold's door
QUEST_DATA[27012] = { 4, 0, 0, 0, 80 }
function Custom_GetQuestName(q) return q == 27012 and "The Violet Hold: Test of Magic" or nil end
st.log[27012] = Q.STATUS.INCOMPLETE
Q.Fire("QGPS_STATE_CHANGED")
local custom = Q.Data.quests[27012]
local t = Q.Objectives.Targets(27012)[1]
check("custom quest added", custom ~= nil and custom[Q.Q.NAME] == "The Violet Hold: Test of Magic"
    and custom[Q.Q.LEVEL] == 80 and custom[Q.Q.MIN_LEVEL] == 80 and M.stats.questsAdded == 1)
check("custom quest at the dungeon door", t ~= nil and t.kind == Q.Objectives.KIND.EXPLORE and t.point[1] == 571
    and t.point[2] == 5675 and t.point[3] == 481, t and table.concat(t.point, " "))
check("custom quest not escorting", not Q.Objectives.Escorting(st))
-- ...and a route through the zone the door is in has a stop there
do
    local zone, key = Q.Spawns.GuessZone(571, 5675, 481), nil
    for id, area in pairs(Q.Data.maps) do
        key = key or (area[1] == 571 and area[2] == zone and id + 1) or nil
    end
    local stop
    for _, s in ipairs(Q.Router.Build(st, Q.Spawns.MapArea(key), key, 5700, 600, {}, 27012)) do
        stop = stop or (s.qid == 27012 and s.kind == "objective" and s) or nil
    end
    check("custom quest stop at the door", stop ~= nil and math.abs(stop.x - 5675) < 1 and math.abs(stop.y - 481) < 1,
        stop and (stop.x .. " " .. stop.y) or ("zone " .. zone .. " key " .. tostring(key)))
end
-- ...and is added only once
Q.Fire("QGPS_STATE_CHANGED")
check("custom quest added once", M.stats.questsAdded == 1)
st.log[27012], Custom_GetQuestName = nil, nil

-- Every dungeon Synastria's own quest lines name finds its door; a name two instances share finds none
for _, title in ipairs({ "Ahn'kahet: Followup", "Drak'Tharon Keep: Followup", "Gundrak: Followup",
    "Halls of Lightning: Followup", "Halls of Reflection: Followup", "The Culling of Stratholme: Followup",
    "The Nexus: Followup", "The Violet Hold: Followup", "Trial of the Champion: Followup", "Utgarde Keep: Followup" }) do
    check("door for " .. title, M.DungeonDoor(title) ~= nil)
end
check("shared name finds no door", M.DungeonDoor("Tempest Keep: Followup") == nil
    and M.DungeonDoor("Hellfire Citadel: Followup") == nil and M.DungeonDoor("No Colon Here") == nil)
