#!/usr/bin/env python3
"""Check the simserver log from the simulated-player gamemode.

Every expected SIMTEST marker must appear, in order. Markers from
the cut connect chain (the banned player reaching the second hook
link or the public) must never appear. Exits non-zero on any
mismatch so the workflow fails instead of relying on eyeballing.
"""

import sys

EXPECTED = [
    "SIMTEST gamemode-init",
    # Player 0 connects: hook1 -> hook2 -> public, welcome, taxed money.
    "SIMTEST connect-hook1 playerid=0 name=DeviceBlack",
    "SIMTEST connect-hook2 playerid=0",
    "SIMTEST connect-final playerid=0 name=DeviceBlack",
    "[Sim] Bem-vindo ao servidor simulado",
    "SIMTEST money-hook playerid=0 amount=1000 taxed=900",
    # Spawn teleports through the SetPlayerPos hook (+0.5 on z).
    "SIMTEST spawn playerid=0",
    "SIMTEST pos-hook playerid=0 z=15.00 -> 15.50",
    "SIMTEST text playerid=0",
    # Commands pass through the OnPlayerCommandText hook link.
    "SIMTEST command-hook playerid=0 cmd=/pos",
    "SIMTEST command-pos playerid=0 z=15.50",
    "SIMTEST command-hook playerid=0 cmd=/dinheiro",
    "SIMTEST money-hook playerid=0 amount=500 taxed=450",
    "SIMTEST command-money playerid=0 balance=1350",
    "SIMTEST command-hook playerid=0 cmd=/curar",
    "SIMTEST command-heal playerid=0",
    # Player 1 is banned by name: chain cut in the first link.
    "SIMTEST connect-hook1 playerid=1 name=CheaterBanido",
    "SIMTEST connect-cut banned name=CheaterBanido",
    "Ban(playerid=1)",
    "SIMTEST disconnect playerid=1 reason=2",
    # The gamemode timer fires on the simulated clock.
    "SIMTEST timer fired",
    # Player 2 connects, teleports and earns, hooks apply again.
    "SIMTEST connect-hook1 playerid=2 name=Mikael",
    "SIMTEST connect-hook2 playerid=2",
    "SIMTEST connect-final playerid=2 name=Mikael",
    "SIMTEST spawn playerid=2",
    "SIMTEST command-hook playerid=2 cmd=/teleporte",
    "SIMTEST pos-hook playerid=2 z=10.00 -> 10.50",
    "SIMTEST command-hook playerid=2 cmd=/dinheiro",
    "SIMTEST command-money playerid=2 balance=1350",
    "SIMTEST text playerid=2",
    "SIMTEST disconnect playerid=0 reason=1",
    "SIMTEST disconnect playerid=2 reason=1",
    "SIMTEST gamemode-exit",
    "simserver done",
]

FORBIDDEN = [
    # The banned player must never reach the second link or public.
    "SIMTEST connect-hook2 playerid=1",
    "SIMTEST connect-final playerid=1",
    "SIMTEST spawn playerid=1",
]


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: check_log.py <simserver-log>", file=sys.stderr)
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
        print("simserver log check FAILED:")
        for failure in failures:
            print(f"  - {failure}")
        return 1

    print(f"simserver log check passed: {len(EXPECTED)} markers in order, "
          f"{len(FORBIDDEN)} forbidden markers absent")
    return 0


if __name__ == "__main__":
    sys.exit(main())
