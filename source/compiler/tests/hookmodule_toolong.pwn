stock SomeLongFunctionName()
{
    return 1;
}

hookfn SomeLongFunctionName()
{
    return SomeLongFunctionName() + 10;
}

main()
{
    return SomeLongFunctionName();
}
