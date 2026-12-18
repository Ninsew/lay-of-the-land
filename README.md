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

## Limitations

- The game gives addons no way to read the biome. The addon shows what
  Wowhead's list says, so a mistake there is a mistake here.
- Biomes are set per zone. Only some towns and places (Gadgetzan, Booty Bay,
  Everlook...) have their own in that list. Everywhere else you see the zone's
  biomes, even if the spot you stand on looks different.
- "Active" means the item's biome matches the list. The addon does not yet
  check that the bonus is really on.
- New biome items are learned from tooltips on English clients only.

## Commands

- `/lotl` - settings
- `/lotl lock` / `/lotl unlock` - lock or unlock the indicator
- `/lotl reset` - reset the indicator position
- `/lotl where` - print your location details (for bug reports)
- `/lotl report` - print a one-line report string
- `/lotl toast` - show the biome banner now; `/lotl toast on|off`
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
