#include <console>
#pragma rational Float

forward Float:OnTest(Float:value);

hookcb Float:OnTest(Float:value)
{
    return OnTest(value + 1.0);
}

public Float:OnTest(Float:value)
{
    return value * 2.0;
}

main()
{
    printf("ok=%d\n", OnTest(1.5) == 5.0);
}
