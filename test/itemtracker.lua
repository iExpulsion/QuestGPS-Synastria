-- Ctrl-click focusing from Synastria's Item Tracker (ItemHuntFrame): rows are wrapped when their tooltip shows, quest
-- rows get a hint, Ctrl-click focuses the chain's first step toward the quest that rewards the row's items (the
-- longest chain of those behind a pre-quest row) and again stops focusing, a plain click still reaches Synastria's
-- own handler, and other rows and other tooltips are left alone

local Q, M = NS, QuestGPSSynastria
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

-- Made-up chains: 899 -> 900 (a plain quest row), 899 -> 900 -> 950 -> 951 (rewards the items of a pre-quest row
-- for 900), 899 -> 900 -> 960 (another rewarding quest, a shorter branch), and 901 that QuestGPS can't lead to
local CHAINS = { [900] = { 899, 900 }, [951] = { 899, 900, 950, 951 }, [960] = { 899, 900, 960 } }
Q.Data.quests[951] = { "The Prize" }
local firstStep, chain = Q.ZoneQuests.FirstStep, Q.ZoneQuests.Chain
Q.ZoneQuests.FirstStep = function(_, id) return CHAINS[id] and CHAINS[id][1] or nil end
Q.ZoneQuests.Chain = function(_, id) return CHAINS[id] or { id } end
local ctrl = false
function IsControlKeyDown() return ctrl end
local printed
local print_ = Q.Print
Q.Print = function(msg) printed = msg end

local quest = Row(2, 900, content)
local pre = Row(2, 900, content, { 960, 951 })
local closed = Row(2, 901, content)
local vendor = Row(9, 1234, content)
local stranger = Row(2, 900, other)

-- a quest row's tooltip gets the focus hint, shown again to fit it
local tip = Tip(quest)
M.ItemTrackerTooltip(tip)
check("quest row hint", tip.lines[1] == "Ctrl-Click: Focus in QuestGPS" and tip.shows == 1, tip.lines[1])

-- a plain click still reaches Synastria's handler and focuses nothing
ctrl = false
quest.scripts.OnClick(quest, "LeftButton")
check("plain click to Item Tracker", quest.clicks == 1 and Q.Tracker.focus == nil)

-- Ctrl-click focuses the chain's first step, toward the row's quest, without Synastria's handler
ctrl = true
quest.scripts.OnClick(quest, "LeftButton")
check("ctrl-click focuses first step", Q.Tracker.focus == 899 and Q.Tracker.goal == 900 and quest.clicks == 1,
    Q.Tracker.focus)

-- while focused the hint says it stops, and Ctrl-click stops focusing
tip = Tip(quest)
M.ItemTrackerTooltip(tip)
check("focused quest hint", tip.lines[1] == "Ctrl-Click: Stop Focusing", tip.lines[1])
quest.scripts.OnClick(quest, "LeftButton")
check("ctrl-click again unfocuses", Q.Tracker.focus == nil)

-- a pre-quest row aims at the rewarding quest with the longest chain, and says which
check("goal is longest chain", M.ItemTrackerGoal(pre) == 951, M.ItemTrackerGoal(pre))
tip = Tip(pre)
M.ItemTrackerTooltip(tip)
check("pre-quest hint names reward quest", tip.lines[1] == "Ctrl-Click: Focus the Chain to The Prize", tip.lines[1])
pre.scripts.OnClick(pre, "LeftButton")
check("pre-quest row focuses the whole chain", Q.Tracker.focus == 899 and Q.Tracker.goal == 951, Q.Tracker.goal)

-- once focus has moved on along the chain, the row still reads as focused and Ctrl-click stops it
Q.Tracker.SetFocus(950, 951)
check("later step still focused", M.ItemTrackerHint(pre) == "Ctrl-Click: Stop Focusing", M.ItemTrackerHint(pre))
pre.scripts.OnClick(pre, "LeftButton")
check("pre-quest row unfocuses", Q.Tracker.focus == nil)

-- a quest QuestGPS can't lead to gets no hint, and Ctrl-click says so
tip = Tip(closed)
M.ItemTrackerTooltip(tip)
closed.scripts.OnClick(closed, "LeftButton")
check("unreachable quest", #tip.lines == 0 and Q.Tracker.focus == nil and printed ~= nil)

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
Q.Data.quests[951] = nil
Q.Tracker.SetFocus(nil)
