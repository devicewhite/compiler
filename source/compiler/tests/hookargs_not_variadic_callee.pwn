stock sink(base, extra)
{
    return base + extra;
}

stock relay(base, {_}:...)
{
    return sink(base, __args__);
}

main()
{
    return relay(1, 2);
}
