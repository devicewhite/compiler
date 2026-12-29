#include <console>

forward OnTest(playerid);

#include "hookcb_lib_a.inc"
#include "hookcb_lib_b.inc"

public OnTest(playerid)
{
    printf("public=%d", playerid);
    return playerid;
}

main()
{
    printf("result=%d", OnTest(10));
}
