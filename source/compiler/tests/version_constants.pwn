#include <console>

/* The Pawn version stays at the official 3.10.11; the Gato version is
 * separate.  See VERSIONING.md for how the Gato version is counted. */
#if !defined __gato_major__ || !defined __gato_minor__ || !defined __gato_patch__ || !defined __gato_build__
    #error version constants missing
#endif

#if __Pawn != 0x030A
    #error __Pawn must stay at 3.10
#endif

#if __PawnBuild != 11
    #error __PawnBuild must stay at 11
#endif

main()
{
    printf("pawn=%x build=%d gato=%d.%d.%d.%d\n",
        __Pawn, __PawnBuild,
        __gato_major__, __gato_minor__, __gato_patch__, __gato_build__);
}
