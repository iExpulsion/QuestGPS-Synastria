local _, M = ...

-- Quest givers, turn-ins and objective targets AzerothCore's data has no spawns for, placed from Synastria's own:
-- Custom_GetObjLoc(type, id) gives a spawn count and name (type 0 creature, 1 object), and
-- Custom_GetObjLoc(type, id, i) the i-th spawn's continent, x and y. For a quest (type 2) the i-th entry is a
-- starter's type (1 creature, 2 object) and ID. Quests whose own starters can't be placed take Synastria's.

local Q = M.Q
local QF, NPC, OBJ = Q.Q, Q.NPC, Q.OBJ
local TYPE = { n = 0, o = 1 }
local NONE = {}

-- Event spawns count: Synastria's spawn list has no events, so filling an event-only giver from it would show the
-- giver all year
local function HasSpawns(kind, id)
    local rec = (kind == "n" and Q.Data.npcs or Q.Data.objects)[id]
    local spawns = rec and rec[kind == "n" and NPC.SPAWNS or OBJ.SPAWNS]
    local eventSpawns = rec and rec[kind == "n" and NPC.EVENT_SPAWNS or OBJ.EVENT_SPAWNS]
    return (spawns ~= nil and next(spawns) ~= nil) or (eventSpawns ~= nil and next(eventSpawns) ~= nil)
end

local asked = {}

-- Adds Synastria's spawns for one creature or object QuestGPS can't place; true when it now can
function M.FillSpawns(kind, id, giver)
    local key = kind .. id
    local placed = HasSpawns(kind, id)
    if not placed and not asked[key] then
        asked[key] = true
        local count, name = Custom_GetObjLoc(TYPE[kind], id)
        local byMap = {}
        for i = 1, count or 0 do
            local map, x, y = Custom_GetObjLoc(TYPE[kind], id, i)
            if map and x then
                byMap[map] = byMap[map] or {}
                local pts = byMap[map]
                pts[#pts + 1], pts[#pts + 2] = x, y
            end
        end
        for map, pts in pairs(byMap) do
            Q.Spawns.Add(kind, id, name, map, pts, giver)
            placed = true
        end
        M.stats.spawnsAdded = M.stats.spawnsAdded + (placed and 1 or 0)
    end
    return placed
end

local function FillList(kind, list, giver)
    local any = false
    for _, id in ipairs(list or {}) do
        any = M.FillSpawns(kind, id, giver) or any
    end
    return any
end

-- A quest's starters and turn-ins; when none of its starters can be placed, Synastria's starters join them
local function FillQuest(qid, q)
    local placed = FillList("n", q[QF.START_NPCS], true) or FillList("o", q[QF.START_OBJECTS], true)
        or q[QF.START_ITEMS] ~= nil
    FillList("n", q[QF.END_NPCS], true)
    FillList("o", q[QF.END_OBJECTS], true)
    for i = 1, placed and 0 or (Custom_GetObjLoc(2, qid) or 0) do
        local starterType, id = Custom_GetObjLoc(2, qid, i)
        local kind = starterType == 1 and "n" or starterType == 2 and "o" or nil
        local field = kind == "n" and QF.START_NPCS or QF.START_OBJECTS
        if kind and M.FillSpawns(kind, id, true) then
            q[field] = q[field] or {}
            table.insert(q[field], id)
            M.stats.startersAdded = M.stats.startersAdded + 1
        end
    end
end

local function FillServerQuest(qid, q, qflags, _, ...)
    if qflags and M.ForPlayer(qflags) then
        M.CopyRequirements(qid, q, ...)
        FillQuest(qid, q)
    end
end

-- Every quest Synastria runs for the character's faction, once its spawn data has loaded: its requirements as
-- the server has them, and its givers
function M.FillAll()
    for qid, q in pairs(Q.Data.quests) do
        FillServerQuest(qid, q, Custom_GetQuestData(qid))
    end
end

-- The objective targets of the quests in the log, as they come; true when one was newly placed. A target with a
-- source already placed is left alone: Synastria's spot for a credit creature is where it's summoned once earned
-- (Cold Hearted's Liberated Brunnhildar, at the village), not where it's earned.
function M.FillLog()
    local added = M.stats.spawnsAdded
    for qid in pairs(Q.Player.state.log) do
        for _, t in ipairs(Q.Data.quests[qid] and Q.Objectives.Targets(qid) or {}) do
            local sources = Q.Objectives.Sources(t)
            local placed = false
            for _, s in ipairs(sources) do
                placed = placed or HasSpawns(s[1], s[2])
            end
            for _, s in ipairs(placed and NONE or sources) do
                M.FillSpawns(s[1], s[2], false)
            end
        end
    end
    return M.stats.spawnsAdded > added
end

-- FillAll needs the module ready and the spawn data, which arrive after login in either order
local filledAll = false
function M.TryFillAll()
    if not filledAll and M.isReady and Custom_IsObjLocLoaded and Custom_IsObjLocLoaded() then
        filledAll = true
        M.FillAll()
        M.FillLog()
        Q.Availability.Reset()
        M.ForgetAttunes()
        Q.MapPins.Invalidate()
    end
end
table.insert(M.onReady, M.TryFillAll)

Q.On("QGPS_STATE_CHANGED", function()
    M.TryFillAll()
    if Custom_IsObjLocLoaded and Custom_IsObjLocLoaded() and M.FillLog() then
        Q.MapPins.Invalidate()
    end
end)
