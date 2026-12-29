#include <console>

forward OnTest(playerid);

hookcb OnTest(playerid)
{
    printf("hook1=%d\n", playerid);
    return OnTest(playerid + 1);
}

forward ALS_OnTest(playerid);

public OnTest(playerid)
{
    printf("wrapper=%d\n", playerid);
    return ALS_OnTest(playerid);
}
#define OnTest ALS_OnTest

public OnTest(playerid)
{
    printf("public=%d\n", playerid);
    return playerid;
}
#undef OnTest

main()
{
    printf("result=%d\n", OnTest(10));
}
