stock value()
{
    return 1;
}

stock hookfn_collision1_value()
{
    return 2;
}

hookfn value()
{
    return value() + 10;
}

main()
{
    return value();
}
