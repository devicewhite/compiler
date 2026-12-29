#pragma rational Float

// Widening the variadic tag allowlist is still an error: the hook
// would accept Float extras that the target never agreed to take,
// and forwarding them would break the target's contract. (Narrowing
// is allowed; see hookfn_sig_variadic_subset.)

stock log(const format[], {_}:...)
{
    return format[0];
}

hookfn log(const format[], {Float,_}:...)
{
    return format[0];
}

main()
{
    return 0;
}
