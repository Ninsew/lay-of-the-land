# Lay of the Land

A WoW Forever addon that shows which biome you are standing in, and whether
your biome gear (trinkets, seals, rings, cloaks) is active right now.

**Status:** phase 1, detection spike. Not usable yet.

## Commands

- `/lotl` - settings
- `/lotl lock` / `/lotl unlock` - lock or unlock the indicator
- `/lotl reset` - reset the indicator position
- `/lotl where` - print your location details (for bug reports)
- `/lotl report` - print a one-line report string
- `/lotl debug` - toggle debug output

## Development

The repository root is the addon folder. See `DECISIONS.md` for the
architecture and `tools/LotLProbe` for the phase 1 probe.

## License

MIT
