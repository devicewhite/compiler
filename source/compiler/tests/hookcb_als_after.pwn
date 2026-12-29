#include <console>

forward OnTest(playerid);

hookcb OnTest(playerid)
{
    printf("hook1=%d", playerid);
    return OnTest(playerid + 1);
}

forward ALS_OnTest(playerid);

public OnTest(playerid)
{
    printf("wrapper=%d", playerid);
    return ALS_OnTest(playerid);
}
#define OnTest ALS_OnTest

public OnTest(playerid)
{
    printf("public=%d", playerid);
    return playerid;
}
#undef OnTest

main()
{
    printf("result=%d", OnTest(10));
}
