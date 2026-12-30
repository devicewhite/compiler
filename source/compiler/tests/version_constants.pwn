#include <console>

/* The Pawn version stays at the official 3.10.11; the Neon version is
 * separate.  See VERSIONING.md for how the Neon version is counted. */
#if !defined __neon_major__ || !defined __neon_minor__ || !defined __neon_patch__ || !defined __neon_build__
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
    printf("pawn=%x build=%d neon=%d.%d.%d.%d\n",
        __Pawn, __PawnBuild,
        __neon_major__, __neon_minor__, __neon_patch__, __neon_build__);
}
