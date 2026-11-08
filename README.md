# QuestGPS: Synastria

Synastria's own quest rules for [QuestGPS](https://github.com/iExpulsion/QuestGPS), the quest helper for WoW 3.3.5a. QuestGPS is built from AzerothCore's data; this module asks Synastria's client where the server differs. It ships no data of its own: everything comes from the game while you play, so it follows the server's patches.

## Installing

1. Install QuestGPS first.
2. Extract `QuestGPS_Synastria` into `World of Warcraft\Interface\AddOns`, next to the `QuestGPS` folder.
3. Restart the game. QuestGPS's options window gets a Synastria page.

## What's Changed

- **Quests Synastria turned off** get no markers and stay out of routes, and so do quests the server already counts as done. `/qgps why <quest>` says "is turned off on this server" or "is already done, by the server's count". Synastria's verdict also lets through quests for another class, since Synastria characters can have several.
- **Rewards you can still attune.** Quests with a reward your character can attune and hasn't yet get a green "(Attunable)" in tooltips and the tracker, "(2 Attunable)" for two, and their givers a green ring on the map and minimap. Routes can stick to those quests.
- **Item Tracker.** "Track in Item Tracker" in a quest's tracker menu puts where it goes next on Synastria's Item Tracker map: the creatures and objects of its unfinished objectives, or its turn-in once it's done.
- **Synastria's quest givers.** Givers, turn-ins and targets AzerothCore's data has no spawns for are placed from Synastria's own, and quests whose starters can't be placed take Synastria's starters.

`/qgpssyn` counts the quests turned off and what Synastria's data placed.

### Options

On the Synastria page of QuestGPS's options (`/qgps`):

- **Hide Quests Turned Off** (on)
- **Mark Attunable Rewards** (on)
- **Ring Their Quest Givers** (on)
- **Routes Only for Attunes:** Completionist Assist picks up only quests with a reward to attune, and the quests in a chain that lead to one (off).

## Tests

`py -I -X utf8 tools/test.py` runs the tests in [`test/`](test) inside QuestGPS's test harness, from a QuestGPS checkout next to this repo, with Synastria's client functions mocked as they answered in game.

## License

GPL-2.0, like QuestGPS.
