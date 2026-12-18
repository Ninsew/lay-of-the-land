# Lay of the Land

In WoW: Forever many trinkets, seals, rings and cloaks get a stronger effect in certain **biomes**: Forest, Desert, Snowy, Haunted and more. The game never tells you which biome you are standing in, and the biome does not always match what the terrain looks like.

**Lay of the Land** tells you, at a glance.

## Features

- **Minimap indicator.** A small bar under the minimap shows your current biomes in color, plus one icon per equipped biome item: green border when it is active here, grey when it is not. Hover it for details. Shift+drag to move it.
- **Zone banner.** When you enter a new zone, your biomes appear right under the zone name. If a biome item turns on or off, it says so: *The Desert Rose is now active*.
- **Item tooltips.** Every biome item gets a line: *Active here (Desert)* or *Inactive here, needs Desert*.
- **Learns your items.** Biome items are read from their own tooltip text, so new items work without an update (English client).
- **Subzones and dungeons.** Gadgetzan, Booty Bay, Everlook and other towns have their own biome, and dungeons use their own biomes instead of their zone's.
- **World map.** Point at a zone on the map to see its biomes. Works with OpenMap too.
- **Swap hints.** When a biome item in your bags would be active here and the one you wear is not, an amber button appears next to the indicator. One click swaps them, out of combat only, never automatically.
- **Light.** No libraries, no polling: it only checks when you change zone or gear.

## Commands

- `/lotl` - settings (or right-click the indicator)
- `/lotl where` - your biomes and location details
- `/lotl report` - one line to paste when a place shows the wrong biome
- `/lotl toast` - show the banner now
- `/lotl lock` / `/lotl unlock` / `/lotl reset` - indicator position

## FAQ

**Where does the biome data come from?**
The game has no way for addons to read the biome, so Lay of the Land uses a zone table based on Wowhead's datamined list for WoW: Forever.

**How accurate is it?**
As accurate as that list. Biomes are set per zone, and only some towns and places (Gadgetzan, Booty Bay, Everlook...) have their own. Everywhere else you see the zone's biomes, even if the spot you stand on looks different. "Active" means the item's biome matches the list; the addon does not yet check that the bonus is really on.

**My zone shows the wrong biome.**
Type `/lotl report` and paste the line in an issue on GitHub. That is all we need to fix it.

**Does it swap gear for me?**
Only when you click the swap button, and only out of combat. It only ever swaps one biome item for another, never your other gear.

## Planned

- Checking from your buffs and stats that a biome bonus is really on
- More languages

Source and issues: https://github.com/Ninsew/lay-of-the-land
