stock Apply(Func:callback<i>, value)
{
    return callback(value);
}

main()
{
    inline Pair(a, b)
    {
        return a + b;
    }
    return Apply(inline Pair, 1);
}
