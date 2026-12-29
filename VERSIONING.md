# Versioning

This compiler reports the official Pawn version **3.10.11**
(`__Pawn` = `0x030A`, `__PawnBuild` = 11) and carries the Neon
version separately. The Pawn version never moves for our additions:
includes gate features on `__Pawn`/`__PawnBuild`, and feature
detection for our syntax belongs to the syntax itself, not to a
borrowed version number.

Current Neon version: **1.3.6.35**

## How the numbers move

- Major: incompatible break only.
- Minor: +1 per addition as the user sees it — a feature, not an
  implementation stage. Internal stages of one feature and
  packaging/distribution work do not count.
- Patch: cumulative count of product corrections. Test/CI-only
  fixes do not count.
- Build: cumulative count of GitHub Actions runs of this fork up
  to that point in the real timeline. Every commit below carries
  the build count of its moment; the number assigned to a version
  is frozen and later CI runs of the same version do not rewrite
  it.

## History

- **1.1.0.4** — native hooking: `hookfn` / `hook function` and `hookcb` / `hook callback` with a generated dispatcher, custom hook errors, composition with manual ALS/`#define` hooking, and the logic/rational/integer return classes. (Return classes folded in from a later stage; their runs are counted at the release-workflow commit below.)
- **1.1.1.5** — correction: `hookcb` substitute code generation (a public defined before the hooks recursed forever).
- **1.1.2.15** — correction: hook substitutes kept reachable in referrer reduction (a stock only called from a substitute lost its body).
- **1.2.2.19** — `__args__` variadic argument forwarding, with its custom error 117.
- **1.2.4.23** — two corrections: variadic tag lists may narrow but never widen (the `printf` hook signature check), and `error()` renamed to `sc_error()` so the C library `error()` can no longer hijack diagnostics.
- **1.2.5.31** — correction: Android/Termux build no longer links `libpthread` (bionic carries it in libc).
- **1.2.6.34** — correction: statically linked Linux pawncc finds `include/` next to itself (BinReloc fallback through `/proc/self/exe`).
- **1.3.6.35** — `#module` directive to alias generated hook names.
