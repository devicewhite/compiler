#pragma rational Float

stock value()
{
    return 1;
}

hookfn Float:value()
{
    return 1.0;
}

main()
{
    return 0;
}
