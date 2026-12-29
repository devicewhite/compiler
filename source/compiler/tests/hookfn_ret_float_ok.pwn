#include <console>
#pragma rational Float

stock Float:value()
{
    return 1.5;
}

hookfn Float:value()
{
    return value();
}

main()
{
    printf("ok=%d\n", value() == 1.5);
}
