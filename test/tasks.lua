-- The Perk Tasks section on QuestGPS's tracker: the perks that are on with a task left, their task's text and count,
-- unlock tasks for perks not learned yet, notes for raid-only tasks, a redraw only when something changed (with no
-- garbage from the check), and the option turning it off

local Q, M = NS, QuestGPSSynastria
Q.Fire("ADDON_LOADED", "QuestGPS")
Q.Fire("ADDON_LOADED", "QuestGPS_Synastria")
function GetQuestDifficultyColor() return { r = 1, g = 1, b = 0 } end
function GetTime() return 100 end
WorldMapFrame = CreateFrame()
WorldMapFrame:Hide()
function GetSpellInfo(id) return "spell", nil, "icon" .. id end

-- Synastria's Perk Manager data: Bloodlust at rank 1 of 3 on a counted task, Arcane Edge on but not learned (its
-- unlock task is a raid-only one), Brutal Swing at its top rank, and Iron Hide learned but off
PerkMgrPerks = {
    [1] = { id = 1, name = "Bloodlust", levels = { 1, 2, 3 }, icon = 11, unlock = 900 },
    [2] = { id = 2, name = "Arcane Edge", levels = { 1, 2 }, icon = 12, unlock = 901 },
    [3] = { id = 3, name = "Brutal Swing", levels = { 1 }, icon = 13, unlock = 902 },
    [4] = { id = 4, name = "Iron Hide", levels = { 1, 2 }, icon = 14, unlock = 903 },
    [5] = { id = 5, name = "Buffs: Druid", cat = 19, levels = { 1 }, icon = 15, unlock = 904 },
    [6] = { id = 6, name = "Attune Bar", cat = 19, levels = { 1, 2 }, icon = 16, unlock = 905 },
}
PerkMgrTaskAll = {
    [500] = { text = "Kill $0d Northrend rare elites.", req0 = 3, req1 = 0, req2 = 0, req3 = 0, flags = 0 },
    [901] = { text = "Defeat $cOnyxia$C in Onyxia's Lair.", req0 = 1, req1 = 0, req2 = 0, req3 = 0, flags = 0x20 },
    [501] = { text = "Reach 500 spirit.", req0 = 0, flags = 0x1000 },
    [904] = { text = "Complete Icecrown Citadel 25-man heroic dungeon challenge.", req0 = 1, flags = 0 },
}
PerkMgrTaskStr = {}
function CustomGenerateDescription(text, amounts)
    return (text:gsub("%$0d", tostring(amounts[1])):gsub("%$c", ""):gsub("%$C", ""))
end
-- custom game data: 1 rank, 3 on, 6 the perk's task slot, 7 the slot's task, 4 the slot's count. The Misc perks are
-- on: Buffs: Druid not learned, Attune Bar at rank 1 of 2.
local DATA = {
    [1] = { [1] = 1, [2] = 0, [3] = 1, [4] = 1, [6] = 1 },
    [3] = { [1] = 1, [2] = 1, [3] = 1, [4] = 0, [5] = 1, [6] = 1 },
    [6] = { [1] = 71, [2] = 72, [3] = 73, [4] = 74, [6] = 76 },
    [7] = { [71] = 500, [74] = 501, [76] = 500 },
    [4] = { [71] = 2, [72] = 0 },
}
local ON = { 1, 2, 3, 4, 5, 6 }
function GetCustomGameData(kind, id) return DATA[kind] and DATA[kind][id] end
function GetCustomGameDataCount(kind) return kind == 3 and #ON or 0 end
function GetCustomGameDataIndex(kind, i) return kind == 3 and ON[i] or nil end
M.isReady = true

local refreshes, realRefresh = 0, Q.TrackerFrame.Refresh
Q.TrackerFrame.Refresh = function() refreshes = refreshes + 1 end
M.CheckTasks()
local entries = M.tasks.entries
local byName = {}
for _, e in ipairs(entries) do byName[e.name] = e end

-- The perks on with a task left are listed by name; one at its top rank, one turned off and Misc perks (Buffs:
-- Druid's unlock task, Attune Bar's next rank) aren't
check("listed", #entries == 2 and entries[1].name == "Arcane Edge" and entries[2].name == "Bloodlust",
    #entries .. " " .. tostring(entries[1] and entries[1].name))
-- Bloodlust heads for rank 2: its task's text filled in, with its count and target for the bar
local blood = byName.Bloodlust
check("rank task", blood.progress == "Rank 2/3" and blood.lines[1].text == "Kill 3 Northrend rare elites."
    and blood.lines[1].have == 2 and blood.lines[1].need == 3 and blood.icon == "icon11", blood.lines[1].text)
-- Arcane Edge isn't learned: its unlock task, with the note that it counts only in raids
local edge = byName["Arcane Edge"]
check("unlock task", edge.progress == "Unlock" and edge.lines[1].text == "Defeat Onyxia in Onyxia's Lair."
    and edge.notes[1] == "Only counts in raids.")
-- The section goes on QuestGPS's tracker
local section
for _, s in ipairs(Q.TrackerFrame.Sections()) do
    if s.title == "Perk Tasks" then section = s end
end
check("on the tracker", section == M.tasks and refreshes == 1)

-- A check with nothing changed redraws nothing and makes no garbage
M.CheckTasks()
collectgarbage("collect")
collectgarbage("stop")
local before = collectgarbage("count")
for _ = 1, 200 do M.CheckTasks() end
local made = collectgarbage("count") - before
collectgarbage("restart")
check("quiet check", refreshes == 1 and made < 0.5, ("%.2f KB"):format(made))
-- A count moving redraws it with the new count
DATA[4][71] = 3
M.CheckTasks()
check("count moved", refreshes == 2 and M.tasks.entries[2].lines[1].have == 3)
-- The option off empties the section
M.db.perkTasks = false
M.CheckTasks()
check("option off", #M.tasks.entries == 0 and refreshes == 3)
M.db.perkTasks = true
Q.TrackerFrame.Refresh = realRefresh
