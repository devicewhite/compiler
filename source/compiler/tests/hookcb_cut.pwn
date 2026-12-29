#include <console>

forward OnTest(playerid);

hookcb OnTest(playerid)
{
    printf("hook1=%d", playerid);
    return 5;
}

hookcb OnTest(playerid)
{
    printf("hook2=%d", playerid);
    return OnTest(playerid);
}

public OnTest(playerid)
{
    printf("public=%d", playerid);
    return playerid;
}

main()
{
    printf("result=%d", OnTest(10));
}
