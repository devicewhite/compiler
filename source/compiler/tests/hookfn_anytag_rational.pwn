#pragma rational Float

stock Float:value()
{
    return 1.0;
}

hookfn _:value()
{
    return 1;
}

main()
{
    return 0;
}
