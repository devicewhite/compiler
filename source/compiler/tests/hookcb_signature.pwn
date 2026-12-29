forward OnTest(playerid, Float:health);

hookcb OnTest(playerid, health)
{
    return playerid + health;
}

public OnTest(playerid, Float:health)
{
    return playerid + _:health;
}

main()
{
    return 0;
}
