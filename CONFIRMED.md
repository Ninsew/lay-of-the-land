# Confirmed biomes

Biomes the game itself has proven, by showing the buff of a biome item ("In a
Desert area, ..."). One buff proves one biome in one place, so each row is a
place **and** a biome.

**Confirmed: 3 of the 216 place + biome pairs in Wowhead's list, plus 1 pair
the list does not have.**

| Place | Biome | In Wowhead's list | Item (buff) | Proof | Date |
|---|---|---|---|---|---|
| The Barrens (The Tidus Stair, Northwatch Hold) | Desert | Yes | The Desert Rose (1294646) | Log: buff and speed went and came back with the trinket | 2026-12-18 |
| Gadgetzan | Desert | No, only City | The Desert Rose (1294646) | Screenshot; buff came back after taking the trinket off and on there; report | 2026-12-18 |
| Tanaris | Desert | Yes | The Desert Rose (1294646) | Report | 2026-12-19 |
| Durotar | Desert | Yes | The Desert Rose (1294646) | Saved data | 2026-12-19 |

## Most wanted

Tests that would settle the most. Any other biome item helps too.

| Where | With | Why |
|---|---|---|
| Everlook | Snowrunners, or another snowy item | Do towns get their zone's biomes, as in Gadgetzan? |
| Barrow Deeps, room by room | Snowrunners | Can the biome change inside a raid? |
| Stormwind City, Booty Bay | Rune of the Guard Captain, or another forest item | Towns and capitals in forest zones |
| Any capital or neutral town | Black Horn Necklace | No City proof at all yet |
| Thousand Needles, Desolace, Silithus | The Desert Rose, mounted | Quick rides, one biome each |

## Waiting for proof

| Place | Biome | What we have |
|---|---|---|
| Barrow Deeps (Sonya's platform) | Snowy | Reddit: Snowrunners active on the platform, not in the corridor before it or the prison |

## No buff seen

Weak evidence: a missing buff can have other reasons. Here the player was
mounted, which is enough for The Desert Rose elsewhere.

| Place | Biome | Item | Date |
|---|---|---|---|
| Felwood (Talonbranch Glade) | Desert (not in the list either) | The Desert Rose | 2026-12-18 |
| Un'Goro Crater (The Marshlands) | Desert (not in the list either) | The Desert Rose | 2026-12-18 |
| Teldrassil (Rut'theran Village) | Desert (not in the list either) | The Desert Rose | 2026-12-19 |

## How to help

Play with a biome item on. After about five seconds in a place where its buff
shows, the addon saves the proof. Type `/lotl confirmed`, copy the lines and
send them one of these ways:

- [Report form](https://forms.gle/oqbSQ9qX6Gp8mDzE9) - no login, no email
- [GitHub issue](https://github.com/Ninsew/lay-of-the-land/issues/new?template=biome-report.yml) - needs an account

Nothing is sent by itself, and the text has no character name in it.

Each line is: place, biome, buff and spell ID, subzone, map ID, date, status.

| Status | Meaning |
|---|---|
| `listed` | The buff was there, and the addon's list has the biome |
| `new` | The buff was there, but the list does not have the biome |
| `missing` | The list has the biome, but the buff did not come (30 s with the item on; The Desert Rose: mounted) |
| `absent` | No buff, and the list does not have the biome either |

36 biome items have a buff the addon can look for (`Data/Items.lua`, from
Wowhead's database). Only The Desert Rose's has been seen in game by us, so a
first sighting of any other item's buff is worth reporting too.

## Rules for this list

- Check a report first: `python tools/check_report.py report.txt`. The checksum
  shows cut-off or edited text. It cannot stop a determined cheater.
- Many reports: `python tools/summarize_reports.py responses.csv more.txt`.
- `listed`: one whole report is enough.
- `new`: two different players, or one with a screenshot.
- `missing`: never enough alone to remove a biome; ask for a second test.

## Thanks

Nobody yet. Send a report with a name and you will be the first.
