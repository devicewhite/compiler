#include <console>

hookfn printf(const format[], {Float,Fixed,_}:...)
{
    return printf(format);
}

main()
{
    printf("native hook\n");
}
