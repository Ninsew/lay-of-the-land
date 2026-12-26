# Decisions

A short log of architecture decisions. Newest at the bottom.

## D-001 Standalone addon
No required libraries and no dependency on other addons. LibDataBroker may be
added later as an optional embed. No code or data is copied from other biome
addons; everything comes from the game API and our own data files.

## D-002 Repository layout
The repository root is the addon folder itself (`Interface/AddOns/LayOfTheLand`),
so the working copy loads in game without copying. Files the game does not need
(`tools/`, `*.md` except README, `.pkgmeta`) are excluded from the release zip by
`.pkgmeta`.

The phase 1 probe lives in `tools/LotLProbe/`. The game only loads top-level
addon folders, so `Interface/AddOns/LotLProbe` is a directory junction pointing
at `tools/LotLProbe`. The junction was removed on 2026-12-18 after phase 1;
recreate it (`mklink /J`) to run the probe again.

## D-003 Interface version
`## Interface: 16001, 16002, 16003`. 16001 is what the other WoW Forever addons
installed on the owner's PC declare. **Confirmed in game on 2026-12-18:**
`/dump select(4, GetBuildInfo())` returns `16001`. 16002 and 16003 stay listed
so future client patches do not mark the addon out of date.

## D-004 Detection strategy
**Decided 2026-12-18: D (area table) is the source of truth for the biome.**
Tooltip text is parsed only to learn which biome an item needs (the
"in <Biome> areas" phrase), never to tell whether it is active.

Why: the probe found no biome API (A), no tooltip change (B) and no aura (C)
for conditional effects, and Wowhead's datamined zone table (biome is a flag in
the game's database files, not exposed to the API) gives full coverage of
zones, subzone exceptions, dungeons, raids and battlegrounds. Seed data:
`Data/Areas.lua`, every row `verified = false`. Lookup order: instanceID ->
subzone (area ID, then English name, scoped to its zone) -> uiMapID and parents
-> English zone name (for Forever zones with unknown uiMapIDs) -> unknown.

Still open: the Tanaris speed check (mounted run speed 11.20 -> about 11.98)
to confirm The Desert Rose really turns on where the table says Desert.
Stat checks may later upgrade a row from "likely" to "confirmed".

See plan section 3.3: A native API > B tooltip state > C hidden aura > D area table.

### Probe run 1: Burning Steppes / Dreadmaul Rock (2026-12-18)
Client 1.60.1 build 71542, interface 16001. Equipped: The Desert Rose (274648).

- **A. Native API: none.** No global, `C_*` or `Enum` name contains biome,
  habitat or landscape. "Environment" and "terrain" hits are unrelated
  (environmental damage, graphics options, garrison missions, and
  `GetCurrentEnvironment`, which returns the Lua environment). API docs load
  but have 0 matches.
- **B. Tooltip:** the biome line is
  `Equip: Increases mount speed by 7% in Desert areas.` in standard green
  (0, 1, 0), **outside** the desert. Either the color never changes or it
  only changes inside. Needs a run inside a desert to decide. Bag, equipped
  and hyperlink tooltips are identical; `C_TooltipInfo` works and gives line
  types (equip line = type 45). The phrase "in <Biome> areas" is a clean
  pattern for parsing biome names from tooltips; bare word matching gives
  false positives (Hearthstone "Stormwind City", "Volcanic Leggings").
- **C. Auras:** no biome aura outside the biome (`C_UnitAuras` works).
  Needs a run inside the biome.
- **D. Area data:** `C_MapExplorationInfo.GetExploredAreaIDsAtPosition`
  returns area IDs (249 = Dreadmaul Rock) and `C_Map.GetAreaInfo` names them.
  Usable for subzone keys, but only for explored areas.
- **Stats:** `GetUnitSpeed` run speed is measurable (7.14 on foot). Mounted
  run speed in vs. out of a desert is a direct check of whether The Desert
  Rose is active.

### Probe runs 2-4: Burning Steppes, Dun Morogh, Ironforge (2026-12-18)
All outside any desert, The Desert Rose equipped, mounted.

