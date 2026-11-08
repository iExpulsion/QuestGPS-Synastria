local _, M = ...

-- Synastria's faster travel for Route to Quest: the Instant Windrider perk makes flights instant, and warps
-- teleport to a zone. An attuned warp lands anywhere on its zone's map, so it lands on the stop itself; a
-- learned or mastered one lands at the server's spot (or the character's own mark), which QuestGPS learns the
-- first time it sees that warp land.

local Q = M.Q

local INSTANT_WINDRIDER = 806
M.WARP_CAST = 10
-- Seconds of loading screen a warp to another continent adds
M.WARP_LOADING = 8
-- Yards the player has to move in one go to count as having warped
local WARP_JUMP = 100
local WARP_WATCH = 30

Q.Travel.AddFlightTime(function(seconds)
    return GetPerkActive and GetPerkActive(INSTANT_WINDRIDER) and 0 or seconds
end)

-- The zone map a warp goes to, matched the way Synastria's own warp frame does: TPortData's map name ("#" for
-- the zone name without spaces or apostrophes, "$" for its first word) against the map's internal name
local warpArea
function M.WarpArea(warp)
    if not warpArea then
        warpArea = {}
        local byName = {}
        for _, area in pairs(Q.Data.maps) do
            if area[2] ~= 0 then
                byName[area[3]:upper()] = area
            end
        end
        for _, w in ipairs(TPortData or {}) do
            local name = w.map
            if name == "#" then
                name = w.name:gsub("[' ]", "")
            elseif name == "$" then
                name = (w.name:match("^(%S+)") or w.name):gsub("'", "")
            end
            warpArea[w.index] = name and byName[name:upper()] or false
        end
    end
    return warpArea[warp.index] or nil
end

local function CastSeconds(map)
    local haste = GetCombatRatingBonus and GetCombatRatingBonus(CR_HASTE_SPELL or 20) or 0
    local _, _, playerMap = Q.Position.Player()
    return M.WARP_CAST / (1 + haste / 100) + (playerMap ~= map and M.WARP_LOADING or 2)
end

-- Remembers where the next warp lands, unless it's attuned (those land wherever they're sent)
local watch = CreateFrame("Frame")
watch:Hide()
local pending, fromX, fromY, fromMap, since
function M.WatchWarp(index)
    fromX, fromY, fromMap = Q.Position.Player()
    pending, since = index, 0
    watch:Show()
end

function M.WarpLanded(x, y, map)
    if CustomHasTeleport(pending) < 3 then
        M.charDb.warpLandings[pending] = { map, math.floor(x + 0.5), math.floor(y + 0.5) }
    end
    pending = nil
    watch:Hide()
    Q.Router.Soon(nil, true)
end

watch:SetScript("OnUpdate", function(self, elapsed)
    since = since + elapsed
    local x, y, map = Q.Position.Player()
    local jumped = x and fromX and (map ~= fromMap or Q.Route.Distance(x, y, fromX, fromY) > WARP_JUMP)
    if jumped then
        M.WarpLanded(x, y, map)
    elseif since > WARP_WATCH then
        pending = nil
        self:Hide()
    end
end)

-- A warp the player cast without QuestGPS is learned too, by its spell's name
local warpBySpell
Q.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, spell)
    if not warpBySpell then
        warpBySpell = {}
        for _, w in ipairs(TPortData or {}) do
            local name = GetSpellInfo(w.icon)
            if name then
                warpBySpell[name] = w.index
            end
        end
    end
    local index = unit == "player" and warpBySpell[spell]
    if index then
        M.WatchWarp(index)
    end
end)

-- One warp's way toward (x, y) on continent `map`, or nil when it doesn't land there or isn't learned
function M.WarpOption(warp, map, x, y)
    local area = M.WarpArea(warp)
    local level = area and area[1] == map and CustomHasTeleport(warp.index) or 0
    local zx, zy
    if level >= 3 then
        zx, zy = Q.Spawns.ToZone(area, x, y)
    end
    local landing = level >= 1 and not zx and M.charDb.warpLandings[warp.index]
    local option
    if zx or (landing and landing[1] == map) then
        local lx, ly = x, y
        if not zx then
            lx, ly = landing[2], landing[3]
        end
        option = { key = "warp" .. warp.index, label = "Warp to " .. warp.name, seconds = CastSeconds(map),
            map = map, x = lx, y = ly, hint = "Click to Warp" }
        option.cast = function()
            M.WatchWarp(warp.index)
            if zx then
                NotifyServer(11, 3, ("%d %.4f %.4f %d"):format(warp.index, zx, zy, 0))
            else
                CustomTeleportDo(warp.index)
            end
        end
    end
    return option
end

Q.Travel.AddTeleports(function(map, x, y)
    local list = {}
    for _, w in ipairs(M.db.warps and CustomHasTeleport and TPortData or {}) do
        list[#list + 1] = M.WarpOption(w, map, x, y)
    end
    return list
end)
