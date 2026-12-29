#include <console>

forward OnTest(playerid);

#include "hookcb_lib_a.inc"
#include "hookcb_lib_b.inc"

public OnTest(playerid)
{
    printf("public=%d\n", playerid);
    return playerid;
}

main()
{
    printf("result=%d\n", OnTest(10));
}
