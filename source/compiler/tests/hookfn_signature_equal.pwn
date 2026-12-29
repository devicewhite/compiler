#include <console>
#pragma rational Float

forward stock value(Float:a, &b, const text[], c = 3);

stock value(Float:a, &b, const text[], c = 3)
{
    return _:(a > 0.0) + b + text[0] + c;
}

hookfn value(Float:x, &y, const source[], z = 3)
{
    return value(x, y, source, z) + 100;
}

main()
{
    new b = 2;
    printf("value=%d\n", value(1.0, b, "A"));
}
