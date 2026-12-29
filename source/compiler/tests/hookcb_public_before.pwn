#include <console>

forward OnTest(playerid);

public OnTest(playerid)
{
    printf("public=%d", playerid);
    return playerid;
}

hookcb OnTest(playerid)
{
    printf("hook1=%d", playerid);
    return OnTest(playerid + 1);
}

main()
{
    printf("result=%d", OnTest(10));
}
