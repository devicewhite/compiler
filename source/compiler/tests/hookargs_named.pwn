stock sink(base, {_}:...)
{
    return base + numargs();
}

stock relay(base, {_}:...)
{
    return sink(.base = __args__) + base;
}

main()
{
    return relay(1, 2);
}
