// Simulated-server test gamemode for native hooking with players.
//
// Runs on tests/simserver/simserver.c, a fake SA-MP/open.mp host
// that connects scripted players and calls the publics in server
// order. Everything prints SIMTEST markers; check_log.py verifies
// them in order and fails if a marker from a cut chain shows up.
//
// Natives and forwards are declared by hand, like the integration
// gamemode, so there is no include dependency. String natives used
// here (strcmp, strlen, format) come from the reference string
// library the runner registers.

#pragma rational Float

// Float arithmetic is native calls bound to operators, the same
// declarations float.inc makes. Without them, z + 0.5 would be
// integer addition on the bit patterns.
native Float:operator+(Float:oper1, Float:oper2) = floatadd;
native Float:operator-(Float:oper1, Float:oper2) = floatsub;
native Float:operator*(Float:oper1, Float:oper2) = floatmul;
native Float:operator/(Float:oper1, Float:oper2) = floatdiv;

native printf(const format[], {Float,_}:...);
native SendClientMessage(playerid, color, const message[]);
native SendClientMessageToAll(color, const message[]);
native SetPlayerPos(playerid, Float:x, Float:y, Float:z);
native GetPlayerPos(playerid, &Float:x, &Float:y, &Float:z);
native SetPlayerHealth(playerid, Float:health);
native GivePlayerMoney(playerid, amount);
native GetPlayerMoney(playerid);
native GetPlayerName(playerid, name[], len);
native IsPlayerConnected(playerid);
native Kick(playerid);
native Ban(playerid);
native SetGameModeText(const string[]);
native SetTimer(const funcname[], interval, repeating);
native numargs();
native getarg(arg, index = 0);
native strcmp(const string1[], const string2[], bool:ignorecase = false, length = cellmax);
native strlen(const string[]);
native format(output[], len, const format[], {Float,_}:...);

forward OnGameModeInit();
forward OnGameModeExit();
forward OnPlayerConnect(playerid);
forward OnPlayerDisconnect(playerid, reason);
forward OnPlayerSpawn(playerid);
forward OnPlayerCommandText(playerid, const cmdtext[]);
forward OnPlayerText(playerid, const text[]);
forward OnSimTimer();

// ------------------------------------------------------------------
// hookfn printf with __args__: prefix every server print. Every
// printf below goes through this hook, so all markers also prove
// variadic forwarding with players connected.
// ------------------------------------------------------------------

hookfn printf(const format[], {Float,_}:...)
{
    return printf(format, __args__);
}

// ------------------------------------------------------------------
// hookfn on player natives: rewrite arguments on their way through.
// Inside each body, the native name is the previous owner.
// ------------------------------------------------------------------

// Every chat message to a player gains a prefix.
hookfn SendClientMessage(playerid, color, const message[])
{
    new prefixed[144];
    format(prefixed, sizeof(prefixed), "[Sim] %s", message);
    return SendClientMessage(playerid, color, prefixed);
}

// Teleports land 0.5 above the requested height, like a spawn
// safety offset. GetPlayerPos afterwards must show the offset.
hookfn SetPlayerPos(playerid, Float:x, Float:y, Float:z)
{
    printf("SIMTEST pos-hook playerid=%d z=%.2f -> %.2f", playerid, z, z + 0.5);
    return SetPlayerPos(playerid, x, y, z + 0.5);
}

// Money gains are taxed 10%: GivePlayerMoney(1000) credits 900.
hookfn GivePlayerMoney(playerid, amount)
{
    new taxed = amount - (amount / 10);
    printf("SIMTEST money-hook playerid=%d amount=%d taxed=%d",
           playerid, amount, taxed);
    return GivePlayerMoney(playerid, taxed);
}

// ------------------------------------------------------------------
// hookcb OnPlayerConnect: two links plus the public. The first
// link is an anti-cheat gate: a banned name is kicked and the chain
// is cut, so neither the second link nor the public ever runs for
// that player.
// ------------------------------------------------------------------

