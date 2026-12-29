forward bool:OnTest();

hookcb OnTest()
{
    return 1;
}

public bool:OnTest()
{
    return true;
}

main()
{
    return 0;
}
