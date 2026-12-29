#include <console>

stock value()
{
    return 1;
}

/* Both includes declare the same module name, so they share one
 * counter ("shared1_value", "shared2_value") instead of colliding.
 */
#include "hookmodule_same_a.inc"
#include "hookmodule_same_b.inc"

main()
{
    printf("value=%d\n", value());
}
