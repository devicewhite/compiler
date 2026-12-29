#include <console>

forward OnTest(playerid);

#module cb

hookcb OnTest(playerid)
{
    printf("hook1=%d", playerid);
    return OnTest(playerid + 1);
}

hook callback OnTest(playerid)
{
    printf("hook2=%d", playerid);
    return OnTest(playerid + 1);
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
