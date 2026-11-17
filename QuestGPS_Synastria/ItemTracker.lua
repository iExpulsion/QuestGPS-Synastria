local _, M = ...

-- Ctrl-click on a quest in Synastria's Item Tracker (the list on screen, ItemHuntFrame) focuses QuestGPS on it, or on
-- the first quest of its chain still to do; a plain click still tracks it the server's way. The tracker's rows are
-- pooled by Synastria's own UI code and never named to addons, so each row's click is wrapped the first time its
-- tooltip shows, which every click follows.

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

-- Whether QuestGPS is focused on tracker quest `id`, or on a step of its chain
function M.ItemTrackerFocused(id)
    local T = Q.Tracker
    return T.focus ~= nil and (T.focus == id or T.goal == id)
end

function M.ItemTrackerFocus(id)
    local focused = M.ItemTrackerFocused(id)
    local step = not focused and Q.ZoneQuests.FirstStep(Q.Player.state, id)
    if focused then
        Q.Tracker.SetFocus(nil)
    elseif step then
        Q.Tracker.SetFocus(step, id)
    else
        Q.Print("This quest isn't one QuestGPS can lead this character to.")
    end
end

local function Click(row, button)
    local id = IsControlKeyDown() and M.ItemTrackerQuest(row)
    if id then
        M.ItemTrackerFocus(id)
    elseif original[row] then
        original[row](row, button)
    end
end

-- Item Tracker row `owner`, or nil when the tooltip belongs to anything else
function M.ItemTrackerRow(owner)
    local content = _G["ItemHuntFrame-Content"]
    return content and owner and owner.cele and owner.GetParent and owner:GetParent() == content and owner or nil
end

function M.ItemTrackerTooltip(tip)
    local row = not adding and M.ItemTrackerRow(tip:GetOwner())
    local id = row and M.ItemTrackerQuest(row)
    local hint = id and (M.ItemTrackerFocused(id) and "Ctrl-Click: Stop Focusing"
        or Q.ZoneQuests.FirstStep(Q.Player.state, id) and "Ctrl-Click: Focus in QuestGPS")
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
