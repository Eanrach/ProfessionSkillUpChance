"""Generate the addon's breakpoint table from Blizzard's SkillLineAbility data.

Input : CSV export of wago.tools/db2/SkillLineAbility for the retail build
        (TrivialSkillLineRankLow = yellow level, TrivialSkillLineRankHigh = grey level).
Output: ProfessionSkillUpChance/Breakpoints.lua in this addon's own format.

Usage: python generate_breakpoints.py <SkillLineAbility.csv> <build> <out.lua>
"""
import csv
import io
import sys
from pathlib import Path

LUA_ESCAPES = {"\\", '"', "\n", "\r"}


def main() -> int:
    if len(sys.argv) != 4:
        print(__doc__)
        return 2
    csv_path, build, out_path = Path(sys.argv[1]), sys.argv[2], Path(sys.argv[3])
    rows = list(csv.DictReader(io.StringIO(csv_path.read_text(encoding="utf-8-sig"))))

    records = []
    for r in rows:
        try:
            ability_id = int(r["ID"])
            yellow = int(r["TrivialSkillLineRankLow"])
            grey = int(r["TrivialSkillLineRankHigh"])
        except (KeyError, ValueError):
            continue
        # A chance can only be drawn between a yellow and a grey level above it.
        if yellow > 0 and grey > yellow:
            records.append((ability_id, yellow, grey))
    records.sort()

    payload = "".join(f"{i},{y},{g};" for i, y, g in records)
    assert not any(c in payload for c in "\n\r\"\\")

    lines = [
        "-- Profession Skill-Up Chance: retail skill-up breakpoints.",
        f"-- Generated from Blizzard's SkillLineAbility table, build {build} (exported from wago.tools).",
        "-- Do not edit by hand; regenerate with tools/generate_breakpoints.py from the CSV export.",
        "-- Record format: \"skillLineAbilityID,yellowLevel,greyLevel;\" repeated.",
        "local _, ns = ...",
        f'ns.BREAKPOINTS_BUILD = "{build}"',
        f'ns.BREAKPOINTS = "{payload}"',
        "",
    ]
    out_path.write_text("\n".join(lines), encoding="utf-8", newline="\n")
    print(f"{len(records)} records -> {out_path} ({out_path.stat().st_size} bytes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
