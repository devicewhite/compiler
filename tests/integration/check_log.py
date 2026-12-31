#!/usr/bin/env python3
"""Check the open.mp server log from the hooktest gamemode.

Every expected HOOKTEST marker must appear, in order. Markers from
the cut chain must never appear. Exits non-zero on any mismatch so
the workflow fails instead of relying on eyeballing the log.
"""

import sys

EXPECTED = [
    "HOOKTEST cb-hook1",
    "HOOKTEST cb-hook2",
    "HOOKTEST cb-final",
    "HOOKTEST stock before=1 after=111",
    "HOOKTEST native-hook text=Hook Test",
    "HOOKTEST cut-hook1",
    "HOOKTEST cut result=7",
    "HOOKTEST args relay=60",
    "HOOKTEST args printf=42 oi",
    "HOOKTEST format nivel=8 conjunto={total}",
    "HOOKTEST timer value=111",
    "HOOKTEST done",
]

FORBIDDEN = [
    "HOOKTEST cut-hook2-MUST-NOT-PRINT",
    "HOOKTEST cut-final-MUST-NOT-PRINT",
]


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: check_log.py <server-log>", file=sys.stderr)
        return 2

    with open(sys.argv[1], encoding="utf-8", errors="replace") as handle:
        lines = handle.read().splitlines()

    failures = []

    for marker in FORBIDDEN:
        if any(marker in line for line in lines):
            failures.append(f"forbidden marker printed: {marker}")

    position = 0
    for marker in EXPECTED:
        found = None
        for index in range(position, len(lines)):
            if marker in lines[index]:
                found = index
                break
        if found is None:
            failures.append(f"missing or out-of-order marker: {marker}")
        else:
            position = found + 1

    if failures:
        print("hooktest log check FAILED:")
        for failure in failures:
            print(f"  - {failure}")
        return 1

    print(f"hooktest log check passed: {len(EXPECTED)} markers in order, "
          f"{len(FORBIDDEN)} forbidden markers absent")
    return 0


if __name__ == "__main__":
    sys.exit(main())
