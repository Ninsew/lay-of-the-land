"""Check a pasted /lotl confirmed report: python tools/check_report.py report.txt

Reads stdin without a file. Exit code 0 only if every report in the text is
whole and unedited. The checksum is no signature: the addon's code is public.
"""
import sys


def checksum(lines):
    h = 5381
    for line in lines:
        for byte in (line.strip(" \t\r\n") + "\n").encode("utf-8"):
            h = (h * 33 + byte) % 2**32
    return f"{h:08X}"


def reports(text):
    """Yield (lines, claimed checksum or None) for each report in the text."""
    lines = None
    for raw in text.lstrip("\ufeff").splitlines():
        line = raw.strip()
        if line.startswith("LOTLOK1;"):
            if lines:
                yield lines, None
            lines = [line]
        elif lines and line.startswith("CHECK;"):
            yield lines, line[6:].strip()
            lines = None
        elif lines and line:
            lines.append(line)
    if lines:
        yield lines, None


def main():
    if len(sys.argv) > 1:
        with open(sys.argv[1], encoding="utf-8") as f:
            text = f.read()
    else:
        text = sys.stdin.buffer.read().decode("utf-8")
    sys.stdout.reconfigure(encoding="utf-8")
    found, ok = False, True
    for lines, claimed in reports(text):
        found = True
        good = claimed == checksum(lines)
        ok = ok and good
        state = "OK" if good else "NO CHECKSUM" if claimed is None else "EDITED OR CUT OFF"
        print(f"{state}: {lines[0]}")
        for status, meaning in (("new", "proven, not in the list"),
                                ("missing", "in the list, but no buff"),
                                ("listed", "proven, in the list"),
                                ("absent", "no buff, not in the list")):
            rows = [l for l in lines[1:] if l.endswith(";" + status)]
            if rows:
                print(f"  {meaning}:")
                for row in rows:
                    print(f"    {row}")
    if not found:
        print("No report found.")
    return 0 if found and ok else 1


if __name__ == "__main__":
    sys.exit(main())
