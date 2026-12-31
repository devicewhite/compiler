// Integration test gamemode for native hooking (hookfn/hookcb).
//
// Runs on a real open.mp server with no players connected: everything
// happens in OnGameModeInit and a short timer, printing HOOKTEST
// markers to the server console. The workflow checks the markers in
// order and fails if any is missing, out of order, or if a marker
// that must never print shows up.
//
// Natives and forwards are declared by hand instead of including the
// open.mp standard library, so this test has no external dependency
// beyond the server binary itself.

native printf(const format[], {Float,_}:...);
native format(output[], len, const format[], {Float,_}:...);
native SetGameModeText(const string[]);
native SetTimer(const funcname[], interval, repeating);
native SendRconCommand(const command[]);
native numargs();
native getarg(arg, index = 0);

forward OnGameModeInit();
forward OnHookCutTest();
forward OnHookTimer();

// ------------------------------------------------------------------
// __args__: hook the variadic printf native and forward every extra
// argument verbatim. Every printf below this point goes through the
// hook, so all markers also prove the forwarding on a real server.
// ------------------------------------------------------------------

hookfn printf(const format[], {Float,_}:...)
{
    return printf(format, __args__);
}

stock HookArgsSink(base, {Float,_}:...)
{
    new total = base;
    for (new i = 1; i < numargs(); i++)
        total += getarg(i);
    return total;
}

stock HookArgsRelay(base, {Float,_}:...)
{
    new sentinel = 777;
    new result = HookArgsSink(base, __args__);
    if (sentinel != 777)
        return -1;
    return result;
}

// ------------------------------------------------------------------
// hookfn on a stock function: two links, owner changes below each.
// ------------------------------------------------------------------

stock HookValue()
{
    return 1;
}

// Defined before any hook, so this call still reaches the original.
stock HookValueBefore()
{
    return HookValue();
}

hookfn HookValue()
{
    return HookValue() + 10;
}

hook function HookValue()
{
    return HookValue() + 100;
}

// Defined after both hooks, so this call reaches the second link.
stock HookValueAfter()
{
    return HookValue();
}

// ------------------------------------------------------------------
// hookfn on a native: rewrite the argument on its way through.
// Inside the body, SetGameModeText is the previous owner (the
// native itself, since this is the first link).
// ------------------------------------------------------------------

hookfn SetGameModeText(const string[])
{
    printf("HOOKTEST native-hook text=%s", string);
    return SetGameModeText("Hook Test [hooked]");
}

// ------------------------------------------------------------------
// hookcb chain: hook1 -> hook2 -> public, in declaration order.
// Inside each body, OnGameModeInit calls the NEXT link.
// ------------------------------------------------------------------

hookcb OnGameModeInit()
{
    printf("HOOKTEST cb-hook1");
    return OnGameModeInit();
}

hook callback OnGameModeInit()
{
    printf("HOOKTEST cb-hook2");
    return OnGameModeInit();
}

// ------------------------------------------------------------------
// hookcb cut: the first link never calls the next one, so neither
// the second link nor the public below may ever run.
// ------------------------------------------------------------------

hookcb OnHookCutTest()
{
    printf("HOOKTEST cut-hook1");
    return 7;
}

hookcb OnHookCutTest()
{
    printf("HOOKTEST cut-hook2-MUST-NOT-PRINT");
    return OnHookCutTest();
}

public OnHookCutTest()
{
    printf("HOOKTEST cut-final-MUST-NOT-PRINT");
    return 0;
}

// ------------------------------------------------------------------
// Timer: proves a hooked function still resolves later, then shuts
// the server down so the CI run ends on its own.
// ------------------------------------------------------------------

public OnHookTimer()
{
    printf("HOOKTEST timer value=%d", HookValueAfter());
    printf("HOOKTEST done");
    SendRconCommand("exit");
    return 1;
}

main()
{
    // The server wants an entry point even though all the work
    // happens in OnGameModeInit and the timer.
}

public OnGameModeInit()
{
    printf("HOOKTEST cb-final");
    printf("HOOKTEST stock before=%d after=%d", HookValueBefore(), HookValueAfter());
    SetGameModeText("Hook Test");
    printf("HOOKTEST cut result=%d", OnHookCutTest());
    printf("HOOKTEST args relay=%d", HookArgsRelay(10, 20, 30));
    printf("HOOKTEST args printf=%d %s", 42, "oi");
    printf("%s", "HOOKTEST format nivel={} conjunto=\{total}".format(8));
    SetTimer("OnHookTimer", 2000, 0);
    return 1;
}
