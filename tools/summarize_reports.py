"""Sum up many /lotl confirmed reports for CONFIRMED.md.

    python tools/summarize_reports.py responses.csv more.txt ...

Takes the Google form's responses (.csv) and text files. Reports that are
edited or cut off are listed and left out. Each person (form row, or report in
a text file) counts once per place, biome and status; the same report sent
twice counts once.
"""
import csv
import sys
from collections import defaultdict

from check_report import checksum, reports

ADVICE = {
    "new": lambda n: "two or more reports: check that they are different players" if n >= 2 else "needs a second player or a screenshot",
    "listed": lambda n: "enough",
    "missing": lambda n: "ask for another test; never enough alone",
    "absent": lambda n: "matches the list",
}


def texts(path):
    if path.lower().endswith(".csv"):
        with open(path, encoding="utf-8-sig", newline="") as f:
            for number, row in enumerate(csv.reader(f), 1):
                for cell in row:
                    if "LOTLOK1;" in cell:
                        yield f"{path} row {number}", cell
    else:
        with open(path, encoding="utf-8-sig") as f:
            yield path, f.read()


def main(paths):
    sys.stdout.reconfigure(encoding="utf-8")
    seen, rejected, good = set(), [], 0
    found = defaultdict(list)  # (status, place, biome) -> lines
    for path in paths:
        for source, text in texts(path):
            for lines, claimed in reports(text):
                if claimed != checksum(lines):
                    rejected.append(f"{source}: {'no checksum' if claimed is None else 'edited or cut off'}")
                    continue
                if tuple(lines) in seen:
                    continue
                seen.add(tuple(lines))
                good += 1
                for line in lines[1:]:
                    parts = line.split(";")
                    if len(parts) == 7:
                        found[parts[6], parts[0], parts[1]].append(parts)
    print(f"{good} good reports, {len(rejected)} left out")
    for line in rejected:
        print(f"  left out: {line}")
    for status in ("new", "missing", "listed", "absent"):
        rows = sorted((k, v) for k, v in found.items() if k[0] == status)
        if not rows:
            continue
        print(f"\n{status} ({len(rows)})")
        for (_, place, biome), lines in rows:
            buffs = ", ".join(sorted({p[2] for p in lines}))
            spots = ", ".join(sorted({p[3][3:] or "-" for p in lines}))
            print(f"  {place} | {biome} | reports: {len(lines)} | {buffs} | {spots} | {ADVICE[status](len(lines))}")
    places = defaultdict(set)
    for status, place, biome in found:
        places[place, biome].add(status)
    clash = [k for k, s in places.items() if s & {"new", "listed"} and s & {"missing", "absent"}]
    if clash:
        print("\nDisagreements:")
        for place, biome in sorted(clash):
            print(f"  {place} | {biome}")
    return 0


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    sys.exit(main(sys.argv[1:]))
