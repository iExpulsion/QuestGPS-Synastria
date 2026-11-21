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

-- Once the data is in, the module's onReady functions run once and markers, routes and the tracker are worked out
-- again with it. On Synastria that waits for SynastriaSafeInvoke too: Synastria's own Lua (CustomTeleportDo,
-- CanAttuneItemHelper, ShouldAutoAcceptQuest) and its data flags come in a different order on a login and a
-- /reload, and the safe invoke is the one moment both are there. A state change, or a check every two seconds
-- while waiting, notices the rest.
M.onReady = {}
M.luaReady = SynastriaSafeInvoke == nil
M.isReady = false
function M.CheckReady()
    if not M.isReady and M.luaReady and M.db and M.Ready() then
        M.isReady = true
        for _, fn in ipairs(M.onReady) do
            fn()
        end
        M.Changed()
        -- the warps are known now: a route planned before them is planned again with them
        Q.RouteView.TravelChanged()
        Q.Router.Soon(nil, true)
    end
    return M.isReady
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
M.waiting = waiting

function QuestGPSSynastria_OnReady()
    M.luaReady = true
    if not M.CheckReady() then
        waiting:Show()
    end
end
if SynastriaSafeInvoke then
    SynastriaSafeInvoke("QuestGPSSynastria_OnReady")
else
    Q.On("PLAYER_LOGIN", function() waiting:Show() end)
end

-- QuestGPS's reason, corrected by Synastria's verdict:
-- - quests in the log keep QuestGPS's reason, which knows them better;
-- - turned off (-4) and done (-3) always win: those are Synastria's own facts. Done doesn't count for a repeatable
--   quest: Synastria says done for Fish in a Bucket (5421) once it's handed in, though it can be handed in again;
-- - other refusals stand in for QuestGPS's "can take" (its own reason stays when it has one, since it's more
--   precise, and drives the upcoming and low-level markers);
-- - an accept lets through quests QuestGPS refused for class only: Synastria characters can have several.
-- Routes ask about made-up states (follow-ups after planned turn-ins), where Synastria's verdict, which knows only
-- the real one, applies just for turned-off quests.
-- A quest Synastria files for the other faction is refused for race, whatever Custom_GetQuestCanAccept says (it
-- accepts WANTED: Murkdeep!, 4740, qflags 5, an Alliance poster in Auberdine, for a Blood Elf), and so is one whose
-- earlier quests are all barred that way (Buzzbox 411 after the Alliance's Buzzbox 827)
function M.Verdict(state, id, reason)
    local q = Q.Data.quests[id]
    local repeats = q ~= nil and bit.band(q[Q.Q.FLAGS] or 0, Q.QF.REPEATABLE) ~= 0
    local accept = M.db.hideOff and reason ~= R.STATUS and M.Accept(id)
    local code = not (repeats and accept == -3) and accept
    local out = reason
    if reason ~= R.STATUS and M.Barred(id) then
        out = R.RACE
    elseif code and state ~= Q.Player.state then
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

-- Custom_GetQuestData(quest) returns qflags (1 an Alliance quest, 2 a Horde quest, neither or both for anyone; 8
-- invalid), a data mask, then the server's requirements; nil for a quest turned off
local band = bit.band
local SIDE = { Alliance = 1, Horde = 2 }

function M.ForPlayer(qflags)
    local faction = band(qflags, 3)
    return band(qflags, 8) == 0 and (faction == 0 or band(faction, SIDE[UnitFactionGroup("player")] or 3) ~= 0)
end

-- Whether Synastria files the quest for the other faction only, kept per quest once its data is in (a faction never
-- changes, and the verdict is asked often)
local otherSide = {}
function M.OtherSide(id)
    local known = otherSide[id]
    if known == nil and M.Ready() and Custom_GetQuestData then
        local qflags = Custom_GetQuestData(id)
        local faction = qflags and band(qflags, 3) or 0
        known = faction ~= 0 and band(faction, SIDE[UnitFactionGroup("player")] or 3) == 0
        otherSide[id] = known
    end
    return known or false
end

-- Where the requirements after the data mask go in QuestGPS's quest records, in the order the server returns
-- them. The maximum reputations that follow are left alone: QuestGPS keeps two kinds of pair in one list.
local QF = Q.Q

-- Whether the quest is the other faction's, or every earlier quest it needs is barred in turn (any one of a quest's
-- earlier quests opens it), kept per quest once Synastria's data is in
local barred, NONE = {}, {}
M.BARRED_DEPTH = 10
local function Barred(id, depth)
    local known = barred[id]
    if known == nil then
        local q = Q.Data.quests[id]
        local prev = q and q[QF.PREV]
        known = M.OtherSide(id)
        local chained = not known and prev ~= nil and #prev > 0 and depth < M.BARRED_DEPTH
        for _, p in ipairs(chained and prev or NONE) do
            chained = chained and Barred(math.abs(p), depth + 1)
        end
        known = known or chained
        -- a quest's own answer is kept; one cut short by the depth limit isn't
        if depth == 1 and M.Ready() then
            barred[id] = known
        end
    end
    return known
