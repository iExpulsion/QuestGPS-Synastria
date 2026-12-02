local _, M = ...

-- A Synastria page in QuestGPS's options window

local Q = M.Q
local O = Q.Options

local function Settings()
    return M.db, M.defaults
end

table.insert(O.PAGES, {
    key = "synastria", title = "Synastria", group = "Modules",
    settings = {
        O.Section("Quests"),
        O.Check("Hide Quests Turned Off",
            "Quests Synastria has turned off, or already counts as done, get no markers and stay out of routes. /qgps why says which.",
            Settings, "hideOff", M.Changed),
        O.Check("Mark Attunable Rewards",
            "\"(Attunable)\" after quests with a reward your character can still attune, in tooltips and the tracker.",
            Settings, "attuneBadge", M.Changed),
        O.Check("Ring Their Quest Givers", "A green ring around givers on the map and minimap with such a quest on offer.",
            Settings, "attuneRing", M.Changed),
        O.Check("Routes Only for Attunes",
            "Completionist Assist picks up only quests with a reward your character can still attune, and the quests that lead to them.", Settings,
            "attuneRoute", function()
                Q.Changed("route")
            end),
        O.Check("Auto-Accept Route Quests",
            "With Synastria's auto-accept perk on, quests your route picks up are accepted as you pass their givers, "
                .. "like the quests in the Item Tracker.", Settings, "autoAccept", function() end),
        O.Indent(O.Check("Route Quests Only",
            "The perk accepts only the quests your route picks up, not the Item Tracker's. Keep the perk itself on.",
            Settings, "autoAcceptRouteOnly", function() end, function() return M.db.autoAccept end)),
        O.Section("Perks"),
        O.Check("Perk Tasks in the Tracker",
            "The tasks of your perks that are on, above your quests: what unlocks each perk or takes it to its next rank, and how far along you are.",
            Settings, "perkTasks", M.CheckTasks),
        O.Check("Quest Tokens in the Tracker",
            "How many quests are left until your next Quest Auto-Complete Token, as a progress bar, and how many tokens you hold.",
            Settings, "questTokens", M.CheckTokens),
        O.Section("Travel"),
        O.Check("Use Warps",
            "Routes warp when that's quicker, across your own zone or to another continent: click the arrow to "
                .. "cast it. A warp is used once QuestGPS has seen where it lands.", Settings,
            "warps", function()
                Q.Changed("route")
            end),
        O.Check("Use Solo Queue",
            "Routes to a quest inside a dungeon queue you into it on your own through the Dungeon Finder "
                .. "when that's quicker than going to its door: click the arrow to queue.", Settings,
            "soloQueue", function()
                Q.Changed("route")
            end),
    },
})
