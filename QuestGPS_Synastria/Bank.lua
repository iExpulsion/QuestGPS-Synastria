local _, M = ...

-- The Resource Bank counts toward quest objectives and turn-ins take from it, so routes count it as held:
-- GetCustomGameData(13, item) is the banked count

local Q = M.Q

function M.BankCount(item)
    return GetCustomGameData and GetCustomGameData(13, item) or 0
end

Q.Router.AddHeldCount(M.BankCount)
