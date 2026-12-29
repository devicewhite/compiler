#pragma rational Float

// The implicit printf (default.inc -> console.inc) accepts
// "{Float,Fixed,_}:..."; a hook that also accepts Bool widens the
// allowlist and must get a clean error 097 on its own line.

hookfn printf(const src[], {Float,Fixed,Bool,_}:...)
{
        return src[0];
}

main()
{
        printf("x");
}
