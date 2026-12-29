#include <console>
#include <float>

// Forwarding to a native: the stack clean-up after the call uses the
// run-time byte count, and the return value and locals survive it.

stock callprintf({Float,_}:...)
{
    new sentinel = 55;
    printf("forwarded %d %d %s\n", __args__);
    if (sentinel != 55)
        return -1;
    return sentinel;
}

hookfn printf(const format[], {Float,Fixed,_}:...)
{
    return printf(format, __args__);
}

main()
{
    printf("plain\n");
    printf("hooked %d %s\n", 42, "oi");
    printf("sentinel=%d\n", callprintf(7, 8, "fim"));
    printf("after\n");
}
