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
at `tools/LotLProbe`. Delete the junction once phase 1 is done.

## D-003 Interface version
`## Interface: 16001, 16002, 16003`. 16001 is what the other WoW Forever addons
installed on the owner's PC declare. **Confirmed in game on 2026-12-18:**
`/dump select(4, GetBuildInfo())` returns `16001`. 16002 and 16003 stay listed
so future client patches do not mark the addon out of date.

## D-004 Detection strategy
**PENDING** the phase 1 probe results. See plan section 3.3:
A native API > B tooltip state > C hidden aura > D area table.
Expected outcome: B + D.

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
