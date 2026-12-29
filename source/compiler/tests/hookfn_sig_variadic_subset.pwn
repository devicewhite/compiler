#pragma rational Float

// Explicit declaration, same rule as the implicit printf case: the
// hook narrows the variadic tag allowlist and forwards with
// "__args__", which is safe because every tag it accepts is one
// the target accepts too.

stock log(const format[], {Float,Fixed,_}:...)
{
    printf(format, __args__);
    return 0;
}

hookfn log(const format[], {Float,_}:...)
{
    return log(format, __args__);
}

main()
{
    log("subset %d\n", 42);
}
