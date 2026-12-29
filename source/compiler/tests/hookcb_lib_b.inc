hookcb OnTest(playerid)
{
    printf("b=%d\n", playerid);
    return OnTest(playerid + 1);
}
