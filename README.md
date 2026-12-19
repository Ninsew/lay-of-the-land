# Lay of the Land

A WoW Forever addon that shows which biome you are standing in, and whether
your biome gear (trinkets, seals, rings, cloaks) is active right now.

Get it on [CurseForge](https://www.curseforge.com/projects/1883830)
or from [GitHub Releases](https://github.com/Ninsew/lay-of-the-land/releases).

![Minimap indicator](assets/screenshots/1-minimap-indicator.png)

The indicator under the minimap: your biomes in color, and one icon per
equipped biome item (green border = active here).

![Zone banner](assets/screenshots/2-zone-banner.png)

Entering a zone shows its biomes under the zone name.

![Settings](assets/screenshots/3-settings.png)

Biome data comes from Wowhead's Biomes Overview Guide (WoW: Forever 1.60.1).
Wrong biome somewhere? Type `/lotl report` and paste the line in an issue.

Help check the list: wear a biome item, play as usual, type `/lotl confirmed`
and send the text with the [report form](https://forms.gle/oqbSQ9qX6Gp8mDzE9) (no login).
[CONFIRMED.md](CONFIRMED.md) shows what is proven so far and what is most wanted.

## Limitations

- The game gives addons no direct way to read the biome. The addon shows what
  Wowhead's list says, so a mistake there is a mistake here, until a buff
  proves it wrong.
- Biomes are set per zone. Only some towns and places (Gadgetzan, Booty Bay,
  Everlook...) have more of their own, on top of the zone's. Everywhere else you see the zone's
  biomes, even if the spot you stand on looks different.
- "Should be active" means the item's biome matches the list. A check mark means
  the game itself shows the bonus as a buff. 36 of the 51
  known biome items have such a buff; use effects and procs do not.
- No buff does not prove that a bonus is off: it may need a mount, for example.
- New biome items are learned from tooltips on English clients only.

## Commands

- `/lotl` - settings
- `/lotl lock` / `/lotl unlock` - lock or unlock the indicator
- `/lotl reset` - reset the indicator position
- `/lotl where` - print your location details (for bug reports)
- `/lotl report` - a one-line report about this place, ready to copy
- `/lotl toast` - show the biome banner now; `/lotl toast on|off`
- `/lotl confirmed` - what your buffs have shown about biomes, ready to copy
- `/lotl forget` - forget biomes learned from your buffs
- `/lotl debug` - toggle debug output

## Development

The repository root is the addon folder. See `DECISIONS.md` for the
architecture and `tools/LotLProbe` for the phase 1 probe.

## Releasing

Push a version tag (`git tag v1.0.0 && git push origin v1.0.0`). The GitHub
Action in `.github/workflows/release.yml` runs the BigWigs packager, which
builds the zip, uploads it to CurseForge (project 1883830, needs the
`CF_API_KEY` repository secret) and creates a GitHub release.
`CHANGELOG.md` is used as the release notes.

## License

MIT
