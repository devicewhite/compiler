stock value()
{
    return 1;
}

/* The third hook is generated as "aa2_value": the count belongs to
 * the module name, so switching to "bb" and back to "aa" resumes
 * the "aa" count instead of restarting it.
 */
stock aa2_value()
{
    return 2;
}

#module aa

hookfn value()
{
    return value() + 10;
}

#module bb

hookfn value()
{
    return value() + 100;
}

#module aa

hookfn value()
{
    return value() + 1000;
}

main()
{
    return value();
}
