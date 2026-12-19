# Lay of the Land

World of Warcraft: Forever addon (Interface 16001, Lua 5.1, Classic-era API on a
retail-like client). Shows the current biome and whether biome gear is active.

Working notes, tests and the to-do list are in a separate private repo,
`lay-of-the-land-notes`. If it is available next to this one, read its
`CLAUDE.md` and `STATUS.md` first, and update `STATUS.md` when done.

## Rules
- Everything in this repo is in English: code, comments, in-game text, docs.
- No libraries. Never copy code or data from other biome addons.
- Guard every game API that may be missing, hidden (`issecretvalue`) or blocked
  in combat. Nothing is equipped, sent or posted automatically.
- Every visible feature gets a setting (`DECISIONS.md` D-015). Strings go in
  `Locale/enUS.lua`.
- `DECISIONS.md` says why things are as they are. Read it before changing
  detection, and add an entry for each new decision.
- A biome counts as proven only by a buff seen in game. Add proofs to
  `CONFIRMED.md` and update its count.
- Player reports: `python tools/check_report.py FILE` for one,
  `python tools/summarize_reports.py FILE.csv` for the form's answers.
- Keep personal details out of this public repo.

## Release
Only when the owner says so: rename "Unreleased" in `CHANGELOG.md`, commit, push
tag `vX.Y.Z`. The GitHub Action builds the zip and uploads it to CurseForge.
`CURSEFORGE.md` is the project page's text; it is pasted there by hand.
