# QuestGPS: Synastria

Synastria's own quest rules for [QuestGPS](https://github.com/iExpulsion/QuestGPS), the quest helper for WoW 3.3.5a. QuestGPS is built from AzerothCore's data; this module asks Synastria's client where the server differs. It ships no data of its own: everything comes from the game while you play, so it follows the server's patches.

## Installing

1. Install [QuestGPS](https://github.com/iExpulsion/QuestGPS/releases/latest) first.
2. Download `QuestGPS_Synastria-<version>.zip` from the [latest release](../../releases/latest) and extract it into `World of Warcraft\Interface\AddOns`, next to the `QuestGPS` folder.
3. Restart the game. QuestGPS's options window gets a Synastria page.

Report problems on [QuestGPS's issues](https://github.com/iExpulsion/QuestGPS/issues), the module's included.

## What's Changed

- **Quests Synastria turned off** get no markers and stay out of routes, and so do quests the server already counts as done. `/qgps why <quest>` says "is turned off on this server" or "is already done, by the server's count". Synastria's verdict also lets through quests for another class, since Synastria characters can have several.
- **Rewards you can still attune.** Quests with a reward your character can attune and hasn't yet get a green "(Attunable)" in tooltips and the tracker, "(2 Attunable)" for two, and their givers a green ring on the map and minimap. Routes can stick to those quests.
- **Synastria's quest givers and requirements.** Givers, turn-ins and targets AzerothCore's data has no spawns for are placed from Synastria's own, and quests whose starters can't be placed take Synastria's starters, for your faction's quests. Where Synastria sets a quest's races, classes, levels, skill or reputation differently, QuestGPS goes by Synastria's.
- **Synastria's own dungeon quests.** Synastria's dungeon quest lines (The Violet Hold: Test of Magic and the rest) aren't in AzerothCore's data. Once one is in your log, QuestGPS shows it with Synastria's name and level, and its arrow and route lead to the dungeon's door until the quest is complete. QuestGPS doesn't know where these quests are picked up or handed in.
- **Resource Bank items count.** Synastria counts your Resource Bank toward quest objectives, and so do routes: a quest you haven't picked up yet gets no stop to gather items you already have banked.
- **Auto-accepting route quests.** With Synastria's auto-accept perk on, quests your route picks up are accepted as you pass their givers, like the quests in the Item Tracker. With Route Quests Only, the perk accepts just your route's quests and leaves the Item Tracker's alone. While you hold QuestGPS's Hold to Skip key (Alt by default), the perk accepts nothing.
- **Warps and instant flights.** A focused quest's arrow warps when that's quicker than riding or flying, even to another continent: the arrow says "Warp to Westfall", and clicking it casts the warp. A warp is cast just as Synastria's warp frame casts it, and lands at the server's spot or your mark, which QuestGPS learns the first time it sees that warp land, however you cast it; until then it plans from the middle of the warp's zone, so any warp you've learned can take a route to another continent from the start. Routes through your own zone use one too when it saves 30 seconds on the way to the next stop. Whenever the arrow leads to another zone you have a warp to, that warp also sits as a button on the arrow's right, even before QuestGPS has seen where it lands or when a flight is quicker, unless the arrow already offers a warp of its own; casting it from there teaches QuestGPS its landing. With the Instant Windrider perk on, flights count as instant.
- **Solo queue.** Synastria's Dungeon Finder takes you into a dungeon on your own, so a focused quest's arrow can queue rather than travel to a dungeon an objective is inside: the arrow says "Queue for Scarlet Monastery - Library", and clicking it queues for that wing. Raids can't be queued for, so the arrow leads to their door.
- **Routes from the Item Tracker.** Ctrl-click a quest in Synastria's Item Tracker (the list on your screen) to have QuestGPS lead you to the quest that rewards its items. When there are quests to do before it, as for a pre-quest, that's a route through the whole chain, zone after zone: each quest is picked up once you've handed in the one before, and the arrow counts the quests left ("5 Quests Left · For The Princess Saved?"). A quest with nothing before it is focused instead. Ctrl-click it again to stop. A plain click still tracks it as before, and the quest's tooltip says what Ctrl-click will do.
- **Perk tasks in the tracker.** A Perk Tasks heading above your quests lists each perk you have on with a task left: the task that unlocks it, or takes it to its next rank ("Rank 2/3"), with your count and a progress bar. Hover one for the whole task, and whether it counts only in raids or heroic dungeons.
- **Quest tokens in the tracker.** With the Automatic Complete Quest perk, every 100 quests you complete earn a Quest Auto-Complete Token. A Quest Tokens heading shows how far along your next token is, with a progress bar, and how many tokens you hold.

`/qgpssyn` counts the quests turned off, what Synastria's data placed, and the quests whose requirements it changed.

### Options

On the Synastria page of QuestGPS's options (`/qgps`):

- **Hide Quests Turned Off** (on)
- **Mark Attunable Rewards** (on)
- **Ring Their Quest Givers** (on)
- **Routes Only for Attunes:** Completionist Assist picks up only quests with a reward to attune, and the quests in a chain that lead to one (off).
- **Auto-Accept Route Quests** (on)
  - **Route Quests Only:** the perk accepts only your route's quests, not the Item Tracker's (off).
- **Perk Tasks in the Tracker** (on)
- **Quest Tokens in the Tracker** (on)
- **Use Warps** (on)
- **Use Solo Queue** (on)

## Tests

`py -I -X utf8 tools/test.py` runs the tests in [`test/`](test) inside QuestGPS's test harness, from a QuestGPS checkout next to this repo, with Synastria's client functions mocked as they answered in game. `py -I -X utf8 tools/package.py` zips the module in `dist/` (`--pre` adds the commit to the file name, for a test build).

## License

GPL-2.0 or later, like QuestGPS. See [LICENSE](LICENSE).
