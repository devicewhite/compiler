#include <console>

forward Func:MakeStep<i>();

// Nested closures capture through the chain, a closure can call
// itself by name, and an unused stock containing a closure must
// not disturb the rest of the script.

stock NeverUsed()
{
    new n = 1;
    inline Hidden()
    {
        return n;
    }
    return Hidden();
}

main()
{
    new outer = 1;
    inline Middle()
    {
        new inner = 10;
        inline Deep()
        {
            return outer + inner;
        }
        return Deep();
    }
    printf("nested=%d\n", Middle());

    new depth = 0;
    inline Rec(n)
    {
        ++depth;
        if (n <= 0)
            return 0;
        return Rec(n - 1) + 1;
    }
    printf("rec=%d depth=%d\n", Rec(5), depth);

    // declaring inside a loop is error 124 (see inline_loop_error);
    // a factory call per iteration is the supported shape, and
    // releasing each time keeps the arena from filling
    new sum = 0;
    for (new i = 0; i < 5000; i++)
    {
        new Func:cb<i> = MakeStep();
        sum += cb(i);
        inline_release(cb);
    }
    printf("loop=%d\n", sum);
}

stock Func:MakeStep<i>()
{
    inline Step(x)
    {
        return x + 1;
    }
    return inline Step;
}
