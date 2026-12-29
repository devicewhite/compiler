/*
    GunGame is an example gamemode.
    It contains minimal features to be fun out of the box. It is up to the
    developer to add their own ideas to it.

    Possibilites for new features include:
        - Multiple skins
        - Different maps
        - Textdraws instead of gametext
        - 'Effects' for weapons (e.g. exploding bullets for the
            otherwise boring rifle)

    Originally made by NotUnlikeTheWaves

    Authors:
        - NotUnlikeTheWaves
        - AmyrAhmady (iAmir)

    Modified by DeviceBlack's compiler fork to demonstrate native
    hooking in the Pawn compiler itself (hookfn / hookcb / __args__).
    Gameplay is unchanged: every hook only observes, logs or prefixes,
    then passes control to the next link / the original function.
    Search for "HOOK DEMO" to find each hook and what it does.
*/

#define MIXED_SPELLINGS

#include <open.mp>

/*
    HOOK DEMO: native function hooks (hookfn) and the __args__ forwarder.

    A hookfn wraps a function: every call below the hook goes to the
    hook first, and calling the original name inside the hook body
    calls the previous link (or the real native, for the first link).
    The compiler checks the signature against the target, so a typo
    here is a compile error, not a runtime surprise.
*/

// HOOK DEMO: variadic log helper. __args__ forwards every extra
// argument it received, so callers keep printf-style formatting.
stock GGLog(const fmt[], {Float, _}:...)
{
    // Build the prefixed format first, then forward the extras with
    // __args__ so %d/%s in the caller's format still consume them.
    new prefixed[192];
    format(prefixed, sizeof prefixed, "[GunGame] %s", fmt);
    printf(prefixed, __args__);
}

// HOOK DEMO: hook printf itself. The open.mp stdlib already ALS-
// renames printf( to __printf( with a function-like #define, and a
// hookfn on "printf" is rejected with error 112 (not a simple
// rename) -- so the hook targets __printf, which is where every
// printf call in the gamemode actually lands. The hook narrows the
// tag list to {Float, _}, which is allowed: a variadic tag list may
// narrow, never widen. __args__ forwards the extras untouched, so
// output is identical apart from the prefix.
hookfn __printf(const fmt[], {Float, _}:...)
{
    new prefixed[192];
    format(prefixed, sizeof prefixed, "[gg] %s", fmt);
    __printf(prefixed, __args__);
    return 1;
}

// HOOK DEMO: prefix every client message. SendClientMessage is
// variadic in the open.mp stdlib, so the hook forwards with __args__
// and the message text/arguments reach the player unchanged.
// Return tag must match the native: bool.
hookfn bool:SendClientMessage(playerid, colour, const fmt[], {Float, _}:...)
{
    new prefixed[192];
    format(prefixed, sizeof prefixed, "[GunGame] %s", fmt);
    return SendClientMessage(playerid, colour, prefixed, __args__);
}

// HOOK DEMO: observe weapon handouts (spawn, level-up) without
// changing them. Return tag bool matches the native.
hookfn bool:GivePlayerWeapon(playerid, WEAPON:weaponid, ammo)
{
    GGLog("GivePlayerWeapon playerid=%d weapon=%d ammo=%d", playerid, _:weaponid, ammo);
    return GivePlayerWeapon(playerid, weaponid, ammo);
}

// HOOK DEMO: observe teleports/spawns. Coordinates pass through
// exactly as the gamemode set them.
hookfn bool:SetPlayerPos(playerid, Float:x, Float:y, Float:z)
{
    GGLog("SetPlayerPos playerid=%d pos=%.2f, %.2f, %.2f", playerid, x, y, z);
    return SetPlayerPos(playerid, x, y, z);
}

// Amount of kills required per level-up
#define KILLS_PER_LEVEL 3

// Definition of body part ID that corresponds to the head of a character
#define BODYPART_HEAD 9

// These are the random locations the user can spawn at
// x - y - z - rotation angle
new const
    Float:gRandPos[9][4] =
    {
        {-1291.6622, 2513.7566, 87.0500, 355.3697},
        {-1303.8662, 2527.4270, 87.5878, 358.6714},
        {-1308.1099, 2544.3853, 87.7422, 171.4412},
        {-1321.0725, 2526.1138, 87.4379, 183.3481},
        {-1335.7893, 2520.8984, 87.0469, 270.7455},
        {-1298.5408, 2547.2991, 87.6747, 356.4313},
        {-1291.3345, 2533.8853, 87.7422, 92.7705},
        {-1288.5410, 2528.5769, 87.6331, 183.0114},
        {-1316.3402, 2499.9949, 87.0420, 271.8305}
    },
    WEAPON:gWeaponList[] =
    {
        WEAPON_COLT45,
        WEAPON_SILENCED,
        WEAPON_TEC9,
        WEAPON_UZI,
        WEAPON_MP5,
        WEAPON_GRENADE,
        WEAPON_SHOTGUN,
        WEAPON_SHOTGSPA,
        WEAPON_SAWEDOFF,
        WEAPON_RIFLE,
        WEAPON_AK47,
        WEAPON_M4,
        WEAPON_SNIPER,
        WEAPON_DEAGLE
    }
