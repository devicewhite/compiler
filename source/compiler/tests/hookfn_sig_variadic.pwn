#pragma rational Float

stock log(const format[], {Float,_}:...)
{
    return format[0];
}

hookfn log(const format[], {_}:...)
{
    return format[0];
}

main()
{
    return 0;
}
