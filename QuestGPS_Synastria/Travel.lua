local _, M = ...

-- Synastria's faster travel for routes and focused quests: the Instant Windrider perk makes flights instant, and warps
-- teleport to a zone. A warp is cast as Synastria's own warp frame casts it (CustomTeleportDo) and lands at the
-- server's spot (or the character's own mark), which QuestGPS learns the first time it sees that warp land; until
-- then it plans from the middle of the warp's zone.
-- Synastria's developers asked that warps not be aimed at a point (NotifyServer(11, 3, ...)), so they never are.

local Q = M.Q

local INSTANT_WINDRIDER = 806
M.WARP_CAST = 10
-- Seconds of loading screen a warp to another continent adds
M.WARP_LOADING = 8
-- Yards the player has to move in one go to count as having warped
local WARP_JUMP = 100
-- Seconds a cast warp is watched for, counting no more than WARP_FRAME of any one frame: the first frame after a
-- loading screen spans the whole load
M.WARP_WATCH, M.WARP_FRAME = 60, 0.5

Q.Provide("flightTime", function(seconds)
    return GetPerkActive and GetPerkActive(INSTANT_WINDRIDER) and 0 or seconds
end)

-- The zone map a warp goes to, matched the way Synastria's own warp frame does: TPortData's map name ("#" for
-- the zone name without spaces or apostrophes, "$" for its first word) against the map's internal name. Also
-- gives that map's key (GetCurrentMapAreaID's numbering).
local warpArea, warpKey
function M.WarpArea(warp)
    if not warpArea then
        warpArea, warpKey = {}, {}
        local byName = {}
        for id, area in pairs(Q.Data.maps) do
            if area[2] ~= 0 then
                byName[area[3]:upper()] = id
            end
        end
        for _, w in ipairs(TPortData or {}) do
            local name = w.map
            if name == "#" then
                name = w.name:gsub("[' ]", "")
            elseif name == "$" then
                name = (w.name:match("^(%S+)") or w.name):gsub("'", "")
            end
            local id = name and byName[name:upper()]
            warpArea[w.index] = id and Q.Data.maps[id] or false
            warpKey[w.index] = id and id + 1 or false
        end
    end
    return warpArea[warp.index] or nil, warpKey[warp.index] or nil
end

local function CastSeconds(map)
    local haste = GetCombatRatingBonus and GetCombatRatingBonus(CR_HASTE_SPELL or 20) or 0
    local _, _, playerMap = Q.PlayerPosition()
    return M.WARP_CAST / (1 + haste / 100) + (playerMap ~= map and M.WARP_LOADING or 2)
end

-- Remembers where the next warp lands
local watch = CreateFrame("Frame")
watch:Hide()
local pending, fromX, fromY, fromMap, since
function M.WatchWarp(index)
    fromX, fromY, fromMap = Q.PlayerPosition()
    pending, since = index, 0
    watch:Show()
end

-- A learned warp lands on its fixed spot, the same for every character; a mastered or attuned one may land on the
-- character's own mark
function M.Landings(index)
    return (CustomHasTeleport(index) or 0) >= 2 and M.charDb.warpLandings or M.db.warpLandings
end

function M.WarpLanded(x, y, map)
    M.Landings(pending)[pending] = { map, math.floor(x + 0.5), math.floor(y + 0.5) }
    pending = nil
    watch:Hide()
    Q.Changed("travel")
end

watch:SetScript("OnUpdate", function(self, elapsed)
    since = since + math.min(elapsed, M.WARP_FRAME)
    local x, y, map = Q.PlayerPosition()
    local jumped = x and fromX and (map ~= fromMap or Q.Distance(x, y, fromX, fromY) > WARP_JUMP)
    if jumped then
        M.WarpLanded(x, y, map)
    elseif since > M.WARP_WATCH then
        pending = nil
        self:Hide()
    end
end)
M.watch = watch

-- A warp cast without QuestGPS is learned too: Synastria's warp frame and other warp addons all cast through
-- CustomTeleportDo, and a warp spell cast some other way is known by its name
function M.TeleportDone(index)
    if index then
        M.WatchWarp(index)
    end
