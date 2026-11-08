local _, M = ...

-- Quest rewards the character can still attune, from Synastria's item source data: ItemLocGetObjAt(2, quest, i)
-- lists a quest's reward items. An item is still to attune when CanAttuneItemHelper says the character can attune
-- it and no variant of it is attuned yet, as Synastria Companion counts them.

local Q = M.Q

local rewardItems = {}
function M.RewardItems(qid)
    local items = rewardItems[qid]
    if not items and ItemLocIsLoaded and ItemLocIsLoaded() then
        items = {}
        for i = 1, ItemLocGetObjCount(2, qid) or 0 do
            local _, item = ItemLocGetObjAt(2, qid, i)
            items[#items + 1] = item
        end
        rewardItems[qid] = items
    end
    return items or {}
end

function M.StillToAttune(item)
    return (CanAttuneItemHelper(item) or 0) > 0 and not HasAttunedAnyVariantOfItem(item)
end

-- How many of a quest's rewards are still to attune. Attuning happens as the character plays, so counts are kept
-- for a minute.
local counts, countedAt = {}, {}
local KEEP = 60
function M.ToAttune(qid)
    local now = GetTime()
    if not counts[qid] or now - countedAt[qid] > KEEP then
        local n = 0
        if CanAttuneItemHelper then
            for _, item in ipairs(M.RewardItems(qid)) do
                n = n + (M.StillToAttune(item) and 1 or 0)
            end
        end
        counts[qid], countedAt[qid] = n, now
    end
    return counts[qid]
end

function M.ForgetAttunes()
    counts, countedAt = {}, {}
end

Q.AddQuestBadge(function(qid)
    local n = (M.db.attuneBadge or M.db.attuneRing) and M.ToAttune(qid) or 0
    local text = M.db.attuneBadge and n > 0 and ("|cff5fe36a(" .. (n > 1 and (n .. " ") or "") .. "Attunable)|r") or nil
    return text, M.db.attuneRing and n > 0 and M.ATTUNE or nil
end)

Q.Router.AddPickupFilter(function(qid)
    return not M.db.attuneRoute or M.ToAttune(qid) > 0
end)
