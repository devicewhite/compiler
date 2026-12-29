stock value()
{
    return 1;
}

stock other()
{
    return 2;
}

#define value (other() + 10)

hookfn value()
{
    return 1;
}

main()
{
    return 0;
}
