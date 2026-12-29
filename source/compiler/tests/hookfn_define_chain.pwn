#include <console>

stock value()
{
    return 1;
}

stock b_value()
{
    return value() + 10;
}

#define value a_value
#define a_value b_value

hookfn value()
{
    return value() + 100;
}

main()
{
    printf("value=%d\n", value());
}
