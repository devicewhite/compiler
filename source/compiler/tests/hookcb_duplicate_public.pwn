forward OnTest();

hookcb OnTest()
{
    return OnTest();
}

public OnTest()
{
    return 1;
}

public OnTest()
{
    return 2;
}

main()
{
    return OnTest();
}
