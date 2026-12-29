#include <console>

stock SomeLongFunctionName()
{
    return 1;
}

/* Without the alias the generated name would be
 * "hookmodule_longname1_SomeLongFunctionName", past the maximum
 * symbol name length; the short alias keeps it inside.
 */
#module m

hookfn SomeLongFunctionName()
{
    return SomeLongFunctionName() + 10;
}

main()
{
    printf("value=%d\n", SomeLongFunctionName());
}