end
-- CustomTeleportDo is defined by Synastria's own UI code, so it's hooked once the module is ready
local hooked = false
function M.HookTeleport()
    if not hooked and CustomTeleportDo then
        hooked = true
        hooksecurefunc("CustomTeleportDo", M.TeleportDone)
    end
end
table.insert(M.onReady, M.HookTeleport)
local warpBySpell
Q.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, spell)
    if not warpBySpell and TPortData then
        warpBySpell = {}
        for _, w in ipairs(TPortData) do
            local name = GetSpellInfo(w.icon)
            if name then
                warpBySpell[name] = w.index
            end
        end
    end
    local index = unit == "player" and warpBySpell and warpBySpell[spell]
    if index and pending ~= index then
        M.WatchWarp(index)
    end
end)

-- One warp's way toward continent `map`, or nil when it doesn't land there or isn't learned. It lands where
-- QuestGPS last saw it land; a warp never seen landing is planned from the middle of its zone (the client doesn't
-- say where warps land), and the route is planned again from the real spot once it has.
function M.WarpOption(warp, map)
    local area = M.WarpArea(warp)
    local level = area and area[1] == map and CustomHasTeleport(warp.index) or 0
    local seen = level >= 1 and M.Landings(warp.index)[warp.index]
    local landing = seen and seen[1] == map and seen
        or level >= 1 and { map, (area[6] + area[7]) / 2, (area[4] + area[5]) / 2 } or nil
    local option
    if landing then
        option = { key = "warp" .. warp.index, label = "Warp to " .. warp.name, seconds = CastSeconds(map),
            map = map, x = landing[2], y = landing[3], hint = "Click to Warp", estimated = not seen or nil }
        option.cast = function()
            M.WatchWarp(warp.index)
            CustomTeleportDo(warp.index)
        end
    end
    return option
end

Q.Provide("teleports",function(map)
    local list = {}
    for _, w in ipairs(M.db.warps and CustomHasTeleport and TPortData or {}) do
        list[#list + 1] = M.WarpOption(w, map)
    end
    return list
end)

-- A learned warp into the zone, for the button beside the arrow: offered whether or not QuestGPS knows where it
-- lands, so the first click also teaches it
function M.WarpShortcut(zoneKey)
    local shortcut
    for _, w in ipairs(M.db.warps and CustomHasTeleport and TPortData or {}) do
        local _, key = M.WarpArea(w)
        if not shortcut and key == zoneKey and CustomHasTeleport(w.index) >= 1 then
            local _, _, icon = GetSpellInfo(w.icon)
            shortcut = { key = "warp" .. w.index, label = "Warp to " .. w.name, icon = icon,
                cast = function()
                    M.WatchWarp(w.index)
                    CustomTeleportDo(w.index)
                end }
        end
    end
    return shortcut
end

Q.Provide("shortcuts", M.WarpShortcut)

-- Synastria's Dungeon Finder queues a lone player straight in, so the queue is a way to a dungeon's door like a
-- warp: a route heading to one can queue rather than travel there. Raids can't be queued for, only entered at their
-- door. Seconds for the queue to pop and load. It needs to save no time over flying or riding to count: it's
-- started wherever the player stands. `heading`: the wing the route goes there for, as Blackrock Depths' Prison and
-- Upper City share a door.
M.QUEUE_SECONDS = 20

function M.QueueOption(map, x, y, heading)
    local wing = M.db.soloQueue and (heading or Q.WingAt(map, x, y))
    local locked = wing and LFGLockList and LFGLockList[wing[1]]
    local option
    if wing and not locked and Q.CanQueue(wing) then
        option = { key = "queue" .. wing[1], label = "Queue for " .. wing[2], seconds = M.QUEUE_SECONDS, map = map,
            x = x, y = y, hint = "Click to Queue", saving = 0, cast = function() Q.QueueWing(wing) end }
    end
    return option
end

Q.Provide("teleports", function(map, x, y, wing)
    local option = M.QueueOption(map, x, y, wing)
    return option and { option } or nil
end)
