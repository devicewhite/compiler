#include <console>

stock Alpha:value()
{
    return Alpha:1;
}

hookfn Beta:value()
{
    return Beta:2;
}

main()
{
    printf("value=%d\n", _:value());
}
