#include <console>
#pragma rational Float

// Gato ".format": "{}".format(valor) on a string literal. Each "{}"
// pair is one placeholder, filled in order; the specifier comes from
// the argument (array/string "%s", Float: "%f", anything else "%d").
// "\{" is a literal '{', a lone '}' is literal, '%' is literal.

native format(output[], len, const format[], {Float,_}:...);

main()
{
    new nivel = 8;
    new nome[16] = "DeviceBlack";
    new Float:hp = 42.5;

    printf("%s\n", "nivel={}".format(nivel));
    printf("%s\n", "{} tem {} de hp e nivel {}".format(nome, hp, nivel + 1));
    printf("%s\n", "conjunto=\{total} 100% } {}".format(7));
    printf("%s | %s\n", "a={}".format(1), "b={}".format(2));
    printf("%s\n", "sem placeholder".format());
    printf("%s\n", "\{literal}".format());
}
