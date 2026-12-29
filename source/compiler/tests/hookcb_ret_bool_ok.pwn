#include <console>

forward bool:OnTest();

hookcb bool:OnTest()
{
    return OnTest();
}

public bool:OnTest()
{
    return true;
}

main()
{
    printf("ok=%d\n", OnTest() == true);
}
