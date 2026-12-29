#include <console>

stock value()
{
    return 1;
}

stock before()
{
    return value();
}

stock als_value()
{
    return value() + 10;
}

#define value als_value

stock middle()
{
    return value();
}

hookfn value()
{
    return value() + 100;
}

main()
{
    printf("before=%d middle=%d after=%d\n", before(), middle(), value());
}
