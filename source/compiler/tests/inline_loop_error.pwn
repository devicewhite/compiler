main()
{
    new total = 0;
    for (new i = 0; i < 3; i++)
    {
        inline Add()
        {
            total += i;
            return total;
        }
    }
    return total;
}
