-- The Synastria module inside QuestGPS: the server's verdicts hide turned-off and done quests and let multi-class
-- quests through, attunable rewards get a badge, a ring and a route filter, the Item Tracker menu item tracks a
-- quest's targets, Synastria's spawns place givers QuestGPS can't, and the options window gets a Synastria page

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
local tracked = {}
function QuickTrackMapMarker(t, id) tracked[#tracked + 1] = t .. ":" .. id end

local st = Q.Player.state
st.level, st.race, st.class = 1, Q.RACE_BIT.Human, Q.CLASS_BIT.WARRIOR
st.rewarded, st.log, st.objectives = {}, {}, {}

-- Until Synastria's quest data comes in, no quest reads as turned off, so QuestGPS decides alone
local questData = Custom_GetQuestData
Custom_GetQuestData = function() return nil end
check("waits for data", select(2, A.CanTake(st, 783)) ~= R.SERVER and not M.Ready())
Custom_GetQuestData = questData
check("data in", M.Ready())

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

-- Track in Item Tracker sends the kobolds of Kobold Camp Cleanup, then its turn-in once it's done
st.log[7] = Q.STATUS.INCOMPLETE
st.objectives[7] = { { text = "Kobold Vermin slain: 2/8", type = "monster", done = false } }
st.entries = { [7] = { index = 1, title = "Kobold Camp Cleanup", level = 2, header = "Elwynn Forest" } }
local hook = Q.TrackerFrame.menuHooks[1]
local item = hook(7)
check("menu item", item and item.text == "Track in Item Tracker")
item.action()
check("tracks kobolds", tracked[1] == "0:6", tracked[1])
st.log[7] = Q.STATUS.COMPLETE
check("tracks turn-in", M.TrackTargets(7)[1][1] == 0 and M.TrackTargets(7)[1][2] == 197)

-- Synastria's spawns place a giver QuestGPS has no record of, and a quest whose own starter can't be placed
-- takes Synastria's starter
Q.Data.quests[990100] = { "Custom Quest", 5, 1, 0, 12, 0, 0, 0, { 990002 } }
Q.Data.quests[990101] = { "Moved Quest", 5, 1, 0, 12, 0, 0, 0, { 990003 } }
M.FillAll()
local giver = Q.Data.npcs[990002]
check("custom giver placed", giver and giver[Q.NPC.NAME] == "Synastria Giver" and giver[Q.NPC.SPAWNS][0] ~= nil
    and giver[Q.NPC.QUEST_GIVER] == 1)
local starters = Q.Data.quests[990101][Q.Q.START_NPCS]
check("starter added", starters[2] == 990004 and #Q.Spawns.Unpack(Q.Data.npcs[990004][Q.NPC.SPAWNS][0]) == 4)
check("known spawns untouched", M.stats.spawnsAdded == 2, M.stats.spawnsAdded)

-- The options window has a Synastria page with the module's four settings
local page
for _, p in ipairs(Q.Options.PAGES) do
    if p.key == "synastria" then page = p end
end
local settings = {}
for _, s in ipairs(page and page.settings or {}) do
    if s.kind ~= "section" then settings[#settings + 1] = s end
end
check("options page", page and page.group == "Other" and #settings == 4 and settings[1].get() == true)
-- Reset This Page puts the module's settings back to its defaults
M.db.attuneRing = false
for _, s in ipairs(settings) do s.reset() end
check("module reset", M.db.attuneRing == true and M.db.attuneRoute == false)
