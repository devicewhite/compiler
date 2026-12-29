#include <console>

forward OnTest(playerid);

public OnTest(playerid)
{
    printf("public=%d\n", playerid);
    return playerid;
}

hookcb OnTest(playerid)
{
    printf("hook1=%d\n", playerid);
    return OnTest(playerid + 1);
}

main()
{
    printf("result=%d\n", OnTest(10));
}
