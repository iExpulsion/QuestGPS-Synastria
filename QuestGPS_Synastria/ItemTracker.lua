local _, M = ...

-- Ctrl-click on a quest in Synastria's Item Tracker (the list on screen, ItemHuntFrame) leads QuestGPS to the quest
-- that rewards the row's items: a chain route (Router.StartChain) through the quests before it, or a focus when
-- that quest is the only one left to do. A plain click still tracks it the server's way. A row for a pre-quest
-- names the pre-quest (cele.objId) and keeps the rewarding quests the server gave in cele.replacedId. The tracker's
-- rows are pooled by Synastria's own UI code and never named to addons, so each row's click is wrapped the first time
-- its tooltip shows, which every click follows.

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

-- Whether quest `goal` has quests to do before it, so it gets a chain route rather than a focus
function M.ItemTrackerChained(goal)
    return goal ~= nil and #Q.ZoneQuests.Chain(Q.Player.state, goal) > 1
end

-- Whether QuestGPS leads to row quest `id` or goal `goal` now: "route" for a chain route to the goal, "focus" for a
-- focus on either (or a step of the goal's chain), else nil
function M.ItemTrackerLeading(id, goal)
    local T, RT = Q.Tracker, Q.Router
    local route = RT.active and goal ~= nil and RT.goal == goal
    local focus = T.focus ~= nil and (T.focus == id or T.focus == goal or (goal ~= nil and T.goal == goal))
    return (route and "route") or (focus and "focus") or nil
end

function M.ItemTrackerFocus(row)
    local id, goal = M.ItemTrackerQuest(row), M.ItemTrackerGoal(row)
    local leading = M.ItemTrackerLeading(id, goal)
    if leading == "route" then
        Q.Router.Stop()
    elseif leading == "focus" then
        Q.Tracker.SetFocus(nil)
    elseif M.ItemTrackerChained(goal) then
        Q.Router.StartChain(goal)
    elseif goal then
        Q.Tracker.SetFocus(goal)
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
    local leading = goal and M.ItemTrackerLeading(id, goal)
    local quest = goal and M.ItemTrackerChained(goal) and Q.Data.quests[goal]
    return (leading == "route" and "Ctrl-Click: Stop Route") or (leading == "focus" and "Ctrl-Click: Stop Focusing")
        or (quest and ("Ctrl-Click: Route the Chain to " .. quest[Q.Q.NAME]))
        or (goal and "Ctrl-Click: Focus in QuestGPS") or nil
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