- **Speed baseline:** mounted ground run speed is 11.20 (7.0 x 1.60) in Burning
  Steppes and Ironforge, i.e. no Desert Rose bonus. On foot it is 7.14. Inside
  a desert an active Desert Rose should give about 11.98 (x1.07). Flying
  (Dun Morogh) reports current speed 30.4 but run speed 7.14, so only ground
  mounts are a usable check.
- **Tooltip and auras:** identical in all four runs (same green line, no
  biome aura). Still no in-biome comparison.
- **Area IDs are not subzones.** `GetExploredAreaIDsAtPosition` returns
  map-overlay areas: in Kharanos it returned 1537 "Ironforge"; in Burning
  Steppes it returned "Morgan's Vigil" while the subzone text was empty; in
  Ironforge city it returned nothing. Area IDs are supporting data only.
  Strategy D must key on `uiMapID` + subzone text (with a reverse lookup to
  English keys), as plan section 4.3 already says.

### Probe runs 5-6: Luffa on land vs. swimming, Loch Modan (2026-12-18)
Luffa (19141): `Use: Removes 1 Bleed effect. While in or on Water, removes all
Bleed, Disease, and Poison effects. (5 Min Cooldown)`.

- Tooltip text and color (0, 1, 0) are **identical** on land and while
  swimming (`IsSwimming()` true), in both the hidden tooltip and
  `C_TooltipInfo`. No aura appears in water. Watch mode saw no aura change and
  no water-related event (only `MIRROR_TIMER_START/STOP` for breath).
- Caveat: this is a *Use* effect, which the game may only check when used.
  The Desert Rose is an *Equip* effect and might still behave differently.
- **Leaning:** conditional effects do not seem to show their state in
  tooltips or auras. If the Tanaris run confirms this for The Desert Rose,
  the strategy is **D (area table) for the biome**, plus tooltip **parsing**
  (the "in <Biome> areas" phrase) to learn which biome each item needs, and
  stat checks (speed, AP) as an optional live confirmation.

## D-005 Treat the area table as correct (2026-12-18)
The owner decided to drop the "likely" state and the `~` marker: every table
row counts as confirmed. Wrong rows are fixed from player reports
(`/lotl report`). The Tanaris speed check is no longer a blocker.

