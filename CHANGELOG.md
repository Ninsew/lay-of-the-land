# Changelog

## Unreleased
- Repository skeleton: TOC, core (events, SavedVariables, slash commands), English locale, biome and item seed data.
- Phase 1 probe addon `LotLProbe` (`tools/LotLProbe`).
- Area table for every zone, subzone exception, dungeon, raid and battleground (seed data from Wowhead, unverified).
- Item tooltips get a line: "Active here (Desert)" or "Inactive here, needs Desert". Hovering an item also teaches the addon its biomes.
- Settings panel (Esc > Options > AddOns, `/lotl`, or right-click the indicator).
- Biome banner under the game's zone text on every zone or biome change, with a line when gear turns on or off. `/lotl toast` shows it now, `/lotl toast on|off` toggles it.
- Minimap pill: current biomes in their colors, a dot per equipped biome item (green border = active, grey = not), hover tooltip, Shift+drag to move.
- Biome items are learned from their own tooltip ("in <Biome> areas"), with the seed list as fallback.
- Detection engine: `/lotl where` shows your biomes, `/lotl report` prints a report line.
