-- The Quest Tokens section on QuestGPS's tracker: progress toward the next Quest Auto-Complete Token from the perk's
-- value, the chat line's count until that value catches up, tokens held in bags and the Resource Bank, a redraw only
-- when something changed (with no garbage from the check), and the option turning it off

local Q, M = NS, QuestGPSSynastria
Q.Fire("ADDON_LOADED", "QuestGPS")
Q.Fire("ADDON_LOADED", "QuestGPS_Synastria")
function GetQuestDifficultyColor() return { r = 1, g = 1, b = 0 } end
function GetTime() return 100 end
WorldMapFrame = CreateFrame()
WorldMapFrame:Hide()

-- custom game data: 3 perk on, 29 the perk's value (quests toward the next token), 13 the Resource Bank
local DATA = { [3] = { [1692] = 1 }, [29] = { [1692] = 10 }, [13] = { [63679] = 1 } }
function GetCustomGameData(kind, id) return DATA[kind] and DATA[kind][id] or 0 end
ITEM_COUNTS[63679] = 2
M.isReady = true

local refreshes, realRefresh = 0, Q.TrackerFrame.Refresh
Q.TrackerFrame.Refresh = function() refreshes = refreshes + 1 end
M.CheckTokens()
local e = M.tokens.entries[1]

-- 10 quests done of 100: the bar at 10/100, three tokens held (two in bags, one banked)
check("progress", e and e.lines[1].have == 10 and e.lines[1].need == 100 and e.progress == "3 Held"
    and e.leftText == "90 more quests until your next token.", e and e.leftText)
-- The section goes on QuestGPS's tracker
local section
for _, s in ipairs(Q.TrackerFrame.Sections()) do
    if s.title == "Quest Tokens" then section = s end
end
check("on the tracker", section == M.tokens and refreshes == 1)

-- A check with nothing changed redraws nothing and makes no garbage
M.CheckTokens()
collectgarbage("collect")
collectgarbage("stop")
local before = collectgarbage("count")
for _ = 1, 200 do M.CheckTokens() end
local made = collectgarbage("count") - before
collectgarbage("restart")
check("quiet check", refreshes == 1 and made < 0.5, ("%.2f KB"):format(made))

-- A turn-in's chat line counts at once, before the perk's value moves
Q.Fire("CHAT_MSG_SYSTEM", "You need to complete 89 more quests until auto-complete token.")
check("chat line", e.lines[1].have == 11 and refreshes == 2, e.lines[1].have)
-- Other system lines change nothing
Q.Fire("CHAT_MSG_SYSTEM", "Akiris by the Bundle completed.")
check("other chat", e.lines[1].have == 11 and refreshes == 2)
-- Once the value moves it's the count again
DATA[29][1692] = 12
M.CheckTokens()
check("value caught up", e.lines[1].have == 12 and refreshes == 3, e.lines[1].have)

-- With the perk off, no progress and no tokens, the section is empty
DATA[3][1692], DATA[29][1692], DATA[13][63679], ITEM_COUNTS[63679] = 0, 0, 0, 0
M.CheckTokens()
check("nothing to show", M.tokens.entries[1] == nil and refreshes == 4)
DATA[3][1692] = 1
-- The option off empties the section
M.db.questTokens = false
M.CheckTokens()
check("option off", M.tokens.entries[1] == nil)
M.db.questTokens = true
M.CheckTokens()
check("option on", M.tokens.entries[1] == e and e.lines[1].have == 0 and e.progress == "0 Held")
Q.TrackerFrame.Refresh = realRefresh
