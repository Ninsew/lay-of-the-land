# Changelog

## 1.4.2 (2026-12-26)
- Hyjal Summit, Pinnacle of the Dream and The Rootspire count as Forest, proven by player reports. Thanks to The Hexpert, eggler, Gotrik Gurnesson/Denethal and an anonymous player! (English clients only for now.)

## 1.4.1 (2026-12-22)
- The Undergrove counts as Forest, proven by player reports. Thanks to The Hexpert and an anonymous player! (English clients only for now.)

## 1.4.0 (2026-12-19)
- Point at the zone name by the minimap to see your biomes, and whether your biome gear is active. Works with the indicator hidden.
- More settings: the indicator's background and check marks, the zone name's tooltip and its gear lines, gear and swap lines in the banner, how long the banner stays, and the chat line when a buff proves the list wrong.
- The settings page scrolls.
- Choose which way the minimap indicator grows when it gets wider: centered, to the right or to the left. The other edge stays put.

## 1.3.0 (2026-12-19)
- Confirmed by the game: when the game shows a buff for your biome item (like "In a Desert area, mounted speed increased by 7%"), its icon gets a check mark and the tooltip says so. Without the buff, the tooltip now says "Should be active here".
- If such a buff proves a biome the list does not have for a place, the addon shows it, remembers the place and asks you to share it.
- Towns now have their zone's biomes as well as their own: Gadgetzan counts as Desert and Wasteland, not only City. Proven in Gadgetzan; the same rule is used for Everlook, Booty Bay, Thalanaar, Ruins of Lordaeron and Gates of Ahn'Qiraj.
- 51 biome items are now known by ID, 14 of them new (Snowrunners, Grovewalker Treads, Phantomspeaker Mask...). 36 of them have a buff the addon recognizes, also when the buff has another name than the item.
- Fixed: effects that are stronger "in Strongholds and Cities" were not recognized, so the set bonuses of Krol'dok Battlegear and Violet Sorcerer's Vestments were missed.
- `/lotl confirmed` lists what your buffs have shown, in a window you can copy from: proven biomes, and places where an item's buff should have been there but was not. The window has a link to a form where you can send it, no login needed. Nothing is sent by itself.
- A chat line at login when there is something new to share. Turn it off in the settings.
- `/lotl report` opens in the same window, so it can be copied.
- `/lotl forget` forgets the biomes learned this way.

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
