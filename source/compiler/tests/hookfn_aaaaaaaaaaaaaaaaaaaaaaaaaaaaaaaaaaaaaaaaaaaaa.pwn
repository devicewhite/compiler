stock a_very_long_target()
{
    return 1;
}

hookfn a_very_long_target()
{
    return a_very_long_target() + 10;
}

main()
{
    return a_very_long_target();
}
