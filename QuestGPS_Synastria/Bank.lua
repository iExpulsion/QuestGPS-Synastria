local _, M = ...

-- The Resource Bank counts toward quest objectives and turn-ins take from it, so routes count it as held:
-- GetCustomGameData(13, item) is the banked count. Loot the auto-send perk banks brings no BAG_UPDATE, so
-- UpdateResourceSummary, which runs whenever the bank's data refreshes, stands in for one.

local Q = M.Q

function M.BankCount(item)
    return GetCustomGameData and GetCustomGameData(13, item) or 0
end

Q.Router.AddHeldCount(M.BankCount)

function M.BankChanged()
    Q.Objectives.CheckMakers(Q.Player.state)
    Q.Router.Soon()
end

-- UpdateResourceSummary is defined by Synastria's own UI code, so it's hooked once the module is ready
local hooked = false
function M.HookBank()
    if not hooked and UpdateResourceSummary then
        hooked = true
        hooksecurefunc("UpdateResourceSummary", M.BankChanged)
    end
end
table.insert(M.onReady, M.HookBank)
