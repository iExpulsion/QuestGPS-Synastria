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
            Q.Patch.Spawns(kind, id, name, map, pts, giver)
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
        if kind and M.FillSpawns(kind, id, true) then
            Q.Patch.AddStarter(qid, kind, id)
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
    for qid in pairs(Q.State().log) do
        for _, t in ipairs(Q.Data.quests[qid] and Q.Targets(qid) or {}) do
            local sources = Q.Sources(t)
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

-- Synastria's own quests (its dungeon quest lines, "The Violet Hold: Test of Magic") aren't in QuestGPS's data. Each
-- one in the log gets a record from the server's name and requirements, and the door of the dungeon its title names
-- before the colon to go to. A name two instances share once "The" and their own colon part are dropped (the Tempest
-- Keep wings) leads nowhere rather than to either.
M.DOOR_RADIUS = 30
local function Plain(name)
    local head = name:match("^([^:]*)")
    return (head:gsub("^The ", ""):lower())
end

local doors
function M.DungeonDoor(title)
    if not doors then
        doors = {}
        for m, inst in pairs(Q.Data.instances or NONE) do
            local wing = Q.Data.wings and Q.Data.wings[m] and Q.Data.wings[m][1]
            local key = inst[5] ~= 1 and Plain(inst[4])
            if key then
                local door = wing and { wing[5], wing[6], wing[7] } or { inst[1], inst[2], inst[3] }
                doors[key] = doors[key] == nil and door or false
            end
        end
    end
    local key = title and title:find(":", 1, true) and Plain(title)
    return key and doors[key] or nil
end

local function AddServerQuest(qid, name, qflags, _, ...)
    local added = false
    if qflags and name then
        local door = M.DungeonDoor(name)
        local minLevel = select(3, ...)
        local fields = { [QF.LEVEL] = minLevel and minLevel > 0 and minLevel or -1,
            [QF.TRIGGERS] = door and { Q.Patch.Trigger(door[1], door[2], door[3], M.DOOR_RADIUS) } or nil }
        added = Q.Patch.AddQuest(qid, name, fields)
        if added then
            M.CopyRequirements(qid, Q.Data.quests[qid], ...)
            M.stats.questsAdded = M.stats.questsAdded + 1
        end
    end
    return added
end

-- The server's own quests in the log, each asked about once; true when one was added
local tried = {}
function M.FillCustom()
    local any = false
    local can = Q.version >= 4 and M.Ready()
    for qid in pairs(can and Q.State().log or NONE) do
        if not Q.Data.quests[qid] and not tried[qid] then
            tried[qid] = true
            any = AddServerQuest(qid, Custom_GetQuestName and Custom_GetQuestName(qid), Custom_GetQuestData(qid))
                or any
        end
    end
    return any
end

-- FillAll needs the module ready and the spawn data, which arrive after login in either order
local filledAll = false
function M.TryFillAll()
    if not filledAll and M.isReady and Custom_IsObjLocLoaded and Custom_IsObjLocLoaded() then
        filledAll = true
        M.FillAll()
        M.FillLog()
        M.ForgetAttunes()
        Q.Changed("data")
    end
end
table.insert(M.onReady, M.TryFillAll)

Q.On("QGPS_STATE_CHANGED", function()
    M.TryFillAll()
    local custom = M.FillCustom()
    if custom or (Custom_IsObjLocLoaded and Custom_IsObjLocLoaded() and M.FillLog()) then
        Q.Changed("data")
    end
end)
