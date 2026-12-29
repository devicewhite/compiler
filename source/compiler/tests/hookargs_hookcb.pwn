#include <console>
#include <float>

// A variadic callback link forwards its extras to the next link.

forward OnHookArgs(base, {Float,_}:...);

hookcb OnHookArgs(base, {Float,_}:...)
{
    printf("hook base=%d\n", base);
    return OnHookArgs(base + 1, __args__);
}

public OnHookArgs(base, {Float,_}:...)
{
    new total = base;
    for (new i = 1; i < numargs(); i++)
        total += getarg(i);
    printf("final total=%d nargs=%d\n", total, numargs());
    return total;
}

main()
{
    printf("result=%d\n", OnHookArgs(10, 20, 30));
}
