#include <console>

// A closure that escapes keeps its own context alive after the
// enclosing function returns; every invocation gets its own.

new Func:g_counter<>;
new Func:g_slots<i>[2];

stock MakeCounter(start)
{
    new count = start;
    inline Next()
    {
        return ++count;
    }
    g_counter = inline Next;
}

stock Func:MakeAdder<i>(base)
{
    inline Add(x)
    {
        return base + x;
    }
    return inline Add;
}

main()
{
    MakeCounter(100);
    new first_call = g_counter();
    printf("counter=%d %d\n", first_call, g_counter());

    // a second invocation does not disturb the first context
    new Func:first<> = g_counter;
    inline_claim(first);
    MakeCounter(200);
    new second_call = g_counter();
    printf("second=%d first=%d\n", second_call, first());
    inline_release(first);
    inline_release(g_counter);

    new Func:add5<i> = MakeAdder(5);
    printf("add5=%d\n", add5(37));
    inline_release(add5);

    // stored in an array element and called through it; the bare
    // name as a value also escapes
    new base = 10;
    inline Add(x)
    {
        return base + x;
    }
    g_slots[0] = Add;
    printf("slot=%d\n", g_slots[0](5));
    inline_release(g_slots[0]);
}
