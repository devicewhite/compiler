# Gato Pawn Compiler

[![Tests](https://github.com/devicewhite/compiler/actions/workflows/tests.yml/badge.svg?branch=gato)](https://github.com/devicewhite/compiler/actions/workflows/tests.yml)
[![Integration (open.mp server)](https://github.com/devicewhite/compiler/actions/workflows/integration.yml/badge.svg?branch=gato)](https://github.com/devicewhite/compiler/actions/workflows/integration.yml)
[![Simulated server](https://github.com/devicewhite/compiler/actions/workflows/simserver.yml/badge.svg?branch=gato)](https://github.com/devicewhite/compiler/actions/workflows/simserver.yml)
[![Release binaries](https://github.com/devicewhite/compiler/actions/workflows/release.yml/badge.svg?branch=gato)](https://github.com/devicewhite/compiler/actions/workflows/release.yml)

Gato is a fork of the
[open.mp Pawn compiler](https://github.com/openmultiplayer/compiler)
that adds native hooking and closures to the language: `hookfn`
for functions, `hookcb` for callbacks, `__args__` for variadic
forwarding, `inline` closures with capture by reference, a
`#module` directive for generated names, and its own version
constants. Everything else is the upstream compiler, unchanged.

Current version: **Gato 2.1.6.56** on top of **Pawn 3.10.11**.

## Compatibility

Gato is deliberately boring about compatibility:

| Thing | Value |
|---|---|
| Pawn version reported | 3.10.11 (`__Pawn` = `0x030A`, `__PawnBuild` = 11) |
| AMX file format | unchanged (`file_ver` 8, `amx_ver` 8, 32-bit cells in the release builds) |
| Server | the output runs on open.mp / SA-MP servers as usual; the server cannot tell which compiler produced the `.amx` |
| Existing code | code that compiled with the official 3.10.11 compiles with Gato; the new syntax is additive |
| Includes | includes that gate features on `__Pawn`/`__PawnBuild` see exactly the official values |

The Pawn version never moves for Gato additions. Includes that need
to detect Gato use the Gato version constants (see
[Version constants](#version-constants-and-feature-detection)).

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

- Calls **below** a hook in the source text go to that hook. Calls
  above it still go to the previous owner. Including a file
  inherits the hook state at the point of inclusion.
- Inside a hook body, calling the target name calls the
  **previous** link — or the original function if this is the
  first hook. It never recurses into itself.
- Not calling the previous owner replaces the function entirely
  for everything below the hook.
- The hook signature must match the target: parameter count,
  order, tags, `const`, references, array dimensions, variadic
  marker, and defaults are checked (error 097). Parameter names
  may differ.
- A variadic tag list may **narrow** but never widen: a hook
  declared `{Float,_}:...` may hook a target declared
  `{Float,Fixed,_}:...`, because everything the hook accepts is
  accepted by the target. The reverse is error 097.
- Hooking a callback with `hookfn` is error 099; use `hookcb`.

```pawn
native printf(const format[], {Float,_}:...);

stock GetPrice()
{
    return 100;
}

// Defined before the hook: still sees the original.
stock PriceBefore()
{
    return GetPrice();
}

hookfn GetPrice()
{
    // GetPrice() here is the previous owner.
    return GetPrice() + 10;
}

hook function GetPrice()
{
    return GetPrice() + 100;
}

// Defined after both hooks: sees the second link.
stock PriceAfter()
{
    return GetPrice();
}

main()
{
    printf("before=%d after=%d", PriceBefore(), PriceAfter());
    // before=100 after=210
}
```

Hooking a native works the same way, and arguments can be
rewritten on their way through:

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

#### Return classes: logic, rational, integer

The return tag of a hook must belong to the same class as the
target's return tag (error 098 otherwise):

| Class | Tags | Rule |
|---|---|---|
| logic | `bool:` | only matches `bool:` |
| rational | the tag named by `#pragma rational` (usually `Float:`) | only matches itself |
| integer | every other tag, including the any-tag `_` | matches any integer-class tag |

So an untagged hook may hook a target returning a custom tag and
vice versa, but `bool:` never mixes with integer or rational, and
`Float:` never mixes with either. The same rule applies to
`hookcb`.

```pawn
#pragma rational Float

native bool:IsPlayerConnected(playerid);

hookfn bool:IsPlayerConnected(playerid)
{
    return IsPlayerConnected(playerid);
}

stock Float:GetHealth(playerid)
{
    #pragma unused playerid
    return 100.0;
}

hookfn Float:GetHealth(playerid)
{
    return GetHealth(playerid);
}

stock Money:GetBalance(playerid)
{
    #pragma unused playerid
    return Money:500;
}

// Money: is an integer-class tag, so an untagged hook matches.
hookfn GetBalance(playerid)
{
    return _:GetBalance(playerid);
}

main()
{
    IsPlayerConnected(0);
    GetHealth(0);
    GetBalance(0);
}
```

#### Composition with manual ALS / `#define`

Existing manual hooking is seen and composed with, not fought:

- A simple rename active at the hook (`#define SetPlayerPos my_SetPlayerPos`)
  becomes the previous owner: the first Gato link calls
  `my_SetPlayerPos` directly, and a later redefinition changes
  the owner again. Chains of renames are followed to the end.
- Manual ALS added after a Gato hook composes the same way, and
  the next Gato hook chains on top of it.
- A `#define` on the target that is **not** a simple rename —
  for example a function-like macro — cannot be hooked and is
  error 112, with a message naming the target.

One practical consequence: the open.mp standard library already
renames `printf` with a function-like macro
(`#define printf( __printf(`), so in a gamemode that includes the
stdlib you hook `__printf`, which is where every `printf(` call
actually lands:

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
callback must have a `forward` declared before the first hook
(error 113 otherwise). The compiler generates one dispatcher,
which is the only public function with the callback's real name;
each hook link is a stock function, and your `public` definition
— written before or after the hooks — becomes the substitute at
the end of the chain.

- Links run in declaration order.
- Inside a link, calling the callback name calls the **next**
  link, or the public substitute from the last link. Arguments
  may be changed on the way.
- Not calling the next link **cuts** the chain: later links and
  the public never run, and the link's return value is the
  callback's return value. There is no automatic combining of
  return values; what a link returns is what the caller gets.
- A chain does not need a public definition. Without one, the
  last link is the end, and calling the next link from it is
  error 114.
- Signature and return class are checked exactly like `hookfn`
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

Inside any variadic function — not only hooks — `__args__` as the
last argument of a call forwards all the extra arguments the
current function received, verbatim and in order, to a variadic
callee. Addresses are forwarded, so `getarg`/`setarg` in the
callee still see the original arguments.

Rules (violations are error 117):

- Only inside a variadic function, only as the last argument of
  a call, and only to a variadic function.
- All fixed arguments of the callee must be supplied before
  `__args__`; a missing default is not filled in for you — pass
  `_` explicitly if you want the default.
- Named parameters cannot be combined with `__args__`.
- `__args__`, `hook`, `hookfn` and `hookcb` are reserved words,
  like `stock` and `__emit`: they cannot name a user variable,
  function, parameter or tag. A user macro with one of those
  names still wins, because textual substitution runs before the
  lexer — exactly like `#define stock`.

```pawn
#pragma rational Float

native printf(const format[], {Float,_}:...);

// A variadic log helper that forwards everything to printf.
stock Log(const format[], {Float,_}:...)
{
    printf(format, __args__);
}

// And the classic printf hook, prefixing every print.
hookfn printf(const format[], {Float,_}:...)
{
    printf("[server] ");
    return printf(format, __args__);
}

main()
{
    Log("player %d scored %.1f", 7, 9.5);
    printf("ready");
}
```

Note the textual order rule at work: `Log` is defined before the
`printf` hook, so the `printf` inside `Log` is the original and
its output carries no `[server]` prefix. The `printf` in `main`
is below the hook and is prefixed.

### `#module` — alias generated hook names

Generated hook functions are named `<module><number>_<target>`,
where the module defaults to the file's base name with invalid
characters removed (`carro-forte.veh.pwn` becomes
`carroforteveh`). The names are internal — diagnostics always
show the name you wrote — but they count against the maximum
symbol name length (error 095), so a long file name plus a long
target can overflow.

`#module <name>` changes the module prefix from that line to the
next `#module` or the end of the file:

```pawn
#module bank

native bool:GivePlayerMoney(playerid, amount);

// Generated as bank1_GivePlayerMoney, however long the
// file this lives in is named.
hookfn bool:GivePlayerMoney(playerid, amount)
{
    return GivePlayerMoney(playerid, amount);
}

main()
{
    GivePlayerMoney(0, 1000);
}
```

Details:

- The alias is per file: an include starts with its own file
  name, its `#module` does not leak back into the including
  file, and the including file's alias resumes afterwards.
- The counter is keyed by module name: switching away and back
  resumes the count, and two files using the same alias share
  one counter instead of colliding.
- The alias must be a valid identifier and fit the symbol name
  limit; anything else is error 118 on the directive's line.
  The name is literal — macros are not expanded — and the
  directive is ignored inside a false `#if` branch.
- There is no "back to the file name" syntax; write
  `#module <filename>` if you want the original prefix back.
- `#module` is compile-time only. Nothing about it reaches the
  AMX.

### `inline` — native closures

`inline Name(params) { ... }` inside a function declares a
closure: a function that captures the enclosing locals **by
reference**. Writing `inline Name` where a value is expected
passes the closure itself; the receiver declares the parameter
with a signature, `Func:callback<...>`, and calls it directly —
no `@.` prefix, no `using`, no restore dance:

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

Capture rules:

- Scalars are captured by reference in both directions: the
  closure sees the parent's writes, and the parent sees the
  closure's. There is no `inline const` and no restore step;
  a write to a captured variable always persists.
- Arrays and strings of compile-time-known size are captured by
  content: the closure works on the same cells, so element
  writes are visible on both sides. Capturing an array parameter
  or an array whose size is not known at compile time is error
  121 — copy it to a local array first.
- Parameters of the enclosing function can be captured too,
  including `&reference` parameters (writes reach the caller).
  `static` locals are captured by address; constants by value.
- Closures nest, and a closure can call itself by name.
- The name is local to the scope that declared it. What travels
  is the value: store it in a `Func:` variable, a global, or an
  array element, return it from a factory
  (`stock Func:MakeAdder<i>(base)`), and call it from anywhere.

Signatures are checked at compile time. In `Func:callback<...>`,
each letter is one parameter: `i` integer (any integer-class
tag), `f` `Float:`, `b` `bool:`, `r` reference, `s` const
string/array, `a` array, `c` closure. A return letter may come
before a colon: `Func:cb<f:i>` returns `Float:` and takes an
integer; without the colon the return is integer. Passing a
closure whose signature does not match is error 120, and calling
a `Func:` value declared without a signature is error 123.

Lifetime: each invocation of the enclosing function gets its own
context, allocated from a compiler-generated arena (about
128 KiB of data segment, emitted only into scripts that use
`inline`). A closure that never escapes is released
automatically when the enclosing function returns. A closure
that escapes transfers that first reference to whoever stores
it; storing an extra copy takes `inline_claim(cb)`, and
`inline_release(cb)` gives a reference back. Calling a closure
after its last reference was released halts the script instead
of jumping into freed memory. Declaring a closure inside a loop
reuses the invocation's context — it does not mint an
independent context per iteration.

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

`inline` is a reserved word, like `hookfn`: it cannot name a
user variable, function, parameter or tag (a user macro named
`inline` still wins, as with `#define stock`). Variadic or
defaulted closure parameters, `inline` outside a function or a
block, and `inline` inside a function with states or a naked
body are error 119. There are no timer/dialog trampolins yet:
natives that expect the *name* of a public function cannot take
a closure value in this version.

### Version constants and feature detection

Scripts can read the Gato version as builtin constants:

```pawn
native printf(const format[], {Float,_}:...);

main()
{
    printf("Gato %d.%d.%d.%d on Pawn %d.%d.%d",
           __gato_major__, __gato_minor__,
           __gato_patch__, __gato_build__,
           __Pawn >>> 8, __Pawn & 0xFF, __PawnBuild);
}
```

Because the constants only exist in Gato, `defined` on them is
the supported feature test today, and it doubles as a guard that
keeps Gato syntax away from the official compiler — a false
`#if` branch is skipped without being parsed:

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

Compiled with Gato, the hook is in. Compiled with the official
3.10.11, the branch is skipped and the script still builds,
without the hook.

> **Reserved words are not symbols:** `defined __args__`,
> `defined hookfn` and `defined hookcb` are error 020, exactly
> like `defined stock`. Feature detection is
> `defined __gato_major__` as above.

## Tutorials

### Your first function hook

Goal: tax every `GivePlayerMoney` call by 10%, from one place.

1. Declare or include the native as usual. The hook signature
   must match it, including the `bool:` return.
2. Write the hook where the policy belongs — typically in an
   include, so every call below the include is taxed.
3. Inside the body, the native name is the previous owner: call
   it with the adjusted amount.

```pawn
native printf(const format[], {Float,_}:...);
native bool:GivePlayerMoney(playerid, amount);
native GetPlayerMoney(playerid);

hookfn bool:GivePlayerMoney(playerid, amount)
{
    new taxed = amount - (amount / 10);
    printf("[tax] player %d: %d -> %d", playerid, amount, taxed);
    return GivePlayerMoney(playerid, taxed);
}

main()
{
    GivePlayerMoney(0, 1000); // credits 900
}
```

Stacking a second hook later works the same way: it becomes the
new front of the chain, and its call to `GivePlayerMoney` reaches
the tax hook.

### Your first callback hook, with two links

Goal: log every command, then let the real handler run; block
one command entirely.

1. The callback needs its `forward` first (the stdlib already
   provides it for server callbacks).
2. Each `hookcb` is one link, in declaration order.
3. Call the callback name to continue; return without calling
   it to cut.

```pawn
native printf(const format[], {Float,_}:...);
native bool:SendClientMessage(playerid, color, const message[]);
native strcmp(const string1[], const string2[],
              bool:ignorecase = false, length = cellmax);

forward OnPlayerCommandText(playerid, const cmdtext[]);

// Link 1: block /crash before anything else sees it.
hookcb OnPlayerCommandText(playerid, const cmdtext[])
{
    if (strcmp(cmdtext, "/crash") == 0)
    {
        SendClientMessage(playerid, 0xFF0000FF, "No.");
        return 1; // cut
    }
    return OnPlayerCommandText(playerid, cmdtext);
}

// Link 2: log everything that got through.
hookcb OnPlayerCommandText(playerid, const cmdtext[])
{
    printf("[cmd] player %d: %s", playerid, cmdtext);
    return OnPlayerCommandText(playerid, cmdtext);
}

public OnPlayerCommandText(playerid, const cmdtext[])
{
    if (strcmp(cmdtext, "/help") == 0)
    {
        SendClientMessage(playerid, 0xFFFFFFFF, "Help text");
        return 1;
    }
    return 0;
}

main()
{
}
```

### A log function with `__args__`

Goal: one `Log` that formats like `printf`, without writing the
argument plumbing by hand.

```pawn
native printf(const format[], {Float,_}:...);
native format(output[], len, const format[], {Float,_}:...);
native bool:SendClientMessageToAll(color, const message[]);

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

`__args__` forwards zero arguments just as happily as many, and
mixed tags (`Float` next to integers and strings) pass through
untouched.

### Migrating from manual ALS

Manual ALS renames the target and hopes every include plays
along:

```pawn
native bool:GivePlayerMoney(playerid, amount);

stock Tax_GivePlayerMoney(playerid, amount)
{
    return GivePlayerMoney(playerid, amount - (amount / 10));
}
#define GivePlayerMoney Tax_GivePlayerMoney

main()
{
    GivePlayerMoney(0, 1000);
}
```

The Gato version says the same thing directly, and the compiler
checks the signature against the native:

```pawn
native bool:GivePlayerMoney(playerid, amount);

hookfn bool:GivePlayerMoney(playerid, amount)
{
    return GivePlayerMoney(playerid, amount - (amount / 10));
}

main()
{
    GivePlayerMoney(0, 1000);
}
```

Migration notes:

- You do not have to migrate everything at once. Gato hooks
  compose with existing ALS renames, so an include can switch
  while its neighbours stay manual.
- The textual order rule replaces the define-order rule: what
  matters is where the hook sits relative to the call, which is
  visible in the source instead of hidden in macro state.
- Signature mistakes that ALS silently accepted — wrong tag,
  missing `const`, wrong parameter count — are now compile
  errors naming the parameter that differs.

### Migrating from YHooks

YHooks (from YSI) solves the same problem at runtime: hooks are
renamed publics, and at script init the library rewrites the AMX
in memory, generating a dispatcher in bytecode. Gato moves the
whole mechanism to compile time. Honest differences:

| | YHooks | Gato |
|---|---|---|
| Compiler | official 3.10.11 works | needs the Gato pawncc (guard with `defined __gato_major__` for a fallback) |
| Mechanism | AMX rewritten at runtime during init | dispatcher and chain generated by the compiler; nothing is patched at runtime |
| Re-including | the include must be re-included between hooks of the same callback | write hooks anywhere; no re-inclusion, no hook-count limit from name generation |
| Callback order | declaration order | declaration order |
| Continuing a callback chain | automatic; return values combine, `~0`/`~1` halt | explicit: call the callback name to continue, return without calling to cut; no return combining |
| Continuing a function hook | explicit `continue` | call the target name (the previous owner) |
| Signature checking | none at compile time | checked, with custom errors |
| Maturity | years of production use, works everywhere | new; proven by the test suite, a real-server integration run, and a simulated-server run, but not by years of servers |

If your gamemode must compile with the stock compiler, stay on
YHooks. If you control the compiler, Gato removes the runtime
machinery and the re-inclusion dance.

### `#module` in a long-named file

A file named `vehicle-dealership-system.inc` generates hook names
like `vehicledealershipsystem1_GivePlayerMoney`. With the
official `sNAMEMAX=63` that fits, but stacked prefixes and long
targets add up, and with the default `sNAMEMAX=31` it overflows
(error 095). Alias the module at the top of the file:

```pawn
#pragma rational Float

#module dealer

native bool:GivePlayerMoney(playerid, amount);
native bool:SetPlayerPos(playerid, Float:x, Float:y, Float:z);

// dealer1_GivePlayerMoney and dealer2_SetPlayerPos,
// whatever the file is called.
hookfn bool:GivePlayerMoney(playerid, amount)
{
    return GivePlayerMoney(playerid, amount);
}

hookfn bool:SetPlayerPos(playerid, Float:x, Float:y, Float:z)
{
    return SetPlayerPos(playerid, x, y, z);
}

main()
{
    GivePlayerMoney(0, 100);
    SetPlayerPos(0, 0.0, 0.0, 3.0);
}
```


## Error reference

Gato diagnostics show the name you wrote, never the generated
hook name, and always carry file and line.

| Error | Meaning |
|---|---|
| 095 | Generated hook name exceeds the maximum symbol name length. Shorten it with `#module`. |
| 096 | Generated hook name collides with an existing symbol. |
| 097 | Hook signature does not match the target; the message names the parameter or count that differs. |
| 098 | Hook return type is in a different class (logic/rational/integer) than the target's. |
| 099 | `hookfn` used on a callback; use `hookcb`. |
| 112 | Hook target is renamed by a `#define` that is not a simple rename; only `#define <target> <function>` can be hooked. |
| 113 | `hookcb` target is not a callback, or its `forward` is missing. |
| 114 | Last `hookcb` link calls the next link, but there is no next hook or public definition. |
| 115 | Hook chain conflicts with another chain, or the callback is already defined. |
| 116 | Hook declaration has no body. |
| 117 | `__args__` misuse: outside a variadic function, not the last argument, target not variadic, named parameters, or fixed arguments missing before it. |
| 118 | Invalid `#module`: missing name, invalid identifier, name too long, or extra text after the name. |
| 119 | Invalid `inline` declaration: outside a function or block, variadic/defaulted parameters, states or naked enclosing function, or `inline` used as a value without a declared closure name. |
| 120 | Closure signature does not match the `Func:` signature it is passed or assigned to. |
| 121 | Variable cannot be captured: array parameter, or array size not known at compile time. |
| 122 | Invalid `Func:` signature syntax. |
| 123 | Calling a `Func:` value that was declared without a signature. |

## Binaries

The
[Release binaries workflow](https://github.com/devicewhite/compiler/actions/workflows/release.yml)
builds single-file `pawncc` binaries and uploads them as workflow
artifacts (`pawncc-windows`, `pawncc-linux`,
`pawncc-termux-arm64`, and a combined `pawncc-binaries` zip):

| Platform | Binary |
|---|---|
| Windows | `pawncc.exe`, 32-bit, static CRT — no `pawnc.dll` needed |
| Linux | `pawncc`, 32-bit x86, statically linked |
| Android/Termux | `pawncc`, ARM64 PIE for Termux (`chmod +x pawncc` once after extracting) |

Each package carries an `include/` folder that must stay next to
the executable: `pawncc` looks for `default.inc` beside itself.
All three link the compiler library statically, emit 32-bit-cell
AMX, and use the official `sNAMEMAX=63`. The optional codepage
tables are not included; they are only needed with an explicit
codepage option.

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

Windows (Win32, static CRT) and Android/Termux (NDK, ARM64) are
built by the Release binaries workflow; see
`.github/workflows/release.yml` for the exact flags.

## Tests

- **Unit suite** — the upstream `.pwn`/`.meta` test suite plus
  the Gato tests (hooking, `__args__`, `inline` closures,
  `#module`, version constants, error cases). Build with `-DBUILD_TESTING=ON` and
  run:

  ```sh
  ctest --test-dir build -E "__timestamp|gh_353_symbol_suggestions" --output-on-failure
  ```

  The two exclusions are pre-existing upstream issues:
  `__timestamp` fails when a second boundary falls between
  compiling and running, and `gh_353_symbol_suggestions` already
  fails on the upstream master. The Tests workflow also compiles
  the official `sNAMEMAX=63` configuration.

- **Real-server integration** — `tests/integration/hooktest.pwn`
  and a GunGame gamemode modified to use the Gato syntax run on
  the official open.mp server (no players connected) and their
  console markers are checked in order. See
  `.github/workflows/integration.yml`.

- **Simulated server** — `tests/simserver/` is a fake host on the
  reference AMX VM that connects three scripted players and
  exercises callback chains (including a chain cut), function
  hooks, and `__args__` with players present. It is a test
  harness, not a server: no networking, no sync. See
  `tests/simserver/README.md`.

The integration and simulated-server workflows are path-filtered;
run them manually after compiler changes that could affect
hooking.

## Versioning

Gato carries its own version next to the untouched Pawn version:
**major** for incompatible breaks, **minor** per addition as the
user sees it, **patch** as a cumulative count of product
corrections, and **build** as the cumulative GitHub Actions run
count at the moment the version was assigned. The full rule and
the history are in [VERSIONING.md](VERSIONING.md).

## Limitations and what is not tested

Honest edges, as of Gato 2.1.6.56:

- No real connected player has run the modified GunGame demo;
  player-facing hooks are proven by the simulated server and by
  compilation against the real open.mp stdlib, and the
  real-server integration runs without players.
- Classic SA-MP server: not tested. The AMX format is unchanged,
  but that is an argument, not a test.
- Windows: the binary is built and smoke-tested in CI; a clean
  Windows machine without developer runtimes has not been
  tested. The Termux binary is format-checked in CI (ELF,
  interpreter, dependencies) but not executed on a device there.
- Callbacks with states/automata combined with `hookcb`: not
  tested.
- `__args__` forwarding into a variadic callee that returns an
  array: not tested.
- A native declared only below its hook is not signature-checked,
  because natives are dropped between compiler passes.
- A hook target written on a different line from the `hookfn` /
  `hookcb` keyword can escape error 112 when a non-simple
  `#define` renames it; simple renames still chain correctly.
- Fixed parameters do not get the narrow-never-widen rule that
  variadic tag lists get; their tag sets must match exactly.
- `defined __args__` / `defined hookfn` / `defined hookcb` /
  `defined inline` are error 020, like `defined stock`; detect
  Gato with `defined __gato_major__` (see above). The compiler
  was called Neon up to 2.0.6.54; the `__neon_*__` constants no
  longer exist.
- Closures have no timer/dialog trampolins yet: a native that
  expects the name of a public function cannot take a closure
  value. A closure declared in a loop reuses the enclosing
  invocation's context instead of minting one per iteration,
  and scripts using `inline` carry a roughly 128 KiB closure
  arena in their data segment.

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

The upstream project exists to fix known bugs in the original
Pawn 3.2.3664 compiler and to provide a better development
experience for the SA:MP/open.mp community. Its documentation
still applies to everything Gato did not touch:

- [Known compiler bugs](https://github.com/pawn-lang/compiler/wiki/Known-compiler-bugs)
- [What's new](https://github.com/pawn-lang/compiler/wiki/What's-new)
- [Compatibility mode](https://github.com/pawn-lang/compiler/wiki/Compatibility-mode)
  — note the upstream advice about `-Z` / `#pragma compat` when
  first building old code with the community compiler.
- [Building from source](https://github.com/pawn-lang/compiler/wiki/Building-From-Source)
