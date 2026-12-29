#include <console>

stock bool:flag()
{
    return true;
}

hookfn bool:flag()
{
    return flag();
}

main()
{
    printf("ok=%d\n", flag() == true);
}
