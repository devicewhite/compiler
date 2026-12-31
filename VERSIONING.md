# Versioning

This compiler reports the official Pawn version **3.10.11**
(`__Pawn` = `0x030A`, `__PawnBuild` = 11) and carries the Gato
version separately. The Pawn version never moves for our additions:
includes gate features on `__Pawn`/`__PawnBuild`, and feature
detection for our syntax belongs to the syntax itself, not to a
borrowed version number.

Current Gato version: **2.2.7.61**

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
- **1.4.6.35** — the Neon version constants themselves (`__neon_major__` and friends), exposed to scripts as builtin constants. Build 35 is the Actions run count of the snapshot this version was counted from (23 Tests, 8 Integration, 1 Simulated server, 3 Release binaries); the runs its own push created do not rewrite it.
- **2.0.6.54** — incompatible break: `hook`, `hookfn`, `hookcb` and `__args__` became reserved words, recognized by the compiler like `stock`/`public`/`__emit`, instead of contextual names. They can no longer name a user variable, function, parameter or tag, and `defined` on them is error 020 like `defined stock`; feature detection is `defined __neon_major__`. A user macro with one of those names still wins (textual substitution runs before the lexer, like `#define stock`), and the long forms `hook function` / `hook callback` keep working, with `function`/`callback` still ordinary names elsewhere. Major 2, minor reset to 0, patch keeps the cumulative 6. Build 54 is the cumulative Actions run count of the fork timeline at the snapshot: 49 runs of the pre-fork repository plus 5 runs of the recreated public fork; the runs its own push creates do not rewrite it.

- **2.1.6.56** — native closures: `inline Name(params) { ... }` inside a function captures the enclosing locals by reference (scalars, and arrays/strings of compile-time-known size by content), `inline Name` passes the closure where a `Func:callback<...>` is expected, and the receiver calls it directly with the signature checked at compile time (errors 119-123). Contexts are allocated from a compiler-generated arena, one per invocation of the enclosing function, reference-counted with `inline_claim`/`inline_release`; a closure that does not escape is released automatically when the enclosing function returns. `inline` is a reserved word. In the same version the compiler was renamed from Neon to Gato: the version constants are now `__gato_major__`/`__gato_minor__`/`__gato_patch__`/`__gato_build__` (the `__neon_*__` names no longer exist, so feature detection must move to `defined __gato_major__`). Minor +1 for the closure addition; the rename rides along in the same version by the owner's decision. Build 56 is the cumulative Actions run count at the snapshot: 49 runs of the pre-fork repository plus 7 runs of the recreated public fork; the runs its own push creates do not rewrite it.

- **2.1.7.58** — correction: two closure misuses that compiled silently now fail at compile time. Declaring `inline` inside a loop reused the enclosing invocation's context on every iteration, so closures stored per iteration shared one context and overwrote each other; it is now error 124 (declare outside the loop or use a factory function). Storing a closure in a `Func:` variable declared without a signature lost the signature, so the value could never be called or checked again; it is now error 125 at the assignment. Patch +1 for the correction; the README was slimmed down in the same version, keeping only what a user needs to use the additions, with the removed edge cases covered by these errors instead of documentation. Build 58 is the cumulative Actions run count at the snapshot: 49 runs of the pre-fork repository plus 9 runs of the recreated public fork; the runs its own push creates do not rewrite it.

- **2.2.7.61** — string templates: `"{}".format(valor)` on a string literal, where each `{}` pair is one placeholder filled in order from the arguments (array/string as `%s`, `Float:` as `%f`, anything else as `%d`), `\{` is a literal `{`, a lone `}` and `%` are literal, and a placeholder/argument mismatch or a missing `format` native declaration is error 126. It lowers to the script's own `format` native writing into a compiler-generated 512-cell buffer per expression. Minor +1 for the addition; the branch was renamed from `neon` to `gato` in the same version by the owner's decision. Build 61 is the cumulative Actions run count at the snapshot: 49 runs of the pre-fork repository plus 12 runs of the recreated public fork; the runs its own push creates do not rewrite it.

## Commit to version attribution

| Commit | Version |
|---|---|
| Native hooking (hookfn and hookcb) | 1.1.0.4 |
| Fix hookcb substitute codegen | 1.1.1.5 |
| Open.mp server integration test (infra) | 1.1.1.13 |
| Keep hook substitutes reachable | 1.1.2.15 |
| `__args__` variadic forwarding | 1.2.2.19 |
| Simulated server runner (infra) | 1.2.2.21 |
| printf signature check + `sc_error()` | 1.2.4.23 |
| GunGame hook demo (infra) | 1.2.4.25 |
| Release workflow (packaging) | 1.2.4.29 |
| Do not link pthread on Android | 1.2.5.31 |
| Find include/ next to static pawncc | 1.2.6.34 |
| `#module` directive | 1.3.6.35 |
| Neon version constants | 1.4.6.35 |
| CI-only fixes after 1.4.6.35 | 1.4.6.35 (unchanged) |
| Reserved hook keywords (incompatible break) | 2.0.6.54 |
| Native inline closures + rename to Gato | 2.1.6.56 |
| Closure misuse errors 124/125 + slim README | 2.1.7.58 |
| String templates `"{}".format(...)` + branch rename to `gato` | 2.2.7.61 |

Build is the cumulative GitHub Actions run count of this fork at
each point of the real timeline, taken from the numbered workflow
runs (Tests, Integration, Simulated server, Release binaries).
Two folded pieces make the attribution approximate in exactly two
places, both noted in their commit messages: the return classes
were folded into 1.1.0.4 from a later stage, so their runs (and
the short-lived 3.11.11 bump run) are counted at the
release-workflow commit; and the hooktest entry-point commit was
folded into the integration-test commit, so its runs are counted
by the `__args__` commit. Everywhere else the build is the exact
run count through that stage. The constants are registered in
`sc1.c` next to `__Pawn`/`__PawnBuild`, with values in
`source/compiler/CMakeLists.txt` (`GATO_VERSION_*`) flowing
through `version.h`.
