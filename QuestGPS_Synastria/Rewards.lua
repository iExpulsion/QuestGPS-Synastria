local _, M = ...

-- Quest rewards the character can still attune, from Synastria's item source data: ItemLocGetObjAt(2, quest, i)
-- lists a quest's reward items. An item is still to attune when CanAttuneItemHelper says the character can attune
-- it and no variant of it is attuned yet, as Synastria Companion counts them.

local Q = M.Q

-- Whether the item source data and the attune check are both there yet; counts made before then would be kept
-- as zeros
function M.CanCount()
    return CanAttuneItemHelper ~= nil and ItemLocIsLoaded ~= nil and (ItemLocIsLoaded() or 0) > 0
end

local rewardItems = {}
function M.RewardItems(qid)
    local items = rewardItems[qid]
    if not items and M.CanCount() then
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
    if (not counts[qid] or now - countedAt[qid] > KEEP) and M.CanCount() then
        local n = 0
        for _, item in ipairs(M.RewardItems(qid)) do
            n = n + (M.StillToAttune(item) and 1 or 0)
        end
        counts[qid], countedAt[qid] = n, now
    end
    return counts[qid] or 0
end

-- The quests each quest opens: those naming it as a previous quest (done, or taken for a negative ID), and its
-- chain's next quest. Built once.
local opens
local function Opens(qid)
    if not opens then
        opens = {}
        local QF = Q.Q
        local function Link(from, to)
            opens[from] = opens[from] or {}
            table.insert(opens[from], to)
        end
        for id, q in pairs(Q.Data.quests) do
            for _, p in ipairs(q[QF.PREV] or {}) do
                Link(math.abs(p), id)
            end
            if (q[QF.NEXT_CHAIN] or 0) > 0 then
                Link(id, q[QF.NEXT_CHAIN])
            end
        end
    end
    return opens[qid] or {}
end

-- Whether a later quest is one the character's race can take
local function ForRace(qid)
    local q = Q.Data.quests[qid]
    local races = q and q[Q.Q.RACES] or 0
    return q ~= nil and (races <= 0 or bit.band(races, Q.Player.state.race or 0) ~= 0)
end

-- Whether a quest, or one further down the chains it opens, has a reward still to attune; kept for a minute like
-- the counts. A quest is marked false while its chain is followed, so loops end.
local leads, leadsAt = {}, {}
function M.LeadsToAttune(qid)
    local now = GetTime()
    if (leads[qid] == nil or now - leadsAt[qid] > KEEP) and M.CanCount() then
        leads[qid], leadsAt[qid] = false, now
        local found = M.ToAttune(qid) > 0
        for _, nextId in ipairs(Opens(qid)) do
            if not found and ForRace(nextId) then
                found = M.LeadsToAttune(nextId)
            end
        end
        leads[qid] = found
    end
    return leads[qid] or false
end

function M.ForgetAttunes()
    counts, countedAt = {}, {}
    leads, leadsAt = {}, {}
    opens = nil
end
table.insert(M.onReady, M.ForgetAttunes)

Q.AddQuestBadge(function(qid)
    local n = (M.db.attuneBadge or M.db.attuneRing) and M.ToAttune(qid) or 0
    local text = M.db.attuneBadge and n > 0 and ("|cff5fe36a(" .. (n > 1 and (n .. " ") or "") .. "Attunable)|r") or nil
    return text, M.db.attuneRing and n > 0 and M.ATTUNE or nil
end)

-- With Routes Only for Attunes, routes pick up quests with a reward to attune and the quests leading to them
Q.Router.AddPickupFilter(function(qid)
    return not M.db.attuneRoute or M.LeadsToAttune(qid)
end)

-- Synastria locks a faction at Exalted, where it can't be lowered: grinding its rival costs it nothing, so routes
-- take up the rival's quests too (the Gelkis and Magram centaurs, both to Exalted)
M.EXALTED = 42000
function M.RepLocked(_, value)
    return value >= M.EXALTED
end
if Q.Router.AddRepLock then
    Q.Router.AddRepLock(M.RepLocked)
end
