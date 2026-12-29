#include <console>

stock value()
{
    return 1;
}

stock a_value()
{
    return value() + 10;
}

#define value a_value

hookfn value()
{
    return value() + 100;
}

stock b_value()
{
    return value() + 1000;
}

#undef value
#define value b_value

hookfn value()
{
    return value() + 10000;
}

main()
{
    printf("value=%d\n", value());
}
