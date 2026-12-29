#pragma rational Float

stock Float:value()
{
    return 1.0;
}

hookfn bool:value()
{
    return true;
}

main()
{
    return 0;
}
