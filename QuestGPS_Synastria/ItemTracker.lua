local _, M = ...

-- Ctrl-click on a quest in Synastria's Item Tracker (the list on screen, ItemHuntFrame) focuses QuestGPS on the quest
-- that rewards the row's items, by way of its chain's first step still to do; a plain click still tracks it the
-- server's way. A row for a pre-quest names the pre-quest (cele.objId) and keeps the rewarding quests the server gave
-- in cele.replacedId. The tracker's rows are pooled by Synastria's own UI code and never named to addons, so each
-- row's click is wrapped the first time its tooltip shows, which every click follows.

local Q = M.Q

M.ITEM_TRACKER_QUEST = 2

local original = {}
local adding = false

-- The quest Item Tracker row `row` names, nil for a creature, vendor or anything else
function M.ItemTrackerQuest(row)
    local cele = row.cele
    local id = cele and cele.srcType == M.ITEM_TRACKER_QUEST and cele.objId
    return id and id > 0 and id or nil
end

-- The quest to focus as the goal for row `row`: of the row's quest and the rewarding quests behind it, the one with
-- the longest chain QuestGPS can lead this character through (a chain through the others reaches them on the way),
-- the first listed on a tie; nil when it can lead to none
function M.ItemTrackerGoal(row)
    local state, ZQ = Q.Player.state, Q.ZoneQuests
    local id = M.ItemTrackerQuest(row)
    local best, bestLength = nil, 0
    for i = 0, #(id and row.cele.replacedId or {}) do
        local quest = i == 0 and id or row.cele.replacedId[i]
        local length = ZQ.FirstStep(state, quest) and #ZQ.Chain(state, quest) or 0
        if length > bestLength then
            best, bestLength = quest, length
        end
    end
    return best
end

-- Whether QuestGPS is focused on goal `goal`, or on a step of its chain, or on row quest `id` itself
function M.ItemTrackerFocused(id, goal)
    local T = Q.Tracker
    return T.focus ~= nil and (T.focus == id or T.focus == goal or (goal ~= nil and T.goal == goal))
end

function M.ItemTrackerFocus(row)
    local id, goal = M.ItemTrackerQuest(row), M.ItemTrackerGoal(row)
    if M.ItemTrackerFocused(id, goal) then
        Q.Tracker.SetFocus(nil)
    elseif goal then
        Q.Tracker.SetFocus(Q.ZoneQuests.FirstStep(Q.Player.state, goal), goal)
    else
        Q.Print("This quest isn't one QuestGPS can lead this character to.")
    end
end

local function Click(row, button)
    if IsControlKeyDown() and M.ItemTrackerQuest(row) then
        M.ItemTrackerFocus(row)
    elseif original[row] then
        original[row](row, button)
    end
end

-- Item Tracker row `owner`, or nil when the tooltip belongs to anything else
function M.ItemTrackerRow(owner)
    local content = _G["ItemHuntFrame-Content"]
    return content and owner and owner.cele and owner.GetParent and owner:GetParent() == content and owner or nil
end

function M.ItemTrackerHint(row)
    local id = M.ItemTrackerQuest(row)
    local goal = id and M.ItemTrackerGoal(row)
    local quest = goal and goal ~= id and Q.Data.quests[goal]
    return id and (M.ItemTrackerFocused(id, goal) and "Ctrl-Click: Stop Focusing"
        or quest and ("Ctrl-Click: Focus the Chain to " .. quest[Q.Q.NAME])
        or goal and "Ctrl-Click: Focus in QuestGPS") or nil
end

function M.ItemTrackerTooltip(tip)
    local row = not adding and M.ItemTrackerRow(tip:GetOwner())
    local hint = row and M.ItemTrackerHint(row)
    if row and not original[row] then
        original[row] = row:GetScript("OnClick") or false
        row:SetScript("OnClick", Click)
    end
    if hint then
        adding = true
        tip:AddLine(hint, 1, 0.82, 0)
        tip:Show()
        adding = false
    end
end

hooksecurefunc(GameTooltip, "Show", M.ItemTrackerTooltip)
