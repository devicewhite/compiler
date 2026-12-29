hookcb OnTest(playerid)
{
    printf("a=%d", playerid);
    return OnTest(playerid + 1);
}
