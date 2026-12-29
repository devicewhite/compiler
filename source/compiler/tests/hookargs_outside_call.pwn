stock relay(base, {_}:...)
{
    new value = __args__;
    return base + value;
}

main()
{
    return relay(1, 2);
}
