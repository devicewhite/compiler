#include <console>
#include <string>

forward OnTest(playerid, message[], &score);

hookcb OnTest(playerid, message[], &score)
{
    strcat(message, "-hook", 32);
    score += 1;
    return OnTest(playerid, message, score);
}

public OnTest(playerid, message[], &score)
{
    printf("public=%d %s %d\n", playerid, message, score);
    score += 10;
    return score;
}

main()
{
    new message[32] = "start";
    new score = 1;
    printf("result=%d %s %d\n", OnTest(7, message, score), message, score);
}
