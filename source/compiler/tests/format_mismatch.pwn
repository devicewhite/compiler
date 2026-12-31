native printf(const format[], {Float,_}:...);
native format(output[], len, const format[], {Float,_}:...);

main()
{
    printf("%s", "{} {}".format(1));
}
