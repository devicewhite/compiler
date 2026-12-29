stock value()
{
    return 1;
}

/* The hook after the #include is generated as "par2_value": the
 * include's "#module lib" does not leak back into this file, and
 * the "par" count resumes where it left off.
 */
stock par2_value()
{
    return 2;
}

#module par

hookfn value()
{
    return value() + 10;
}

#include "hookmodule_lib.inc"

hookfn value()
{
    return value() + 1000;
}

main()
{
    return value();
}
