# Lay of the Land

In WoW: Forever many trinkets, seals, rings and cloaks get a stronger effect in certain **biomes**: Forest, Desert, Snowy, Haunted and more. The game never tells you which biome you are standing in, and the biome does not always match what the terrain looks like.

**Lay of the Land** tells you, at a glance.

## Features

- **Minimap indicator.** A small bar under the minimap shows your current biomes in color, plus one icon per equipped biome item: green border when it is active here, grey when it is not. Hover it for details. Shift+drag to move it.
- **Zone banner.** When you enter a new zone, your biomes appear right under the zone name. If a biome item turns on or off, it says so: *The Desert Rose is now active*.
- **Item tooltips.** Every biome item gets a line: *Active here (Desert)* or *Inactive here, needs Desert*.
- **Learns your items.** Biome items are read from their own tooltip text, so new items work without an update (English client).
- **Subzones and dungeons.** Gadgetzan, Booty Bay, Everlook and other towns have their own biome, and dungeons use their own biomes instead of their zone's.
- **Light.** No libraries, no polling: it only checks when you change zone or gear.

## Commands

- `/lotl` - settings (or right-click the indicator)
- `/lotl where` - your biomes and location details
- `/lotl report` - one line to paste when a place shows the wrong biome
- `/lotl toast` - show the banner now
- `/lotl lock` / `/lotl unlock` / `/lotl reset` - indicator position

## FAQ

**Why is there a ~ before the biome name?**
The game has no way for addons to read the biome. The biome comes from a zone table based on Wowhead's datamined list. The ~ means that place has not been confirmed in game yet.

**My zone shows the wrong biome.**
Type `/lotl report` and paste the line in an issue on GitHub. That is all we need to fix it.

**Does it swap gear for me?**
Not yet. Swap hints are planned: a click to equip the right item, only out of combat, never automatic.

## Planned

- Swap hints from your bags
- Biome colors on the world map
- More languages

Source and issues: https://github.com/Ninsew/lay-of-the-land
