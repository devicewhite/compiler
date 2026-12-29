Pawn compiler 3.11.11 - hookfn / hookcb / __args__
==================================================

Each folder is a self-contained pawncc for one platform:

  pawncc-windows/        pawncc.exe, 32-bit, static CRT
  pawncc-linux/          pawncc, 32-bit x86
  pawncc-termux-arm64/   pawncc, ARM64 for Android/Termux

The include/ folder must stay next to the executable: pawncc looks
for default.inc (and the other standard includes) in include/ beside
itself.  There is no pawnc.dll / libpawnc.so to keep around; the
compiler library is linked in statically.

All three emit 32-bit-cell .amx files (sNAMEMAX=63, like the
official open.mp build), so the output runs on SA-MP / open.mp
servers as usual.  Only the compiler version moved to 3.11; the
AMX file format is unchanged.

Usage:
  pawncc gamemode.pwn

On Termux, make it executable once after extracting:
  chmod +x pawncc
  ./pawncc gamemode.pwn

The optional codepage tables are not included; they are only needed
when compiling with an explicit codepage option.