## D-006 Find IDs for Forever-only places in game (2026-12-18)
Wowhead's zone lists are rendered by JavaScript, so uiMapIDs and area IDs for
Forever-only places (Riverglades, Mount Hyjal, Shen'dralas, Zephras Isle...)
could not be read from the web. `/lotl ids` scans C_Map.GetMapInfo (1-5000)
and C_Map.GetAreaInfo (1-40000) on an English client and saves a LOTLIDS line
to LayOfTheLandDB.idScan. Rows with an area ID now match by the localized
area name in every locale (zone, subzone and instance names).
Seed items: Rune of the Guard Captain is 19120 (Wowhead Forever). The other
name-only items stay name-only until we have their IDs; on English clients the
tooltip learner covers them anyway.

## D-007 Reopened: does the game show an active biome bonus? (2026-12-18)
D-004 says tooltips and auras do not change, but no probe run ever had an
*equip* biome item inside its own biome (The Desert Rose was only tested
outside deserts, Luffa is a *use* effect). Players on Reddit report a visible
+AP buff from Rune of the Guard Captain, and one suggested reading stats.
`/lotl check` (Check.lua, a local test script, not in the repository) records buffs, stats, run speed and tooltip lines to
settle it. Expected for The Desert Rose while mounted in a desert: run speed
about 11.98 with it, 11.20 without. Until there is a result, the area table
stays the source of truth.

Also open: whether Stormwind City counts as City (the table says Forest +
City, one player says no). Needs a City item, e.g. Black Horn Necklace.

Set bonuses: assumes the standard tooltip wording, "(4) Set: ..." for a bonus
that needs more pieces and "Set: ..." once it is on. Not yet seen in game for
the Krol'dok set.

**Result, outside the desert (2026-12-18, Felwood, mounted):** taking The
Desert Rose off and on changed no buff and no stat (run speed 11.41 both
times); the tooltip line stays (0, 1, 0). The owner remembers a buff reading
"Mounted speed increased by 7%" in Tanaris, which is missing in Felwood. Next:
the same run in a desert, to get the buff's spell ID.

**Result, inside a desert (2026-12-18, The Barrens / The Tidus Stair,
mounted):** the game shows the bonus as a buff. With The Desert Rose on, the
player has the buff "The Desert Rose" (spell 1294646), "In a Desert area,
mounted speed increased by 7%.", and run speed 11.69. Taking the item off
removes both (11.41); putting it on brings both back. The item tooltip does not
change. This corrects D-004: equip effects do show an aura in their biome.
- The buff has the item's name, and its text names the biome ("In a Desert
  area"), so other items may be detectable the same way. Only this one is
  proven. Reddit reports suggest Rune of the Guard Captain works alike.
- The speed gain is 4 points, not 7, probably because mount speed bonuses do
  not stack and a 3% one was already on. Buffs are a better signal than stats.
- Not known: whether the buff is there when not mounted.

**When live confirmation ships** (D-009; the files are updated, the live
page is not), update the "Limitations" section in README.md
and "How accurate is it?" in CURSEFORGE.md (and the live CurseForge page).

## D-008 World map line and OpenMap (2026-12-18)
UI/Map.lua draws its own text under the map's area label and changes nothing
on the map frame. With OpenMap the zone under the cursor comes from its public
API (`OpenMapAPI.CursorPosition`, `MapAt`); no OpenMap code or data is copied.
Its controller view is not supported.

## D-009 Buffs confirm, the table still guesses (2026-12-18)
Confirm.lua looks for buffs whose text says "In a <Biome> area" (or a known
spell ID, for other client languages).
- A buff adds its biome to the table's; it never removes one. It proves one
  biome, not that the others are wrong.
- A missing buff proves nothing, so nothing is marked inactive because of it.
- A buff that disagrees with the table counts only after 5 s in one place, as
  it may lag behind the zone change. Then the place (zone + subzone) is stored
  in LayOfTheLandDB.learned. Instance rooms without a subzone name are shown
  live but not stored: in Barrow Deeps the biome seems to differ by room.
- The "In a ..." wording is required because use effects ("in Desert areas")
  can leave a buff outside the biome.
- In combat the game may hide buffs: the last state is kept until you move.

## D-010 Towns add to their zone's biomes (2026-12-18)
Wowhead lists Gadgetzan as City only. In game The Desert Rose's buff ("In a
Desert area...") is on there, and it came back after taking the trinket off and
putting it on again inside Gadgetzan, so it was not left over from Tanaris.
The guide never says a subzone replaces its zone; that was our assumption.
- Detect.lua merges the zone's biomes into every subzone row with a parentMap.
- Only Gadgetzan + Desert is proven. Everlook, Booty Bay, Thalanaar, Ruins of
  Lordaeron and Gates of Ahn'Qiraj follow by inference. Everlook with a snowy
  item (Snowrunners) would be a good second check.
- Blackrock Mountain has no single parent zone and keeps its own row.
- 2026-12-22: a player's reports show a Forest buff (Stolen Power) in Everlook,
  which Wowhead lists as City only. A second town that has its zone's biome.
- Instances still never inherit.

## D-011 Keep a list of proven biomes (2026-12-18)
CONFIRMED.md holds one row per place + biome, only with proof from the game.
Proofs.lua saves every proof in LayOfTheLandDB.proven, also when the table was
right, after 5 s in one place. `/lotl confirmed` shows them in a copy window
(UI/Copy.lua), because chat text cannot be copied.
- The proven list never changes what the addon shows; `learned` does that.
- "listed" in those lines means the addon's table, after D-010's merging.
  Compare with Wowhead's own list when updating the count.

## D-012 Missing buffs, checksum, reminder (2026-12-18)
- No timer that checks every minute: buff, zone and mount events are faster and
  miss less. SavedVariables are written on /reload and logout anyway.
- LayOfTheLandDB.missing: no buff after 30 s in one place, item worn, mounted,
  buffs readable. Every item with a known buff (D-013); only The Desert Rose
  must also be mounted. Weak evidence; it never changes the display.
- `/lotl confirmed` stays readable and ends with a checksum instead of being
  encoded, so players see what they share. The code is public, so neither would
  stop forgery; CONFIRMED.md asks for two players or a screenshot for new
  biomes. Proofs.lua and tools/check_report.py must compute the same sum.
- The fields are separated by ";". With "|" the game would read "|new" as a
  line break and "|city" as a color code.
- The login reminder shows only when there is more unshared than last time.

## D-013 Biome items and their buffs from Wowhead (2026-12-18)
Sources: Wowhead's Forever item search (effect text "areas", "Stronghold") and
its tooltip data for each item and spell.
- Equip effects that only work in a biome are themselves the buff. Effects that
  are "doubled" or add something extra have a second spell for it, such as
  Snowrunners 1308352: "In a Snowy area, spell damage and healing increased by
  an additional 21". This is what the addon looks for, by spell ID, because the
  names differ (Grovewalker Treads -> "Grovewalker").
- Authority (1317999, 1287704) and Stolen Power (1318002, 1318003) exist twice
  with the same text. Which item uses which is unknown; either counts.
- Guidance of Ursoc and Predaceous Band share buff 1308520, whose text names no
  biome. Not used as proof until someone sees it go away outside forests.
- Sets with a biome bonus: Rotmender's Raiment, Krol'dok Battlegear, Violet
  Sorcerer's Vestments. All are procs, so they have no buff to look for. The
  real wording is "in Strongholds and Cities", without "areas".
- `absent` is stored once per zone, `missing` per subzone, to keep reports short.
- Only The Desert Rose's buff has been seen in game by us.

## D-014 How players send reports (2026-12-18)
Main way: a Google form without login or email (https://forms.gle/oqbSQ9qX6Gp8mDzE9), linked in the
copy window. Second: a GitHub issue form. `tools/summarize_reports.py` reads the
form's CSV and text files, checks each report and counts them per place.
The link is in released versions, so keep the form open, or keep its link alive.

## D-015 Every choice has a setting (2026-12-19)
The owner's rule: what the addon shows or says can be turned off in the
settings. A new visible feature gets its own checkbox. Defaults keep things as
they were, so an update changes nothing a player has already chosen.
The zone name's tooltip is hooked, not replaced: the game's text stays.

## D-016 Grow direction of the indicator (2026-12-19)
Asked for by a player: the indicator should grow left, right or both ways when
it gets wider. Setting `pill.grow` (CENTER, RIGHT, LEFT), a button in the
settings that steps through them. CENTER is the default, as before.
The pill is anchored by the edge it grows away from: LEFT edge for RIGHT, RIGHT
edge for LEFT, the center for CENTER. After a drag the addon saves that point
itself, worked out from GetLeft/GetRight/GetTop/GetBottom, instead of the point
the game picks (which depends on where on the screen it was dropped). Changing
the setting re-saves a moved pill where it stands, so it does not jump. The
default pill under the minimap lines up with the minimap's matching edge.
A button and not a dropdown: UIDropDownMenu may be missing or taint on this client.

## D-017 The Undergrove is Forest (2026-12-22)
The first place added from player reports alone: two reports from different
saved data show a Forest buff (Stolen Power) in Hyjal Caverns. Wowhead's list
does not have the place, so it may have more biomes than Forest.
- The reports give the zone name but not the instance's name, so inside an
  instance Detect.lua now also tries the zone name, after the ID and the
  instance name. Only instance and area rows match: outdoor zones still never
  give their biomes to an instance.
- No area ID yet, so it matches on English clients only (`/lotl ids` finds it).
- The Rootspire, Hyjal Summit and Pinnacle of the Dream wait for a second player.

## D-018 Hyjal Summit, Pinnacle of the Dream and The Rootspire are Forest (2026-12-26)
Added the same way as The Undergrove (D-017): no row in Wowhead's list, but
Forest buffs (Stolen Power, Authority) in reports from different saved data:
Hyjal Summit 3 players, The Rootspire 4, Pinnacle of the Dream 2. One Area row
each, matched by the zone name inside the instance; no area IDs yet, so English
clients only. Forest only: other biomes there are not tested.
Still one player and not added: The Barrow Deeps/Fungi Forest (Forest), the
cave outside Wailing Caverns (Underground), Krol'dok Stronghold (Marsh).
