local _, M = ...

-- The tasks of the perks that are on, as a Perk Tasks section on QuestGPS's tracker: each perk with the task that
-- unlocks it or takes it to its next rank, and the task's count. Read from Synastria's own Perk Manager data, as
-- its Task List does; the server sends no event when a count moves, so a garbage-free check every few seconds
-- notices it.

local Q = M.Q
local band = bit.band

-- PerkMgrPerks flag for a perk that shows its unlock task even once learned, and the Misc perks' category
local FORCED_UNLOCK, MISC_CAT = 0x1000, 19
-- task flags: a count kept in req2 or req3 rather than req0, no count at all, raids and heroics only, raids only
local COUNT_REQ2, COUNT_REQ3, UNCOUNTED, HEROIC_ONLY, RAID_ONLY = 2, 0x80, 0x1000, 0x10, 0x20
local CHECK_SECONDS = 3

M.tasks = { title = "Perk Tasks", entries = {} }

local function Active(id)
    local on = GetCustomGameData(3, id)
    return on ~= nil and on >= 0.5
end

local function Rank(id)
    local rank = GetCustomGameData(1, id)
    return rank and rank > 0 and rank or nil
end

local function Need(task)
    local flags = task.flags or 0
    local need = task.req0
    if band(flags, COUNT_REQ3) ~= 0 then
        need = task.req3
    elseif band(flags, COUNT_REQ2) ~= 0 then
        need = task.req2
    end
    return need or 1
end

-- A task's text as the Perk Manager writes it: a reference to another task followed, its amounts filled in
local PLAIN = { text = "", symbol = "", symbol2 = "" }
local function TaskText(task, guid)
    local text = task.text or "Unknown"
    local ref = text:match("^#(%d+)$")
    local other = ref and PerkMgrTaskAll and PerkMgrTaskAll[tonumber(ref)]
    if ref then
        text = other and other.text and other.text ~= "" and other.text or "Unknown"
    end
    if text:find("$", 1, true) and CustomGenerateDescription then
        local amounts = { task.req0, task.req1, task.req2, task.req3, PerkMgrTaskStr and PerkMgrTaskStr[guid] or "" }
        text = CustomGenerateDescription(text, amounts, PLAIN)
    end
    return text
end

local function Tooltip(e, tip)
    tip:SetText(e.name)
    tip:AddLine(e.taskText, 1, 1, 1, true)
    for _, note in ipairs(e.notes) do
        tip:AddLine(note, 0.6, 0.6, 0.6, true)
    end
end

-- A perk that's on and has a task left: its entry, or nil (at its top rank, or Synastria's data not in yet). Misc
-- perks are left out (the class buffs' Icecrown Citadel challenges, The Loremaster, Attune Bar's mythic dungeons),
-- as Synastria Companion leaves them out of its task list.
local function Entry(id)
    local perk = PerkMgrPerks and PerkMgrPerks[id]
    perk = perk and perk.cat ~= MISC_CAT and perk or nil
    local rank = perk and Rank(id)
    local guid = GetCustomGameData(6, id)
    local unlock = perk and (not rank or band(perk.flags or 0, FORCED_UNLOCK) ~= 0)
    local task
    if unlock then
        task = PerkMgrTaskAll and perk.unlock and PerkMgrTaskAll[perk.unlock]
    elseif perk and perk.levels and perk.levels[rank + 1] then
        local taskId = guid and GetCustomGameData(7, guid)
        task = taskId and PerkMgrTaskAll and PerkMgrTaskAll[taskId]
    end
    local entry
    if task then
        local flags = task.flags or 0
        local text = TaskText(task, guid)
        local line = { text = text }
        local notes = {}
        if band(flags, UNCOUNTED) == 0 then
            line.have, line.need = math.max(0, guid and GetCustomGameData(4, guid) or 0), Need(task)
        end
        if band(flags, HEROIC_ONLY) ~= 0 then
            notes[1] = "Only counts in raids and heroic dungeons."
        elseif band(flags, RAID_ONLY) ~= 0 then
            notes[1] = "Only counts in raids."
        end
        local _, _, icon = GetSpellInfo(perk.icon or 0)
        entry = { id = id, name = perk.name or "Unknown", icon = icon or "Interface\\Icons\\INV_Misc_QuestionMark",
            progress = unlock and "Unlock" or ("Rank %d/%d"):format(rank + 1, #perk.levels),
            lines = { line }, taskText = text, notes = notes, tooltip = Tooltip }
    end
    return entry
end

-- Reads every perk that's on again into the section
function M.ReadTasks()
    local entries = {}
    for i = 1, GetCustomGameDataCount(3) or 0 do
        local id = GetCustomGameDataIndex(3, i)
        local entry = id and id > 0 and Active(id) and Entry(id)
        if entry then
            entries[#entries + 1] = entry
        end
    end
    table.sort(entries, function(a, b) return a.name:upper() < b.name:upper() end)
    M.tasks.entries = entries
end

-- One number for what the section shows: which perks are on, their ranks and their tasks' counts. The same
-- number means nothing to redraw. It makes no garbage, for the check on a timer.
function M.TaskKey()
    local key = 0
    for i = 1, GetCustomGameDataCount(3) or 0 do
        local id = GetCustomGameDataIndex(3, i) or 0
        if id > 0 and Active(id) then
            local guid = GetCustomGameData(6, id)
            local count = guid and GetCustomGameData(4, guid) or 0
            local taskId = guid and GetCustomGameData(7, guid) or 0
            key = (key * 31 + id * 7 + (Rank(id) or 0) * 131 + count * 17 + taskId) % 2147483647
        end
    end
    return key
end

local shownKey
function M.CheckTasks()
    local key = M.db and M.db.perkTasks and M.isReady and GetCustomGameDataCount and M.TaskKey() or -1
    if key ~= shownKey then
        shownKey = key
        if key >= 0 then
            M.ReadTasks()
        else
            M.tasks.entries = {}
        end
        Q.TrackerFrame.Refresh()
    end
end

Q.TrackerFrame.AddSection(function() return M.tasks end)

local checker = CreateFrame("Frame")
local since = 0
checker:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed
    if since >= CHECK_SECONDS then
        since = 0
        M.CheckTasks()
    end
end)
M.onReady[#M.onReady + 1] = M.CheckTasks
