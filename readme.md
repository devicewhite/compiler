# Gato Pawn Compiler

[![Tests](https://github.com/devicewhite/compiler/actions/workflows/tests.yml/badge.svg?branch=gato)](https://github.com/devicewhite/compiler/actions/workflows/tests.yml)
[![Integration (open.mp server)](https://github.com/devicewhite/compiler/actions/workflows/integration.yml/badge.svg?branch=gato)](https://github.com/devicewhite/compiler/actions/workflows/integration.yml)
[![Release binaries](https://github.com/devicewhite/compiler/actions/workflows/release.yml/badge.svg?branch=gato)](https://github.com/devicewhite/compiler/actions/workflows/release.yml)

Gato is a fork of the
[open.mp Pawn compiler](https://github.com/openmultiplayer/compiler)
that adds native hooking, closures and string templates to the
language. Everything
else is the upstream compiler, unchanged: existing code compiles
as before, the Pawn version still reports **3.10.11**, and the
`.amx` runs on open.mp / SA-MP servers as usual — the server
cannot tell which compiler produced it.

Current version: **Gato 2.2.7.61** on top of **Pawn 3.10.11**.

## Get it

Download `pawncc` for your platform from the
[Release binaries workflow](https://github.com/devicewhite/compiler/actions/workflows/release.yml)
artifacts (`pawncc-windows`, `pawncc-linux`, `pawncc-termux-arm64`,
or the combined `pawncc-binaries` zip). Keep the `include/` folder
next to the executable; it looks for `default.inc` beside itself.
On Termux, `chmod +x pawncc` once after extracting.

To build from source instead, see
[Building from source](#building-from-source) below.

## Quick start

```pawn
#pragma rational Float

native printf(const format[], {Float,_}:...);
native bool:SendClientMessage(playerid, color, const message[]);

forward OnPlayerConnect(playerid);

// Prefix every server print. __args__ forwards the extra
// arguments to the previous owner of printf.
hookfn printf(const format[], {Float,_}:...)
{
    return printf(format, __args__);
}

// First callback link: log, then hand over to the next link.
hookcb OnPlayerConnect(playerid)
{
    printf("[connect] player %d is connecting", playerid);
    return OnPlayerConnect(playerid);
}

// The public definition is the end of the chain.
public OnPlayerConnect(playerid)
{
    SendClientMessage(playerid, 0xFFFFFFFF, "Welcome!");
    return 1;
}

main()
{
    printf("Gato %d.%d.%d.%d", __gato_major__, __gato_minor__,
           __gato_patch__, __gato_build__);
}
```

That is the whole idea: hooks are written where they belong, the
compiler builds the chain, and there is no ALS renaming, no
re-including an include between hooks, and no runtime patching of
the AMX.

## Additions

### `hookfn` — hook a function

`hookfn` (also spelled `hook function`) hooks a native, stock, or
normal function. Each hook becomes a new link in front of the
previous owner of the name:

- Calls **below** a hook in the source text go to that hook;
  calls above it still go to the previous owner. Including a
  file inherits the hook state at the point of inclusion.
- Inside a hook body, calling the target name calls the
  **previous** link — or the original function if this is the
  first hook. It never recurses into itself.
- Not calling the previous owner replaces the function entirely
  for everything below the hook.
- The signature must match the target (error 097), and the
  return tag must be in the same class: `bool:` only matches
  `bool:`, the rational tag (`Float:`) only matches itself, and
  every other tag matches any other (error 098).
- Hooking a callback with `hookfn` is error 099; use `hookcb`.

```pawn
#pragma rational Float

native printf(const format[], {Float,_}:...);
native bool:SetPlayerPos(playerid, Float:x, Float:y, Float:z);

// Teleports land half a unit above the requested height.
hookfn bool:SetPlayerPos(playerid, Float:x, Float:y, Float:z)
{
    printf("teleport player %d to z=%.2f", playerid, z + 0.5);
    return SetPlayerPos(playerid, x, y, z + 0.5);
}

main()
{
    SetPlayerPos(0, 1958.0, -1714.0, 15.0);
}
```

Hooks stack: a second hook becomes the new front of the chain,
and its call to the target reaches the first hook.

Existing manual ALS composes instead of fighting: a simple
rename active at the hook (`#define SetPlayerPos my_SetPlayerPos`)
becomes the previous owner. A `#define` that is not a simple
rename cannot be hooked (error 112) — that is why, with the
open.mp stdlib included, you hook `__printf` instead of `printf`:
the stdlib already renames `printf` with a function-like macro,
and `__printf` is where every `printf(` call actually lands.

```pawn
native __printf(const format[], {Float,_}:...) = printf;

hookfn __printf(const format[], {Float,_}:...)
{
    return __printf(format, __args__);
}

main()
{
    __printf("hello %d", 42);
}
```

### `hookcb` — hook a callback

`hookcb` (also spelled `hook callback`) hooks a callback. The
callback needs a `forward` declared before the first hook
(error 113 otherwise; the stdlib already provides it for server
callbacks). Links run in declaration order; your `public`
definition is the end of the chain.

- Inside a link, calling the callback name calls the **next**
  link, or the public from the last link. Arguments may be
  changed on the way.
- Not calling the next link **cuts** the chain: later links and
  the public never run, and the link's return value is the
  callback's return value. Return values are not combined.
- A chain does not need a public definition; without one, the
  last link calling the next is error 114.
- Signature and return class are checked like `hookfn`
  (errors 097 and 098).

```pawn
native printf(const format[], {Float,_}:...);
native bool:SendClientMessage(playerid, color, const message[]);
native bool:Ban(playerid);

forward OnPlayerConnect(playerid);

// Link 1: an anti-cheat gate. Player 13 never gets further.
hookcb OnPlayerConnect(playerid)
{
    if (playerid == 13)
    {
        Ban(playerid);
        return 0; // cut: link 2 and the public never run
    }
    return OnPlayerConnect(playerid);
}

// Link 2: logging.
hook callback OnPlayerConnect(playerid)
{
    printf("[connect] player %d passed the gate", playerid);
    return OnPlayerConnect(playerid);
}

// End of the chain.
public OnPlayerConnect(playerid)
{
    SendClientMessage(playerid, 0xFFFFFFFF, "Welcome!");
    return 1;
}

main()
{
}
```

### `__args__` — forward variadic arguments

Inside any variadic function, `__args__` as the last argument of
a call forwards all the extra arguments the current function
received to a variadic callee. Misuse is error 117: outside a
variadic function, not the last argument, target not variadic,
named parameters combined with it, or fixed arguments missing
before it.

```pawn
native printf(const format[], {Float,_}:...);
native format(output[], len, const format[], {Float,_}:...);
native bool:SendClientMessageToAll(color, const message[]);

// A variadic log helper that forwards everything.
stock Log(const fmt[], {Float,_}:...)
{
    new text[144];
    format(text, sizeof(text), fmt, __args__);
    printf("[log] %s", text);
    SendClientMessageToAll(0xFFFFFFFF, text);
}

main()
{
    Log("round %d started with %d players", 3, 12);
    Log("no arguments at all");
}
```

### `inline` — native closures

`inline Name(params) { ... }` inside a function declares a
closure: a function that captures the enclosing locals **by
reference**. Writing `inline Name` where a value is expected
passes the closure itself; the receiver declares the parameter
with a signature, `Func:callback<...>`, and calls it directly:

```pawn
native printf(const format[], {Float,_}:...);

stock ForEach(const array[], size, Func:callback<i>)
{
    for (new i = 0; i < size; i++)
        callback(array[i]);
}

main()
{
    new total = 0;
    new values[3] = {10, 20, 30};

    inline Add(x)
    {
        total += x;
        return total;
    }

    ForEach(values, sizeof(values), inline Add);
    printf("total=%d", total); // total=60
}
```

What you need to know:

- Capture is by reference in both directions — the closure sees
  the parent's writes, the parent sees the closure's. Arrays
  and strings of known size capture their content. Capturing
  an array parameter or an unknown-size array is error 121;
  copy it to a local array first.
- In `Func:callback<...>`, each letter is one parameter: `i`
  integer, `f` `Float:`, `b` `bool:`, `r` reference, `s` const
  string/array, `a` array, `c` closure. A return letter may
  come before a colon (`Func:cb<f:i>` returns `Float:`). A
  signature mismatch is error 120.
- The value travels: store it in a `Func:` variable, a global,
  or an array element, return it from a factory, call it from
  anywhere. Each invocation of the enclosing function gets its
  own context, so each player keeps their own captured values.
- Lifetime is reference-counted. A closure that never escapes
  is released automatically when the enclosing function
  returns. Storing an extra copy takes `inline_claim(cb)`;
  `inline_release(cb)` gives a reference back. Calling after
  the last release halts the script instead of jumping into
  freed memory.
- Declaring a closure inside a loop is error 124 — declare it
  outside the loop, or make one per call through a factory
  function. Storing a closure in a `Func:` variable declared
  without a signature is error 125.
- There are no timer/dialog trampolins yet: natives that expect
  the *name* of a public function (like `SetTimerEx`) cannot
  take a closure value. Passing one is a compile error, not a
  silent no-op.

```pawn
native printf(const format[], {Float,_}:...);

new Func:g_counter<>;

stock MakeCounter(start)
{
    new count = start;
    inline Next()
    {
        return ++count;
    }
    g_counter = inline Next; // escapes: context stays alive
}

main()
{
    MakeCounter(100);
    printf("%d %d", g_counter(), g_counter()); // 101 102
    inline_release(g_counter);
}
```

### `"{}".format(...)` — string templates

A string literal can format itself. Each `{}` pair is one
placeholder, filled in order from the arguments; the specifier
comes from the argument as the compiler sees it — an array or
string becomes `%s`, a `Float:` becomes `%f`, anything else
becomes `%d`:

```pawn
native printf(const format[], {Float,_}:...);
native format(output[], len, const format[], {Float,_}:...);
native print(const string[]);

main()
{
    new nivel = 8;
    print("nivel={}".format(nivel));        // nivel=8
    printf("%s", "{} + {} = {}".format(2, 3, 2 + 3));
}
```

What you need to know:

- `\{` is a literal `{` — only the pair counts as a placeholder,
  so a lone `}` needs no escape and prints as itself. A literal
  `%` also prints as itself; you never write specifiers here.
- The placeholder count must match the argument count, and the
  `format` native must be declared (the open.mp stdlib already
  declares it). Either mistake is error 126 at compile time, not
  a shifted argument at runtime.
- The result is a compiler-generated 512-cell buffer belonging
  to that one expression: pass it straight to a function, or
  copy it if it must outlive the next evaluation of the same
  expression (a loop iteration, a recursive call).

### `#module` — alias generated hook names

Generated hook functions are named after the file they live in.
If that name gets too long (error 095), alias it at the top of
the file:

```pawn
#module bank

native bool:GivePlayerMoney(playerid, amount);

hookfn bool:GivePlayerMoney(playerid, amount)
{
    return GivePlayerMoney(playerid, amount);
}

main()
{
    GivePlayerMoney(0, 1000);
}
```

The alias applies from that line to the next `#module` or the
end of the file, and never leaks into including files. An
invalid alias is error 118. It is compile-time only; nothing
about it reaches the AMX.

### Version constants and feature detection

Scripts can read the Gato version as builtin constants
`__gato_major__`, `__gato_minor__`, `__gato_patch__` and
`__gato_build__`. Because they only exist in Gato, `defined` on
them is the feature test — and it keeps Gato syntax away from
the official compiler, since a false `#if` branch is skipped
without being parsed:

```pawn
native printf(const format[], {Float,_}:...);

#if defined __gato_major__
hookfn printf(const format[], {Float,_}:...)
{
    return printf(format, __args__);
}
#endif

main()
{
    printf("hello");
}
```

`hook`, `hookfn`, `hookcb`, `__args__` and `inline` are
reserved words, like `stock`: they cannot name a user variable,
function, parameter or tag, and `defined` on them is error 020.
Detect Gato with `defined __gato_major__`.

## Migrating

From manual ALS: you do not have to migrate everything at once.
Gato hooks compose with existing ALS renames, so an include can
switch while its neighbours stay manual. Signature mistakes ALS
silently accepted — wrong tag, missing `const`, wrong parameter
count — become compile errors naming what differs.

From YHooks (YSI): YHooks rewrites the AMX at runtime during
init and needs the include re-included between hooks of the same
callback; Gato builds the chain at compile time, checks
signatures, and continuing a callback chain is explicit (call
the name) instead of automatic with combined return values. If
your gamemode must compile with the stock compiler, stay on
YHooks; if you control the compiler, Gato removes the runtime
machinery.

## Errors

Gato diagnostics show the name you wrote, never the generated
hook name, and always carry file and line.

| Error | Meaning |
|---|---|
| 095 | Generated hook name too long. Shorten it with `#module`. |
| 096 | Generated hook name collides with an existing symbol. |
| 097 | Hook signature does not match the target. |
| 098 | Hook return type is in a different class (logic/rational/integer) than the target's. |
| 099 | `hookfn` used on a callback; use `hookcb`. |
| 112 | Hook target is renamed by a `#define` that is not a simple rename. |
| 113 | `hookcb` target is not a callback, or its `forward` is missing. |
| 114 | Last `hookcb` link calls the next link, but there is none. |
| 115 | Hook chain conflicts with another chain, or the callback is already defined. |
| 116 | Hook declaration has no body. |
| 117 | `__args__` misuse. |
| 118 | Invalid `#module`. |
| 119 | Invalid `inline` declaration. |
| 120 | Closure signature does not match the `Func:` signature. |
| 121 | Variable cannot be captured by a closure. |
| 122 | Invalid `Func:` signature syntax. |
| 123 | Calling a `Func:` value declared without a signature, or `inline_claim`/`inline_release` on a non-closure. |
| 124 | `inline` declared inside a loop. |
| 125 | Closure stored in a `Func:` variable declared without a signature. |
| 126 | `.format` misuse: placeholder/argument count mismatch, packed template, or missing/wrong `format` native declaration. |

## Building from source

Linux, matching the CI configuration (32-bit, so the emitted AMX
has 32-bit cells; `-std=gnu17` because the compiler has a
function named `constexpr`, a keyword in C23):

```sh
cmake -S source/compiler -B build \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_FLAGS="-m32 -std=gnu17 -DsNAMEMAX=63 -DPAWN_CELL_SIZE=32" \
  -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
  -DPAWNC_STATIC=ON \
  -DBUILD_TESTING=OFF
cmake --build build -j4 --target pawncc
```

Windows and Android/Termux are built by the Release binaries
workflow; see `.github/workflows/release.yml` for the exact
flags.

## Tests

The unit suite (upstream tests plus the Gato tests) runs in CI on
every push; a real open.mp server integration run and a
simulated-server run with scripted players cover hooking with
players present. See `.github/workflows/` and `tests/`.

## Versioning

Gato carries its own version next to the untouched Pawn version:
**major** for incompatible breaks, **minor** per addition as the
user sees it, **patch** as a cumulative count of product
corrections, and **build** as the cumulative GitHub Actions run
count at the moment the version was assigned. The full rule and
the history are in [VERSIONING.md](VERSIONING.md).

## Limitations

- No timer/dialog trampolins for closures yet (see `inline`
  above); passing a closure where a public name is expected is
  a compile error.
- Scripts using `inline` carry a roughly 128 KiB closure arena
  in their data segment, emitted only into scripts that use it.
- Classic SA-MP server and a clean Windows machine are not
  tested; the AMX format is unchanged and the Windows binary is
  smoke-tested in CI.

## Upstream

This is a fork of the Pawn Community Compiler, originally started
by Zeex and maintained by members of the SA:MP/open.mp community;
the upstream project is
[openmultiplayer/compiler](https://github.com/openmultiplayer/compiler).
The original readme is in
[readme_compuphase.txt](readme_compuphase.txt), and the license
is in [license.txt](license.txt) — Gato additions are under the
same terms. Altered source versions must be plainly marked as
such: that is what the Gato name and version are for.