;

enum e_STATUS
{
    e_LEVEL,
    e_KILLS_AT_LEVEL,
    bool:e_DEAD,
    bool:e_HOLDING_PRIMARY // Whether the player holds their primary weapon
};

new
    gPlayerStatus[MAX_PLAYERS][e_STATUS],
    Text:gRespawn,
    bool:gGameInProgress
;

forward Restart();

main()
{
    print("\n----------------------------------");
    print(" gungame is a gun game mode released as");
    print(" an example mode for open.mp");
    print(" ");
    print(" Author: NotUnlikeTheWaves (github)");
    print("----------------------------------\n");
}

/*
    HOOK DEMO: callback hooks (hookcb).

    A hookcb wraps a callback: the server still calls the real public
    name, the compiler-generated dispatcher enters the first link, and
    calling the callback name inside a link calls the NEXT link (or
    the gamemode's own public, for the last link). Not calling it cuts
    the chain. Links are stock functions, so only the dispatcher
    occupies the AMX public table. The forward must already exist --
    the open.mp stdlib declares all of these.
*/

// HOOK DEMO: first link logs startup, then passes to the next link.
hookcb OnGameModeInit()
{
    GGLog("OnGameModeInit hook link 1: starting up");
    return OnGameModeInit();
}

// HOOK DEMO: second link, proving links chain in declaration order.
hookcb OnGameModeInit()
{
    GGLog("OnGameModeInit hook link 2: handing over to the gamemode");
    return OnGameModeInit();
}

public OnGameModeInit()
{
    SetGameModeText("Gun Game");
    AddPlayerClass(0, -1291.6622, 2513.7566, 87.0500, 355.3697, WEAPON_FIST, 0, WEAPON_FIST, 0, WEAPON_FIST, 0);
    ShowPlayerMarkers(PLAYER_MARKERS_MODE_OFF);
    gRespawn = TextDrawCreate(320.000000, 155.000000, "~y~Press '~r~~k~~VEHICLE_ENTER_EXIT~~y~' to spawn!");
    TextDrawAlignment(gRespawn, TEXT_DRAW_ALIGN_CENTER);
    TextDrawBackgroundColor(gRespawn, 255);
    TextDrawFont(gRespawn, TEXT_DRAW_FONT_2);
    TextDrawLetterSize(gRespawn, 0.549999, 1.500000);
    TextDrawColor(gRespawn, -65281);
    TextDrawSetOutline(gRespawn, 0);
    TextDrawSetProportional(gRespawn, true);
    TextDrawSetShadow(gRespawn, 3);
    gGameInProgress = true;
    return 1;
}

// HOOK DEMO: chain cut. This link deliberately does NOT call
// OnGameModeExit(), so the gamemode's public below never runs.
// That is safe here only because the public does nothing but
// return 1; cutting a chain anywhere else changes gameplay.
hookcb OnGameModeExit()
{
    GGLog("OnGameModeExit hook: chain cut here, public not called");
    return 1;
}

public OnGameModeExit()
{
    return 1;
}

public OnPlayerRequestClass(playerid, classid)
{
    SetPlayerPos(playerid, 1958.3783, 1343.1572, 15.3746);
    SetPlayerCameraPos(playerid, -1251.1089, 2551.7546, 104.6863);
    SetPlayerCameraLookAt(playerid, -1302.1554, 2533.4226, 93.8427);
    return 1;
}

// HOOK DEMO: log who connects (name lookup included), then let the
// gamemode's own OnPlayerConnect send the welcome messages. The
// SendClientMessage hook above prefixes each of them.
hookcb OnPlayerConnect(playerid)
{
    new name[MAX_PLAYER_NAME + 1];
    GetPlayerName(playerid, name, sizeof name);
    GGLog("OnPlayerConnect hook: playerid=%d name=%s", playerid, name);
    return OnPlayerConnect(playerid);
}

