local _, M = ...

-- "Track in Item Tracker" in a quest's tracker menu: puts where the quest goes next (the creatures and objects of
-- its unfinished objectives, or its turn-in once it's done) on Synastria's own Item Tracker map, the way that
-- tracker's quick-track does.

local Q = M.Q
local QF, STATUS = Q.Q, Q.STATUS
local TYPE = { n = 0, o = 1 }

function M.TrackTargets(qid)
    local list, seen = {}, {}
    local function Add(kind, id)
        local key = kind .. id
        if not seen[key] then
            seen[key] = true
            list[#list + 1] = { TYPE[kind], id }
        end
    end
    local q = Q.Data.quests[qid]
    local state = Q.Player.state
    if q and state.log[qid] == STATUS.COMPLETE then
        for _, id in ipairs(q[QF.END_NPCS] or {}) do
            Add("n", id)
        end
        for _, id in ipairs(q[QF.END_OBJECTS] or {}) do
            Add("o", id)
        end
    elseif q then
        local targets = Q.Objectives.Targets(qid)
        for i, t in ipairs(targets) do
            local line = Q.Objectives.Line(state, qid, targets, i)
            for _, s in ipairs(not (line and line.done) and t.sources or {}) do
                Add(s[1], s[2])
            end
        end
    end
    return list
end

local function Track(list)
    for _, t in ipairs(list) do
        if QuickTrackMapMarker then
            QuickTrackMapMarker(t[1], t[2])
        else
            Custom_AddTrackObjLoc(t[1], t[2])
        end
    end
    if QueueMapMarkerUpdate then
        QueueMapMarkerUpdate(1)
    end
    Q.Print(#list == 1 and "Tracking 1 target in Synastria's Item Tracker."
        or ("Tracking %d targets in Synastria's Item Tracker."):format(#list))
end

Q.TrackerFrame.AddMenuOption(function(qid)
    local list = (QuickTrackMapMarker or Custom_AddTrackObjLoc) and M.TrackTargets(qid) or {}
    return #list > 0 and { text = "Track in Item Tracker", action = function() Track(list) end } or nil
end)