hookcb OnPlayerConnect(playerid)
{
    new name[32];
    GetPlayerName(playerid, name, sizeof(name));
    printf("SIMTEST connect-hook1 playerid=%d name=%s", playerid, name);
    if(strcmp(name, "CheaterBanido") == 0) {
        printf("SIMTEST connect-cut banned name=%s", name);
        Ban(playerid);
        return 0; // cut: next link and public never run
    }
    return OnPlayerConnect(playerid);
}

hook callback OnPlayerConnect(playerid)
{
    printf("SIMTEST connect-hook2 playerid=%d", playerid);
    return OnPlayerConnect(playerid);
}

public OnPlayerConnect(playerid)
{
    new name[32];
    GetPlayerName(playerid, name, sizeof(name));
    printf("SIMTEST connect-final playerid=%d name=%s", playerid, name);
    SendClientMessage(playerid, 0xFFFFFFFF, "Bem-vindo ao servidor simulado");
    GivePlayerMoney(playerid, 1000);
    return 1;
}

// ------------------------------------------------------------------
// hookcb OnPlayerCommandText: a logging link in front of the real
// command handler. Unknown commands return 0 from the public, the
// way a real server expects.
// ------------------------------------------------------------------

hookcb OnPlayerCommandText(playerid, const cmdtext[])
{
    printf("SIMTEST command-hook playerid=%d cmd=%s", playerid, cmdtext);
    return OnPlayerCommandText(playerid, cmdtext);
}

public OnPlayerCommandText(playerid, const cmdtext[])
{
    if(strcmp(cmdtext, "/pos") == 0) {
        new Float:x, Float:y, Float:z;
        GetPlayerPos(playerid, x, y, z);
        new text[96];
        format(text, sizeof(text), "Sua posicao: %.2f, %.2f, %.2f", x, y, z);
        SendClientMessage(playerid, 0xFFFFFFFF, text);
        printf("SIMTEST command-pos playerid=%d z=%.2f", playerid, z);
        return 1;
    }
    if(strcmp(cmdtext, "/dinheiro") == 0) {
        GivePlayerMoney(playerid, 500);
        new text[64];
        format(text, sizeof(text), "Saldo: %d", GetPlayerMoney(playerid));
        SendClientMessage(playerid, 0xFFFFFFFF, text);
        printf("SIMTEST command-money playerid=%d balance=%d",
               playerid, GetPlayerMoney(playerid));
        return 1;
    }
    if(strcmp(cmdtext, "/teleporte") == 0) {
        SetPlayerPos(playerid, 100.0, 200.0, 10.0);
        SendClientMessage(playerid, 0xFFFFFFFF, "Teleportado");
        return 1;
    }
    if(strcmp(cmdtext, "/curar") == 0) {
        SetPlayerHealth(playerid, 100.0);
        SendClientMessage(playerid, 0xFFFFFFFF, "Curado");
        printf("SIMTEST command-heal playerid=%d", playerid);
        return 1;
    }
    return 0;
}

// ------------------------------------------------------------------
// Remaining publics: plain, no hooks, to prove normal dispatch
// still works around the hooked callbacks.
// ------------------------------------------------------------------

public OnPlayerSpawn(playerid)
{
    printf("SIMTEST spawn playerid=%d", playerid);
    SetPlayerPos(playerid, 1958.0, -1714.0, 15.0);
    SendClientMessageToAll(0xFFFFFFFF, "Um jogador nasceu");
    return 1;
}

public OnPlayerText(playerid, const text[])
{
    printf("SIMTEST text playerid=%d text=%s", playerid, text);
    return 1;
}

public OnPlayerDisconnect(playerid, reason)
{
    printf("SIMTEST disconnect playerid=%d reason=%d", playerid, reason);
    return 1;
}

public OnSimTimer()
{
    printf("SIMTEST timer fired");
    SendClientMessageToAll(0xFFFFFFFF, "Timer do servidor simulado");
    return 1;
}

main()
{
    // Entry point the host calls before OnGameModeInit.
}

public OnGameModeInit()
{
    printf("SIMTEST gamemode-init");
    SetGameModeText("SimServer Hook Test");
    SetTimer("OnSimTimer", 3000, 0);
    return 1;
}

public OnGameModeExit()
{
    printf("SIMTEST gamemode-exit");
    return 1;
}
