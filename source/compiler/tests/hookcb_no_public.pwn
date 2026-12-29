#include <console>

forward OnTest(playerid);

hookcb OnTest(playerid)
{
    printf("hook1=%d", playerid);
    return OnTest(playerid + 1);
}

hookcb OnTest(playerid)
{
    printf("hook2=%d", playerid);
    return playerid;
}

main()
{
    printf("result=%d", OnTest(10));
}
