forward OnTest();

hookcb bool:OnTest()
{
    return true;
}

public OnTest()
{
    return 1;
}

main()
{
    return 0;
}
