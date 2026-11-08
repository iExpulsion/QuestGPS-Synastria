local _, M = ...

-- Synastria's own say on whether a quest can be taken. Custom_GetQuestCanAccept(quest) returns 1 when it can, or a
-- negative code for why not; these codes were matched against QuestGPS's reasons across every quest in game.

local Q = M.Q
local R = Q.Availability.REASON

M.CODE_REASON = {
    [-2] = R.PREVIOUS, [-3] = R.DONE, [-4] = R.SERVER, [-6] = R.RACE, [-7] = R.CLASS, [-8] = R.LEVEL_HIGH,
    [-11] = R.EXCLUSIVE, [-13] = R.REPUTATION, [-14] = R.REPUTATION, [-21] = R.EVENT,
}

-- Synastria's code for a quest, or nil off Synastria
function M.Accept(id)
    return Custom_GetQuestCanAccept and Custom_GetQuestCanAccept(id)
end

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
