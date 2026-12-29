#pragma rational Float

forward Init();

hookcb Init()
{
        return Init();
}

public Init()
{
        return 0;
}

hookfn printf(const src[], {Float,_}:...)
{
        printf(src, __args__);
        return 0;
}

main()
{
        Init();

        printf("%d %d", 5, 5);
}