public OnPlayerConnect(playerid)
{
    SendClientMessage(playerid, 0xFF0000FF, "Welcome to Gun Game! The rules are simple:");
    SendClientMessage(playerid, 0xFFFFFFFF, "You start with two pistols. You advance to the next weapon by killing other players.");
    SendClientMessage(playerid, 0xFFFFFFFF, "The last stage is the Desert Eagle! Get enough kills with it, and you win the round!");
    SendClientMessage(playerid, 0xFFFFFFFF, "You also have a knife. Use it to demote other players!");
    SendClientMessage(playerid, 0xFFFFFFFF, "Have fun, and let the games begin!");
    gPlayerStatus[playerid][e_LEVEL] = 0;
    gPlayerStatus[playerid][e_KILLS_AT_LEVEL] = 0;
    gPlayerStatus[playerid][e_DEAD] = true;
    gPlayerStatus[playerid][e_HOLDING_PRIMARY] = true;
    TextDrawHideForPlayer(playerid, gRespawn);
    SetPlayerColor(playerid, 0xFF0000FF);
    return 1;
}

public OnPlayerSpawn(playerid)
{
    // Set position
    new rand = random(9);
    SetPlayerPos(playerid, gRandPos[rand][0], gRandPos[rand][1], gRandPos[rand][2]);
    SetPlayerFacingAngle(playerid, gRandPos[rand][3]);
    SetPlayerWorldBounds(playerid, -1274.2817, -1358.5095, 2575.6509, 2472.3486);
    SetCameraBehindPlayer(playerid);

    // Give the right weapons to the player
    GivePlayerWeapon(playerid, WEAPON_KNIFE, 1);
    GivePlayerWeapon(playerid, gWeaponList[gPlayerStatus[playerid][e_LEVEL]], 65535);

    // General stuff
    gPlayerStatus[playerid][e_DEAD] = false;
    gPlayerStatus[playerid][e_HOLDING_PRIMARY] = true;
    return 1;
}

// HOOK DEMO: observe every death before the gamemode scores it.
// Parameters arrive exactly as the server sent them and are passed
// on unchanged; the return value of the public is handed back.
hookcb OnPlayerDeath(playerid, killerid, WEAPON:reason)
{
    GGLog("OnPlayerDeath hook: playerid=%d killerid=%d reason=%d", playerid, killerid, _:reason);
    return OnPlayerDeath(playerid, killerid, reason);
}

public OnPlayerDeath(playerid, killerid, WEAPON:reason)
{
    SendDeathMessage(killerid, playerid, reason);
    TogglePlayerSpectating(playerid, true);
    TextDrawShowForPlayer(playerid, gRespawn);
    gPlayerStatus[playerid][e_DEAD] = true;
    if(killerid == INVALID_PLAYER_ID)
    {
        SetPlayerCameraPos(playerid, -1251.1089, 2551.7546, 104.6863);
        SetPlayerCameraLookAt(playerid, -1302.1554, 2533.4226, 93.8427);
    }
    else
    {
        PlayerSpectatePlayer(playerid, killerid);

        // Knife deaths are humiliating, and demote the player.
        if(reason == WEAPON_KNIFE)
        {
            GameTextForPlayer(killerid, "~r~Humiliation!~n~~y~You demoted someone!", 1650, 6);
            GameTextForPlayer(playerid, "~r~Humiliated~n~~y~You got demoted!", 1650, 6);
            if(gPlayerStatus[playerid][e_LEVEL] != 0) gPlayerStatus[playerid][e_LEVEL]--;
            gPlayerStatus[playerid][e_KILLS_AT_LEVEL] = 0;

        }
        gPlayerStatus[killerid][e_KILLS_AT_LEVEL]++;
        if(gPlayerStatus[killerid][e_KILLS_AT_LEVEL] == KILLS_PER_LEVEL)
        {
            gPlayerStatus[killerid][e_KILLS_AT_LEVEL] = 0;
            gPlayerStatus[killerid][e_LEVEL]++;

            //Player has won the game.
            if(gPlayerStatus[killerid][e_LEVEL] == sizeof gWeaponList)
            {
                EndRound();
            }
            else
            {
                GameTextForPlayer(killerid, "~r~Player Killed!~n~~y~Advanced to the next tier!", 1650, 6);
                SetPlayerScore(killerid, gPlayerStatus[killerid][e_LEVEL] + 1);
                ResetPlayerWeapons(killerid);
                GivePlayerWeapon(killerid, WEAPON_KNIFE, 1);
                GivePlayerWeapon(killerid, gWeaponList[gPlayerStatus[killerid][e_LEVEL]], 65535);
            }
        }
        else
        {
            ShowKillsTillNextLevel(killerid);
        }
    }
    return 1;
}

