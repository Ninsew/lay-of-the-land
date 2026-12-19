# Lay of the Land

In WoW: Forever many trinkets, seals, rings and cloaks get a stronger effect in certain **biomes**: Forest, Desert, Snowy, Haunted and more. The game never tells you which biome you are standing in, and the biome does not always match what the terrain looks like.

**Lay of the Land** tells you, at a glance.

## Features

- **Minimap indicator.** A small bar under the minimap shows your current biomes in color, plus one icon per equipped biome item: green border when it is active here, grey when it is not. Hover it for details. Shift+drag to move it, and choose whether it grows to the left, to the right or both ways.
- **Zone name tooltip.** Point at the zone name by the minimap to see your biomes and biome gear, even with the indicator hidden.
- **Zone banner.** When you enter a new zone, your biomes appear right under the zone name. If a biome item turns on or off, it says so: *The Desert Rose is now active*.
- **Item tooltips.** Every biome item gets a line: *Should be active here (Desert)* or *Inactive here, needs Desert*.
- **Learns your items.** Biome items are read from their own tooltip text, so new items work without an update (English client).
- **Subzones and dungeons.** Gadgetzan, Booty Bay, Everlook and other towns add their own biome to the zone's, and dungeons use their own biomes instead of their zone's.
- **Confirmed by the game.** When the game shows a buff for your biome item, its icon gets a check mark. If that buff proves the list wrong for a place, the addon remembers it.
- **World map.** Point at a zone on the map to see its biomes. Works with OpenMap too.
- **Swap hints.** When a biome item in your bags would be active here and the one you wear is not, an amber button appears next to the indicator. One click swaps them, out of combat only, never automatically.
- **Your choice.** Every part can be turned on or off in the settings.
- **Light.** No libraries, no polling: it only checks when your zone, gear or buffs change.

## Commands

- `/lotl` - settings (or right-click the indicator)
- `/lotl where` - your biomes and location details
- `/lotl confirmed` - what your buffs have shown about biomes, ready to copy and share (nothing is sent by itself)
- `/lotl report` - one line to paste when a place shows the wrong biome
- `/lotl toast` - show the banner now
- `/lotl lock` / `/lotl unlock` / `/lotl reset` - indicator position

## FAQ

**Where does the biome data come from?**
The game has no direct way for addons to read the biome, so Lay of the Land uses a zone table based on Wowhead's datamined list for WoW: Forever.

**How accurate is it?**
As accurate as that list. Biomes are set per zone, and only some towns and places (Gadgetzan, Booty Bay, Everlook...) have more of their own. Everywhere else you see the zone's biomes, even if the spot you stand on looks different. "Should be active" means the item's biome matches the list. A check mark means the game itself shows the bonus as a buff, so it is really on. 36 of the 51 known biome items have such a buff; use effects and procs do not.

**My zone shows the wrong biome.**
Type `/lotl report` and paste the line in an issue on GitHub. That is all we need to fix it.

**Want to help check the biome list?** Wear a biome item and play as usual. Then type `/lotl confirmed` and send the text with the [report form](https://forms.gle/oqbSQ9qX6Gp8mDzE9). No login needed. [What is proven so far, and what is most wanted](https://github.com/Ninsew/lay-of-the-land/blob/main/CONFIRMED.md).

**Does it swap gear for me?**
Only when you click the swap button, and only out of combat. It only ever swaps one biome item for another, never your other gear.

## Planned

- More languages

Source and issues: https://github.com/Ninsew/lay-of-the-land
