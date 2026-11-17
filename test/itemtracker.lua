-- Ctrl-click from Synastria's Item Tracker (ItemHuntFrame): rows are wrapped when their tooltip shows, quest rows get
-- a hint, Ctrl-click on a quest with others before it starts a chain route to the quest that rewards the row's items
-- (the longest chain of those behind a pre-quest row) and again stops it, a quest with none before it is focused
-- instead, a plain click still reaches Synastria's own handler, and other rows and other tooltips are left alone

local Q, M = NS, QuestGPSSynastria
local RT, T = Q.Router, Q.Tracker
local content = CreateFrame("Frame", "ItemHuntFrame-Content")
local other = CreateFrame("Frame")

local function Row(srcType, objId, parent, replaced)
    local row = CreateFrame("Button")
    row.cele = { srcType = srcType, objId = objId, replacedId = replaced }
    row.GetParent = function() return parent end
    row.clicks = 0
    row:SetScript("OnClick", function(self) self.clicks = self.clicks + 1 end)
    return row
end

local function Tip(owner)
    local tip = { lines = {}, shows = 0 }
    function tip:GetOwner() return owner end
    function tip:AddLine(text) self.lines[#self.lines + 1] = text end
    function tip:Show() self.shows = self.shows + 1 end
    return tip
end

-- Made-up chains: 902 alone; 899 -> 900; 899 -> 900 -> 950 -> 951 (rewards the items of a pre-quest row for 900);
-- 899 -> 900 -> 960 (another rewarding quest, a shorter branch); 901 QuestGPS can't lead to. Chain routes are
-- QuestGPS's own (its tests cover them); here they only record what was asked.
local CHAINS = { [902] = { 902 }, [900] = { 899, 900 }, [951] = { 899, 900, 950, 951 }, [960] = { 899, 900, 960 } }
Q.Data.quests[900], Q.Data.quests[951] = { "The Step" }, { "The Prize" }
local firstStep, chain = Q.ZoneQuests.FirstStep, Q.ZoneQuests.Chain
local startChain, stop = RT.StartChain, RT.Stop
Q.ZoneQuests.FirstStep = function(_, id) return CHAINS[id] and CHAINS[id][1] or nil end
Q.ZoneQuests.Chain = function(_, id) return CHAINS[id] or { id } end
RT.StartChain = function(goal) RT.active, RT.goal = true, goal return true end
RT.Stop = function() RT.active, RT.goal = false, nil end
local ctrl = false
function IsControlKeyDown() return ctrl end
local printed
local print_ = Q.Print
Q.Print = function(msg) printed = msg end

local single = Row(2, 902, content)
local quest = Row(2, 900, content)
local pre = Row(2, 900, content, { 960, 951 })
local closed = Row(2, 901, content)
local vendor = Row(9, 1234, content)
local stranger = Row(2, 900, other)

-- a quest alone gets the focus hint, shown again to fit it
local tip = Tip(single)
M.ItemTrackerTooltip(tip)
check("single quest hint", tip.lines[1] == "Ctrl-Click: Focus in QuestGPS" and tip.shows == 1, tip.lines[1])

-- a plain click still reaches Synastria's handler and leads nowhere
ctrl = false
single.scripts.OnClick(single, "LeftButton")
check("plain click to Item Tracker", single.clicks == 1 and T.focus == nil and not RT.active)

-- Ctrl-click focuses a quest alone, without Synastria's handler; again stops focusing
ctrl = true
single.scripts.OnClick(single, "LeftButton")
check("ctrl-click focuses single quest", T.focus == 902 and not RT.active and single.clicks == 1, T.focus)
tip = Tip(single)
M.ItemTrackerTooltip(tip)
check("focused quest hint", tip.lines[1] == "Ctrl-Click: Stop Focusing", tip.lines[1])
single.scripts.OnClick(single, "LeftButton")
check("ctrl-click again unfocuses", T.focus == nil)

-- a quest with one before it routes the chain to itself
tip = Tip(quest)
M.ItemTrackerTooltip(tip)
check("chain hint", tip.lines[1] == "Ctrl-Click: Route the Chain to The Step", tip.lines[1])
quest.scripts.OnClick(quest, "LeftButton")
check("ctrl-click starts chain route", RT.active and RT.goal == 900 and T.focus == nil, RT.goal)
quest.scripts.OnClick(quest, "LeftButton")
check("ctrl-click again stops route", not RT.active and RT.goal == nil)

-- a pre-quest row routes to the rewarding quest with the longest chain, and says which
check("goal is longest chain", M.ItemTrackerGoal(pre) == 951, M.ItemTrackerGoal(pre))
tip = Tip(pre)
M.ItemTrackerTooltip(tip)
check("pre-quest hint names reward quest", tip.lines[1] == "Ctrl-Click: Route the Chain to The Prize", tip.lines[1])
pre.scripts.OnClick(pre, "LeftButton")
check("pre-quest row routes the whole chain", RT.active and RT.goal == 951, RT.goal)
tip = Tip(pre)
M.ItemTrackerTooltip(tip)
check("routed row hint stops", tip.lines[1] == "Ctrl-Click: Stop Route", tip.lines[1])
pre.scripts.OnClick(pre, "LeftButton")
check("pre-quest row stops route", not RT.active)

-- a quest QuestGPS can't lead to gets no hint, and Ctrl-click says so
tip = Tip(closed)
M.ItemTrackerTooltip(tip)
closed.scripts.OnClick(closed, "LeftButton")
check("unreachable quest", #tip.lines == 0 and T.focus == nil and not RT.active and printed ~= nil)

-- a vendor row is wrapped but Ctrl-click passes through to Synastria's handler
tip = Tip(vendor)
M.ItemTrackerTooltip(tip)
vendor.scripts.OnClick(vendor, "LeftButton")
check("vendor row passes through", #tip.lines == 0 and vendor.clicks == 1)

-- a row outside the Item Tracker is never touched
local before = stranger.scripts.OnClick
tip = Tip(stranger)
M.ItemTrackerTooltip(tip)
check("other tooltips untouched", #tip.lines == 0 and stranger.scripts.OnClick == before)

ctrl = false
Q.ZoneQuests.FirstStep, Q.ZoneQuests.Chain, Q.Print = firstStep, chain, print_
RT.StartChain, RT.Stop = startChain, stop
Q.Data.quests[900], Q.Data.quests[951] = nil, nil
T.SetFocus(nil)
