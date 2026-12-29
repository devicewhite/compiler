#include <console>
#pragma rational Float

stock value()
{
    return 1;
}

hookfn _:value()
{
    return value() + 10;
}

main()
{
    printf("value=%d\n", value());
}
