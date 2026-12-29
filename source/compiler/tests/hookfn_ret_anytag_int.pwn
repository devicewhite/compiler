#include <console>
#pragma rational Float

stock _:value()
{
    return 1;
}

hookfn value()
{
    return value() + 10;
}

main()
{
    printf("value=%d\n", value());
}
