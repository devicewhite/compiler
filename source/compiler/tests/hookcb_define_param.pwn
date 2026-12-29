forward OnTest(playerid);

#define OnTest(%0) Other(%0)

hookcb OnTest(playerid)
{
    return playerid;
}

main()
{
    return 0;
}
