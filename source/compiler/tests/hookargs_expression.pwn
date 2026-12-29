stock sink(base, {_}:...)
{
    return base + numargs();
}

stock relay(base, {_}:...)
{
    return sink(base, __args__ + 1);
}

main()
{
    return relay(1, 2);
}
