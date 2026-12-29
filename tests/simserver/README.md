# Simulated server test

A fake SA-MP/open.mp host (`simserver.c`) built on the reference
AMX VM in `source/amx`. It registers fake player/server natives
with honest in-memory per-player state, then plays three scripted
players against `gamemode.pwn`: connect, spawn, chat, commands,
disconnect, plus timers on a simulated clock. Every callback,
native call and player message is logged with a simulated
timestamp.

The gamemode exercises native hooking with players connected:
`hookcb OnPlayerConnect` with a banned-name chain cut,
`hookcb OnPlayerCommandText`, and `hookfn` on `printf` (with
`__args__`), `SendClientMessage`, `SetPlayerPos` and
`GivePlayerMoney`.

`check_log.py` verifies the SIMTEST markers in order and fails if
the banned player ever reaches the second hook link or the public.

CI: `.github/workflows/simserver.yml` builds everything 32-bit
(a 64-bit pawncc emits 64-bit-cell AMX and the reference VM
assumes a 32-bit host), compiles the gamemode, runs the simulated
server and checks the log.

This is a test harness, not a server: no networking, no sync.
