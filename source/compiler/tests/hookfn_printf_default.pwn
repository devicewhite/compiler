#pragma rational Float

// Regression test: no include is written here, so "printf" comes
// from the implicit "default.inc" (console.inc), which declares it
// "{Float,Fixed,_}:...". Hooking it with the narrower SA-MP/open.mp
// spelling "{Float,_}:..." must compile and run: a hook may narrow
// the variadic tag allowlist, it just may not widen it.

forward Init();

hookcb Init()
{
        return Init();
}

public Init()
{
        return 0;
}

hookfn printf(const src[], {Float,_}:...)
{
        printf(src, __args__);
        return 0;
}

main()
{
        Init();

        printf("%d %d", 5, 5);
}
