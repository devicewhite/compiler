#include <console>
#include <float>

// "__args__" in any variadic function, not only in hooks: the extras
// are forwarded verbatim, by reference, in order.

stock sink(base, {Float,_}:...)
{
    new total = base;
    for (new i = 1; i < numargs(); i++)
        total += getarg(i);
    return total;
}

stock relay(base, {Float,_}:...)
{
    new sentinel = 777;
    new result = sink(base, __args__);
    if (sentinel != 777)
        return -1;
    return result;
}

stock relayexplicit(base, {Float,_}:...)
{
    // an explicit extra in front of the forwarded ones
    return sink(base, 100, __args__);
}

stock bump({Float,_}:...)
{
    setarg(0, 0, getarg(0) + 1);
    return numargs();
}

stock relaybump({Float,_}:...)
{
    return bump(__args__);
}

stock total(base, {Float,_}:...)
{
    new sum = base;
    for (new i = 1; i < numargs(); i++)
        sum += getarg(i);
    return sum;
}

hookfn total(base, {Float,_}:...)
{
    return total(base, __args__) + 10;
}

hookfn total(base, {Float,_}:...)
{
    return total(base, __args__) + 100;
}

stock firstextra(base, {Float,_}:...)
{
    #pragma unused base
    return getarg(1);
}

stock relayfirst(base, {Float,_}:...)
{
    return firstextra(base, __args__);
}

stock withdefault(base, other = 10, {_}:...)
{
    new total = base + other;
    for (new i = 2; i < numargs(); i++)
        total += getarg(i);
    return total;
}

stock relaydefault(base, {_}:...)
{
    return withdefault(base, _, __args__);
}

main()
{
    new x = 41;
    printf("zero=%d one=%d many=%d\n", relay(5), relay(5, 1), relay(1, 2, 3, 4, 5, 6, 7, 8));
    printf("explicit=%d nested=%d\n", relayexplicit(1, 2, 3), relay(10, 20) + 1000);
    printf("bump=%d x=%d\n", relaybump(x), x);
    printf("chained=%d\n", total(1, 2, 3));
    printf("floatbits=%d default=%d\n", relayfirst(0, 2.5), relaydefault(1, 2, 3));
}
