local _, M = ...

-- Synastria's Automatic Complete Quest perk gives a Quest Auto-Complete Token for every 100 quests a character
-- completes. A Quest Tokens section on QuestGPS's tracker shows how far along the next one is, as a progress bar, and
-- how many tokens are held. The progress is the perk's own value (GetCustomGameData(29, perk), as the Perk Manager
-- fills in its description), which the server updates about 10 seconds after a turn-in; the chat line it prints at
-- the turn-in ("You need to complete 89 more quests until auto-complete token.") is used until then.

local Q = M.Q

M.TOKEN_PERK, M.TOKEN_ITEM, M.TOKEN_EVERY = 1692, 63679, 100
local CHECK_SECONDS = 3
local CHAT_LEFT = "^You need to complete (%d+) more quests? until auto%-complete token"

M.tokens = { title = "Quest Tokens", entries = {} }

local function Tooltip(e, tip)
    tip:SetText(e.name)
    tip:AddLine(("Every %d quests you complete on this character earn a token. Using one marks the next quest you "
        .. "turn in as auto-complete on your account for good."):format(M.TOKEN_EVERY), 1, 1, 1, true)
    tip:AddLine(e.leftText, 0.6, 0.6, 0.6, true)
end

local line = { text = "Toward the Next Token", have = 0, need = M.TOKEN_EVERY }
local entry = { name = "Quest Auto-Complete Token", icon = "Interface\\Icons\\INV_Misc_QuestionMark", progress = "",
    lines = { line }, leftText = "", tooltip = Tooltip }

-- The perk's value and when the chat line's count was seen: that count holds until the value moves
local chatLeft, chatValue

local function PerkValue()
    return GetCustomGameData and GetCustomGameData(29, M.TOKEN_PERK) or 0
end

local function PerkOn()
    local on = GetCustomGameData and GetCustomGameData(3, M.TOKEN_PERK)
    return on ~= nil and on >= 0.5
end

function M.TokensHeld()
    return GetItemCount(M.TOKEN_ITEM, true) + M.BankCount(M.TOKEN_ITEM)
end

-- Quests left until the next token
function M.TokenQuestsLeft()
    local value = PerkValue()
    local fromChat = chatLeft ~= nil and value == chatValue
    if not fromChat then
        chatLeft = nil
    end
    return fromChat and chatLeft or M.TOKEN_EVERY - value % M.TOKEN_EVERY
end

-- One number for what the section shows. It makes no garbage, for the check on a timer.
function M.TokenKey()
    local shown = M.db and M.db.questTokens and M.isReady
    local held = shown and M.TokensHeld() or 0
    local key = -1
    if shown and (PerkOn() or PerkValue() > 0 or held > 0) then
        key = (M.TokenQuestsLeft() * 1000 + held) * 2 + (PerkOn() and 1 or 0)
    end
    return key
end

local shownKey
function M.CheckTokens()
    local key = M.TokenKey()
    if key ~= shownKey then
        shownKey = key
        if key >= 0 then
            local left, held = M.TokenQuestsLeft(), M.TokensHeld()
            entry.icon = GetItemIcon(M.TOKEN_ITEM) or entry.icon
            entry.progress = ("%d Held"):format(held)
            line.have = M.TOKEN_EVERY - left
            entry.leftText = ("%d more %s until your next token."):format(left, left == 1 and "quest" or "quests")
            M.tokens.entries[1] = entry
        else
            M.tokens.entries[1] = nil
        end
        Q.RefreshTracker()
    end
end

function M.TokenChat(msg)
    local left = msg and tonumber(msg:match(CHAT_LEFT))
    if left then
        chatLeft, chatValue = left, PerkValue()
        M.CheckTokens()
    end
end

Q.Provide("trackerSection", function() return M.tokens end)
Q.On("CHAT_MSG_SYSTEM", M.TokenChat)
Q.On("BAG_UPDATE", M.CheckTokens)

local checker = CreateFrame("Frame")
local since = 0
checker:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed
    if since >= CHECK_SECONDS then
        since = 0
        M.CheckTokens()
    end
end)
M.onReady[#M.onReady + 1] = M.CheckTokens
