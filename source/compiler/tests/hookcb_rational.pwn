#include <console>
#pragma rational Float

forward Float:OnTest(Float:value);

hookcb Float:OnTest(Float:value)
{
    return OnTest(value);
}

public Float:OnTest(Float:value)
{
    return value;
}

main()
{
    printf("ok=%d", OnTest(1.5) == 1.5);
}
