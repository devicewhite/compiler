#include <console>

forward OnTest(playerid);

hookcb OnTest(playerid)
{
    printf("hook1=%d\n", playerid);
    return OnTest(playerid + 1);
}

hook callback OnTest(playerid)
{
    printf("hook2=%d\n", playerid);
    return OnTest(playerid + 1);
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
