stock sink(base, {_}:...)
{
    return base + numargs();
}

stock relay(base)
{
    return sink(base, __args__);
}

main()
{
    return relay(1);
}
