hookcb OnTest(playerid)
{
    printf("a=%d\n", playerid);
    return OnTest(playerid + 1);
}
