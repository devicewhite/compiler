#include <console>

stock value()
{
    return 1;
}

#include "hookfn_lib_a.inc"
#include "hookfn_lib_b.inc"

main()
{
    printf("value=%d\n", value());
}
