#include <console>

forward OnTest(playerid);

hookcb OnTest(playerid)
{
    printf("hook1=%d\n", playerid);
    return 5;
}

hookcb OnTest(playerid)
{
    printf("hook2=%d\n", playerid);
    return OnTest(playerid);
}

public OnTest(playerid)
{
    printf("public=%d\n", playerid);
    return playerid;
}

main()
{
    printf("result=%d\n", OnTest(10));
}
