#pragma rational Float

stock bool:flag()
{
    return true;
}

hookfn Float:flag()
{
    return 1.0;
}

main()
{
    return 0;
}
