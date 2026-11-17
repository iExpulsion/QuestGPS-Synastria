-- Ctrl-click focusing from Synastria's Item Tracker (ItemHuntFrame): rows are wrapped when their tooltip shows,
-- quest rows get a hint, Ctrl-click focuses the chain's first step (and again stops focusing), a plain click still
-- reaches Synastria's own handler, and other rows and other tooltips are left alone

local Q, M = NS, QuestGPSSynastria
local content = CreateFrame("Frame", "ItemHuntFrame-Content")
local other = CreateFrame("Frame")

local function Row(srcType, objId, parent)
    local row = CreateFrame("Button")
    row.cele = { srcType = srcType, objId = objId }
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

-- quest 900 leads on from 899, which the character can take now; 901 is one QuestGPS can't lead to
local firstStep = Q.ZoneQuests.FirstStep
Q.ZoneQuests.FirstStep = function(_, id) return id == 900 and 899 or nil end
local ctrl = false
function IsControlKeyDown() return ctrl end
local printed
local print_ = Q.Print
Q.Print = function(msg) printed = msg end

local quest = Row(2, 900, content)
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

-- Ctrl-click focuses the chain's first step, toward the tracker's quest, without Synastria's handler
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
Q.ZoneQuests.FirstStep, Q.Print = firstStep, print_
Q.Tracker.SetFocus(nil)
