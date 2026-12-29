stock value()
{
    return 1;
}

hookfn value()
{
    if (value())
        return 1;
}

main()
{
    return value();
}
