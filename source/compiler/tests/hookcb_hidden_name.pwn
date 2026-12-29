forward OnTest(playerid);

hookcb OnTest(playerid)
{
    if (playerid)
        return 1;
}

public OnTest(playerid)
{
    return playerid;
}

main()
{
    return OnTest(1);
}
