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
installed on the owner's PC declare. To be confirmed in game with
`/dump select(4, GetBuildInfo())`; the probe also records `GetBuildInfo()`.

## D-004 Detection strategy
**PENDING** the phase 1 probe results. See plan section 3.3:
A native API > B tooltip state > C hidden aura > D area table.
Expected outcome: B + D.
