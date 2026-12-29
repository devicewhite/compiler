#include <console>

stock value()
{
    return 1;
}

stock before()
{
    return value();
}

hookfn value()
{
    return value() + 10;
}

hook function value()
{
    return value() + 100;
}

stock after()
{
    return value();
}

main()
{
    printf("before=%d after=%d\n", before(), after());
}
