local _, M = ...

-- Synastria's own say on whether a quest can be taken. Custom_GetQuestCanAccept(quest) returns 1 when it can, or a
-- negative code for why not; these codes were matched against QuestGPS's reasons across every quest in game.

local Q = M.Q
local R = Q.Availability.REASON

M.CODE_REASON = {
    [-2] = R.PREVIOUS, [-3] = R.DONE, [-4] = R.SERVER, [-6] = R.RACE, [-7] = R.CLASS, [-8] = R.LEVEL_HIGH,
    [-11] = R.EXCLUSIVE, [-13] = R.REPUTATION, [-14] = R.REPUTATION, [-21] = R.EVENT,
}

-- Whether Synastria's quest data has come in: it arrives after login, and until then every quest reads as off. It
-- has when the server knows any of a few starter quests (Northshire, Valley of Trials, Coldridge, Deathknell,
-- Shadowglen, Red Cloud Mesa, Sunstrider Isle, Ammen Vale, and the Death Knight start), which can't all be off.
M.READY_PROBES = { 783, 4641, 179, 363, 456, 747, 8325, 9279, 12593 }
local ready = false
function M.Ready()
    if not ready then
        for _, id in ipairs(M.READY_PROBES) do
            ready = ready or (Custom_GetQuestData and Custom_GetQuestData(id)) ~= nil
        end
    end
    return ready
end

-- Synastria's code for a quest, or nil off Synastria and until its quest data has come in
function M.Accept(id)
    return Custom_GetQuestCanAccept and M.Ready() and Custom_GetQuestCanAccept(id)
end

-- Once the data comes in, the module's onReady functions run and markers, routes and the tracker are worked out
-- again with it. A state change or a check every two seconds after login notices; the check stops once it has.
M.onReady = {}
local wasReady = false
function M.CheckReady()
    if not wasReady and M.Ready() then
        wasReady = true
        for _, fn in ipairs(M.onReady) do
            fn()
        end
        M.Changed()
    end
    return wasReady
end

Q.On("QGPS_STATE_CHANGED", M.CheckReady)
Q.AddDebugLine(function()
    return M.Ready() and "Synastria's quest data is in." or "Synastria's quest data hasn't come in yet."
end)

local waiting = CreateFrame("Frame")
waiting:Hide()
local sinceCheck = 0
waiting:SetScript("OnUpdate", function(self, elapsed)
    sinceCheck = sinceCheck + elapsed
    if sinceCheck >= 2 then
        sinceCheck = 0
        if M.CheckReady() then
            self:Hide()
        end
    end
end)
Q.On("PLAYER_LOGIN", function() waiting:Show() end)

-- QuestGPS's reason, corrected by Synastria's verdict:
-- - quests in the log keep QuestGPS's reason, which knows them better;
-- - turned off (-4) and done (-3) always win: those are Synastria's own facts;
-- - other refusals stand in for QuestGPS's "can take" (its own reason stays when it has one, since it's more
--   precise, and drives the upcoming and low-level markers);
-- - an accept lets through quests QuestGPS refused for class only: Synastria characters can have several.
-- Routes ask about made-up states (follow-ups after planned turn-ins), where Synastria's verdict, which knows only
-- the real one, applies just for turned-off quests.
function M.Verdict(state, id, reason)
    local code = M.db.hideOff and reason ~= R.STATUS and M.Accept(id)
    local out = reason
    if code and state ~= Q.Player.state then
        out = code == -4 and R.SERVER or reason
    elseif code and code > 0 then
        out = reason ~= R.CLASS and reason or nil
    elseif code == -4 or code == -3 then
        out = M.CODE_REASON[code]
    elseif code and not reason then
        out = M.CODE_REASON[code] or R.SERVER
    end
    return out
end

Q.Availability.AddVerdict(M.Verdict)
