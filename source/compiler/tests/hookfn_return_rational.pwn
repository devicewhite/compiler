#pragma rational Float

stock Float:value()
{
    return 1.0;
}

hookfn value()
{
    return 1;
}

main()
{
    return 0;
}
