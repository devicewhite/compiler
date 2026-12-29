#pragma rational Float

forward Float:OnTest();

hookcb OnTest()
{
    return 1;
}

public Float:OnTest()
{
    return 1.0;
}

main()
{
    return 0;
}