end

function M.Barred(id)
    return Barred(id, 1)
end

M.SERVER_FIELDS = { QF.RACES, QF.CLASSES, QF.MIN_LEVEL, QF.MAX_LEVEL, QF.EXCLUSIVE, QF.NEXT_CHAIN, QF.SKILL,
    QF.SKILL_POINTS, QF.MIN_REP_FACTION, QF.MIN_REP_VALUE }

local function Signed(v)
    return v >= 2147483648 and v - 4294967296 or v
end

-- The quest that `qid` leads straight on to moved from `from` to `to`: QuestGPS lists it under the new one's
-- previous chain quests instead
local function MoveChain(qid, from, to)
    local quests = Q.Data.quests
    local old = quests[from] and quests[from][QF.PREV_CHAIN]
    if old then
        for i = #old, 1, -1 do
            if old[i] == qid then
                table.remove(old, i)
            end
        end
        quests[from][QF.PREV_CHAIN] = old[1] and old or nil
    end
    local target = quests[to]
    if target then
        target[QF.PREV_CHAIN] = target[QF.PREV_CHAIN] or {}
        table.insert(target[QF.PREV_CHAIN], qid)
    end
end

-- Puts the server's requirements (the returns after qflags and the data mask) into a quest's record where the
-- server sets one; true when any changed
function M.CopyRequirements(qid, q, ...)
    local changed = false
    for i, field in ipairs(M.SERVER_FIELDS) do
        local v = select(i, ...)
        local value = v and v ~= 0 and Signed(v)
        if value and q[field] ~= value then
            if field == QF.NEXT_CHAIN then
                MoveChain(qid, q[field], value)
            end
            q[field] = value
            changed = true
        end
    end
    M.stats.requirementsCopied = M.stats.requirementsCopied + (changed and 1 or 0)
    return changed
end

-- Synastria's auto-accept perk asks ShouldAutoAcceptQuest(id, want) about each nearby quest twice a second, where
-- `want` is the Item Tracker's quests (not to be changed); quests the active route picks up are accepted too, or
-- with Route Quests Only, instead
local AutoAcceptBase
local function AutoAccept(id, want)
    local routeOnly = M.db.autoAccept and M.db.autoAcceptRouteOnly
    return (M.db.autoAccept and Q.Router.IsPlannedPickup(id)) or (not routeOnly and AutoAcceptBase(id, want)) or false
end
-- Other addons replace the check without calling the one before (ScootsSpeedrun does, after QuestGPS has wrapped
-- it), so it's checked every second and whatever is there now gets wrapped
function M.HookAutoAccept()
    if ShouldAutoAcceptQuest and ShouldAutoAcceptQuest ~= AutoAccept then
        AutoAcceptBase = ShouldAutoAcceptQuest
        ShouldAutoAcceptQuest = AutoAccept
    end
end
local rehook = CreateFrame("Frame")
rehook:Hide()
local sinceRehook = 0
rehook:SetScript("OnUpdate", function(_, elapsed)
    sinceRehook = sinceRehook + elapsed
    if sinceRehook >= 1 then
        sinceRehook = 0
        M.HookAutoAccept()
    end
end)
M.rehook = rehook
table.insert(M.onReady, function()
    M.HookAutoAccept()
    rehook:Show()
end)
