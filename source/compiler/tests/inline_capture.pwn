#include <console>

// Native closures: "inline Name(params) { ... }" inside a function
// captures the enclosing locals by reference.  Passing "inline Name"
// where a Func:callback<...> is expected hands the closure over, and
// the receiver calls it directly.

stock Apply(Func:callback<i>, value)
{
    return callback(value);
}

main()
{
    new total = 40;
    new name[16] = "DeviceBlack";
    new nums[3] = {10, 20, 30};

    inline Add(x)
    {
        total += x;
        return total;
    }

    // immediate call by name, capture writes through to the parent
    printf("immediate=%d total=%d\n", Add(2), total);

    // handed to a function that calls it through its Func: parameter
    printf("applied=%d total=%d\n", Apply(inline Add, 100), total);

    // the parent writing is visible inside the closure
    total = 7;
    printf("seen=%d\n", Add(1));

    inline Rename()
    {
        name[0] = 'X';
        nums[1] = 99;
        return nums[0] + nums[1] + nums[2];
    }

    // string/array captures copy the content, writes persist
    printf("sum=%d name=%s nums1=%d\n", Rename(), name, nums[1]);
}
