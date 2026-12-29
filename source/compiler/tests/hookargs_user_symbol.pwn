#include <console>

// "__args__" is contextual: a user variable with this name wins and
// is passed as a plain argument.

stock sink(value)
{
    return value;
}

stock relay({_}:...)
{
    new __args__ = 41;
    return sink(__args__);
}

main()
{
    printf("value=%d\n", relay(1));
}