public OnPlayerTakeDamage(playerid, issuerid, Float:amount, WEAPON:weaponid, bodypart)
{
    new Float:health;
    GetPlayerHealth(playerid, health);

    // Take twice the damage as you normally would, to increase the pace in the game.
    new Float:multiplier = 2.0;

    // Make headshots do 50% more damage over the regular multiplier
    if(bodypart == BODYPART_HEAD)
    {
        multiplier = 3.0;
    }
    SetPlayerHealth(playerid, health - amount * multiplier);
}

public OnPlayerUpdate(playerid)
{
    if(gPlayerStatus[playerid][e_DEAD] == false)
    {
        // We want to avoid the player switching to his hands as a weapon
        // A player should only be able to use his knife and the weapon given to them.
        if(!GetPlayerWeapon(playerid))
        {
            if(gPlayerStatus[playerid][e_HOLDING_PRIMARY] == true)
            {
                SetPlayerArmedWeapon(playerid, WEAPON_KNIFE);
                gPlayerStatus[playerid][e_HOLDING_PRIMARY] = false;
            }
            else
            {
                SetPlayerArmedWeapon(playerid, gWeaponList[gPlayerStatus[playerid][e_LEVEL]]);
                gPlayerStatus[playerid][e_HOLDING_PRIMARY] = true;
            }
        }
        else
        {
            gPlayerStatus[playerid][e_HOLDING_PRIMARY] = !(GetPlayerWeapon(playerid) == WEAPON_KNIFE);
        }

    }
    else
    {
        SetPlayerCameraPos(playerid, -1251.1089, 2551.7546, 104.6863);
        SetPlayerCameraLookAt(playerid, -1302.1554, 2533.4226, 93.8427);
        new KEY:keys[3];
        GetPlayerKeys(playerid, keys[0], keys[1], keys[2]);
        if(keys[0] & KEY_SECONDARY_ATTACK && gGameInProgress == true)
        {
            TogglePlayerSpectating(playerid, false);
            SpawnPlayer(playerid);
            TextDrawHideForPlayer(playerid, gRespawn);
            gPlayerStatus[playerid][e_DEAD] = false;
        }
    }
    return 1;
}

public Restart()
{
    SendRconCommand("gmx");
}

EndRound()
{
    SendClientMessageToAll(0x008000FF, "The game has ended!");
    SendClientMessageToAll(0x008000FF, "A new round will start in 8 seconds.");
    gGameInProgress = false;

    // Print the top three best players.
    new highest[3] = {INVALID_PLAYER_ID, ...};
    for(new i = 0; i < MAX_PLAYERS; i++)
    {
        if (!IsPlayerConnected(i))
        {
            continue;
        }
        TogglePlayerSpectating(i, true);
        SetPlayerCameraPos(i, -1251.1089, 2551.7546, 104.6863);
        SetPlayerCameraLookAt(i, -1302.1554, 2533.4226, 93.8427);

        // Find the player with the highest score.
        if(GetPlayerScore(i) > GetPlayerScore(highest[0]))
        {
            highest[2] = highest[1];
            highest[1] = highest[0];
            highest[0] = i;
        }
        else if(GetPlayerScore(i) > GetPlayerScore(highest[1]))
        {
            highest[2] = highest[1];
            highest[1] = i;
        }
        else if(GetPlayerScore(i) > GetPlayerScore(highest[2]))
        {
            highest[2] = i;
        }
    }

    new string[144], pName[3][MAX_PLAYER_NAME + 1];
    GetPlayerName(highest[0], pName[0], MAX_PLAYER_NAME);
    GetPlayerName(highest[1], pName[1], MAX_PLAYER_NAME);
    GetPlayerName(highest[2], pName[2], MAX_PLAYER_NAME);
    format(string, sizeof string,
        "~r~The match ended!~n~~g~1. %02i - %s~n~~y~2. %02i - %s~n~~r~~h~3. %02i - %s", 
        GetPlayerScore(highest[0]),
        pName[0],
        GetPlayerScore(highest[1]),
        pName[1],
        GetPlayerScore(highest[2]),
        pName[2]);
    GameTextForAll(string, 7500, 1);
    SetTimer("Restart", 8000, false);
}

ShowKillsTillNextLevel(playerid)
{
    new str[128];
    format(str, sizeof str, "~r~%i~y~ kills till level up!", KILLS_PER_LEVEL - gPlayerStatus[playerid][e_KILLS_AT_LEVEL]);
    GameTextForPlayer(playerid, str, 1000, 4);
}
