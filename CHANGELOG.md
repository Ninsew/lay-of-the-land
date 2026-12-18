# Changelog

## 1.2.0 (2026-12-18)
- World map: point at a zone to see its biomes under the area name, also with OpenMap. Towns with biomes of their own (Gadgetzan, Everlook...) show theirs on the zone's map. Turn it off in the settings.
- Fixed: places whose name the game sends with a stray space could miss their own biomes.
- Swap hints: when a biome item in your bags is active here and the biome item you wear in that slot is not, an amber button appears next to the indicator. Click it to swap (out of combat only, never automatic). The zone banner mentions it too. Turn it off in the settings.
- Biome items in your bags are learned from their tooltips too.
- Set bonuses that depend on the biome only count while enough pieces are worn, and show as one icon per set. Their tooltip says how many pieces the bonus needs.

## 1.1.0 (2026-12-18)
- Riverglades, Mount Hyjal, Shen'dralas, Zephras Isle and every other Forever place now match by map and area ID, so they work in every client language.
- `/lotl ids` (developer): finds map and area IDs for places that are only known by name.
- README shows screenshots.

## 1.0.1 (2026-12-18)
- Removed the ~ marker in front of biome names: the biome data is treated as correct. Report a wrong place with `/lotl report`.

## 1.0.0 (2026-12-18)
First release.

- Minimap indicator: your current biomes in their colors, and one icon per equipped biome item (green border = active here, grey = not). Hover for details, Shift+drag to move, right-click for settings.
- Biome banner under the game's zone name whenever you enter a new zone or the biome changes, with a line when a biome item turns on or off.
- Item tooltips get a line: "Active here (Desert)" or "Inactive here, needs Desert".
- Biome items are learned from their own tooltip text (English client), with a built-in list as fallback.
- Biome data for every zone, town exception (Gadgetzan, Booty Bay, Everlook...), dungeon, raid and battleground, based on Wowhead's datamined list. Not yet confirmed in game, shown with a ~.
- Settings panel (Esc > Options > AddOns, or `/lotl`).
- Commands: `/lotl where`, `/lotl report`, `/lotl toast`, `/lotl lock`, `/lotl unlock`, `/lotl reset`, `/lotl debug`.
