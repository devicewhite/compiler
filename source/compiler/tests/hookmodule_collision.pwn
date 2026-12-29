stock value()
{
    return 1;
}

stock dbg1_value()
{
    return 2;
}

#module dbg

hookfn value()
{
    return value() + 10;
}

main()
{
    return value();
}
