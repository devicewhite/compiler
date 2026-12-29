#include <console>

forward OnTest();

stock helper()
{
    return 40;
}

stock value()
{
    return 1;
}

hookfn value()
{
    return value() + 1;
}

hookcb OnTest()
{
    printf("hook");
    return OnTest();
}

public OnTest()
{
    // helper() and the value() hook are only reachable from this
    // substitute; both bodies must survive referrer reduction.
    printf("public=%d", helper() + value());
    return 0;
}

main()
{
    OnTest();
}
