#include <console>

stock value()
{
    return 1;
}

hookfn value()
{
    return value() + 10;
}

stock als_value()
{
    return value() + 100;
}

#define value als_value

stock middle()
{
    return value();
}

hookfn value()
{
    return value() + 1000;
}

main()
{
    printf("middle=%d after=%d\n", middle(), value());
}
