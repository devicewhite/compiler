#include <console>

forward OnTest(...);

hookcb OnTest(...)
{
    printf("hook=%d\n", numargs());
    return OnTest(7);
}

public OnTest(...)
{
    printf("public=%d %d\n", numargs(), getarg(0));
    return getarg(0);
}

main()
{
    printf("result=%d\n", OnTest(1, 2, 3));
}
