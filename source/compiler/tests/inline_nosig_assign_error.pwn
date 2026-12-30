new Func:g_cb;

main()
{
    inline Pair(a, b)
    {
        return a + b;
    }
    g_cb = inline Pair;
    return 0;
}
