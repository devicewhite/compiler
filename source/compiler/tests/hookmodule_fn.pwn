#include <console>

stock value()
{
    return 1;
}

#module dbg

hookfn value()
{
    return value() + 10;
}

hook function value()
{
    return value() + 100;
}

main()
{
    printf("value=%d\n", value());
}
