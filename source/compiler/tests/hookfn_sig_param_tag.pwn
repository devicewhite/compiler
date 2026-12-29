#pragma rational Float

stock value(Float:a)
{
    return _:a;
}

hookfn value(a)
{
    return a;
}

main()
{
    return 0;
}
