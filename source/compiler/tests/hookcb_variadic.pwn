#include <console>

forward OnTest(...);

hookcb OnTest(...)
{
    printf("hook=%d", numargs());
    return OnTest(7);
}

public OnTest(...)
{
    printf("public=%d %d", numargs(), getarg(0));
    return getarg(0);
}

main()
{
    printf("result=%d", OnTest(1, 2, 3));
}
