stock my_value(x)
{
    return x + 1;
}

#define value(%0) my_value(%0)

hookfn value(x)
{
    return x;
}

main()
{
    return value(1);
}
