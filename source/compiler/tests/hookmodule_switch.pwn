#include <console>

stock value()
{
    return 1;
}

#module aa

hookfn value()
{
    return value() + 10;
}

#module bb

hookfn value()
{
    return value() + 100;
}

#module aa

hookfn value()
{
    return value() + 1000;
}

main()
{
    printf("value=%d\n", value());
}
