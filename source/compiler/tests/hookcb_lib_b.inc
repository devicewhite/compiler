hookcb OnTest(playerid)
{
    printf("b=%d", playerid);
    return OnTest(playerid + 1);
}
