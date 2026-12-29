/*  simserver: a tiny fake SA-MP/open.mp server that runs a compiled
 *  gamemode (.amx) on the reference AMX virtual machine and plays
 *  scripted fake players against it.
 *
 *  Why this exists: the integration test proves native hooking on a
 *  real open.mp server, but with no players connected, because CI
 *  has no game client. This runner fills that gap. It registers
 *  fake versions of the player natives a real gamemode uses (with
 *  per-player state kept in memory), then connects scripted players
 *  and calls the gamemode publics in the same order a real server
 *  would: OnGameModeInit, OnPlayerConnect, OnPlayerSpawn,
 *  OnPlayerCommandText, OnPlayerText, OnPlayerDisconnect, plus
 *  timers on a simulated clock.
 *
 *  Everything is logged with a simulated timestamp: every callback
 *  dispatched, every native called with its arguments, and every
 *  message sent to a player. check_log.py then verifies markers in
 *  order, so the proof is automatic instead of eyeballing.
 *
 *  This is a test harness, not a server: no networking, no sync,
 *  no anti-cheat. Natives only do what the test gamemode needs,
 *  but they keep honest state (position, health, money) so hooks
 *  that rewrite arguments are visible in the log.
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../../source/amx/amx.h"
#include "../../source/amx/amxaux.h"

/* The reference string library's strformat() calls amx_printstring
 * from the console library, which this host does not link (its
 * printf is the fake server one below). The test gamemode never
 * calls strformat, so a stub satisfies the linker honestly. The
 * info struct stays opaque here; only the symbol matters. */
struct tagFMTINFO;
int amx_printstring(AMX *amx, cell *cstr, struct tagFMTINFO *info)
{
  (void)amx; (void)cstr; (void)info;
  return 0;
}

/* ------------------------------------------------------------------ */
/* Simulated clock and log                                            */
/* ------------------------------------------------------------------ */

/* Milliseconds since the fake server "started". Only moves when the
 * scenario advances it (timers), so logs are deterministic. */
static long sim_now_ms = 0;

static void log_line(const char *kind, const char *text)
{
  printf("[%02ld:%02ld.%03ld] %-8s %s\n",
         sim_now_ms / 60000, (sim_now_ms / 1000) % 60,
         sim_now_ms % 1000, kind, text);
  fflush(stdout);
}

/* ------------------------------------------------------------------ */
/* Fake player state                                                  */
/* ------------------------------------------------------------------ */

#define MAX_PLAYERS 8
#define MAX_TIMERS  16

typedef struct {
  int connected;
  int spawned;
  int kicked;
  int banned;
  char name[32];
  float x, y, z;
  float health;
  int money;
} Player;

static Player players[MAX_PLAYERS];

typedef struct {
  int active;
  int repeating;
  long interval_ms;
  long due_ms;
  char funcname[64];
} Timer;

static Timer timers[MAX_TIMERS];
static int next_timer_id = 1;

static int valid_player(cell playerid)
{
  return playerid >= 0 && playerid < MAX_PLAYERS
      && players[playerid].connected;
}

/* Read a Pawn string argument into a C buffer. */
static void get_string(AMX *amx, cell param, char *dest, size_t size)
{
  cell *addr = NULL;
  dest[0] = '\0';
  if(amx_GetAddr(amx, param, &addr) == AMX_ERR_NONE && addr != NULL)
    amx_GetString(dest, addr, 0, size);
}

/* Write a C string into a Pawn array argument. */
static void set_string(AMX *amx, cell param, const char *src, cell maxlen)
{
  cell *addr = NULL;
  if(amx_GetAddr(amx, param, &addr) != AMX_ERR_NONE || addr == NULL)
    return;
  if(maxlen <= 0)
    return;
  amx_SetString(addr, src, 0, 0, (size_t)maxlen);
}

/* ------------------------------------------------------------------ */
/* printf: real formatting to the console, SA-MP style. Supports     */
/* %d %i %u %x %X %c %s %f with optional width/precision, and %%.     */
/* Float arguments arrive as cell bit patterns, exactly like a real  */
/* server receives them.                                              */
/* ------------------------------------------------------------------ */

static cell deref_arg(AMX *amx, cell param)
{
  cell *addr = NULL;
  if(amx_GetAddr(amx, param, &addr) == AMX_ERR_NONE && addr != NULL)
    return *addr;
  return param;
}

/* Shared formatter behind printf and format(). first_arg is the
 * params[] index of the first variadic argument. */
static void format_into(AMX *amx, const cell *params, int first_arg,
                        const char *format, char *out, size_t out_size)
{
  size_t used = 0;
  int argc = (int)(params[0] / sizeof(cell));
  int argi = first_arg;

  for(const char *p = format; *p != '\0' && used + 1 < out_size; p++) {
    char spec[16];
    size_t si = 0;
    char piece[256];

    if(*p != '%') {
      out[used++] = *p;
      continue;
    }
    spec[si++] = *p++;
    while(*p != '\0' && strchr("-+ 0123456789.", *p) != NULL
          && si + 2 < sizeof(spec))
      spec[si++] = *p++;
    if(*p == '\0')
      break;
    spec[si++] = *p;
    spec[si] = '\0';

    piece[0] = '\0';
    /* Variadic arguments reach a native by reference: params[]
     * holds the AMX address of each extra, not the value itself.
     * Strings are the exception that proves it: their address is
     * exactly what get_string wants. Scalars must be dereferenced. */
    switch(*p) {
      case '%':
        snprintf(piece, sizeof(piece), "%%");
        break;
      case 'd': case 'i':
        snprintf(piece, sizeof(piece), spec,
                 argi <= argc ? (int)deref_arg(amx, params[argi++]) : 0);
        break;
      case 'u': case 'x': case 'X':
        snprintf(piece, sizeof(piece), spec,
                 argi <= argc ? (unsigned)deref_arg(amx, params[argi++]) : 0u);
        break;
      case 'c':
        snprintf(piece, sizeof(piece), spec,
                 argi <= argc ? (int)deref_arg(amx, params[argi++]) : '?');
        break;
      case 'f': {
        cell bits = argi <= argc ? deref_arg(amx, params[argi++]) : 0;
        snprintf(piece, sizeof(piece), spec, (double)amx_ctof(bits));
        break;
      }
      case 's': {
        char text[512];
        text[0] = '\0';
        if(argi <= argc)
          get_string(amx, params[argi++], text, sizeof(text));
        snprintf(piece, sizeof(piece), spec, text);
        break;
      }
      default:
        snprintf(piece, sizeof(piece), "%s", spec);
        break;
    }
    {
      size_t len = strlen(piece);
      if(used + len >= out_size)
        len = out_size - used - 1;
      memcpy(out + used, piece, len);
      used += len;
    }
  }
  out[used] = '\0';
}

static cell AMX_NATIVE_CALL n_printf(AMX *amx, const cell *params)
{
  char format[512];
  char out[1024];
  get_string(amx, params[1], format, sizeof(format));
  format_into(amx, params, 2, format, out, sizeof(out));
  log_line("printf", out);
  return 1;
}

/* format(output[], len, const format[], ...): the reference string
 * library has no format(), a real server provides it, so the fake
 * host does too, reusing the printf formatter. */
static cell AMX_NATIVE_CALL n_format(AMX *amx, const cell *params)
{
  char format[512];
  char out[1024];
  get_string(amx, params[3], format, sizeof(format));
  format_into(amx, params, 4, format, out, sizeof(out));
  set_string(amx, params[1], out, params[2]);
  return (cell)strlen(out);
}

/* ------------------------------------------------------------------ */
/* Player natives: honest in-memory state, every call logged.         */
/* ------------------------------------------------------------------ */

static cell AMX_NATIVE_CALL n_SendClientMessage(AMX *amx, const cell *params)
{
  char message[512];
  char line[640];
  get_string(amx, params[3], message, sizeof(message));
  snprintf(line, sizeof(line), "SendClientMessage(playerid=%d, color=0x%08X, \"%s\")",
           (int)params[1], (unsigned)params[2], message);
  log_line("native", line);
  if(!valid_player(params[1]))
    return 0;
  snprintf(line, sizeof(line), "-> [%d %s] %s",
           (int)params[1], players[params[1]].name, message);
  log_line("chat", line);
  return 1;
}

static cell AMX_NATIVE_CALL n_SendClientMessageToAll(AMX *amx, const cell *params)
{
  char message[512];
  char line[640];
  get_string(amx, params[2], message, sizeof(message));
  snprintf(line, sizeof(line), "SendClientMessageToAll(color=0x%08X, \"%s\")",
           (unsigned)params[1], message);
  log_line("native", line);
  for(int i = 0; i < MAX_PLAYERS; i++) {
    if(!players[i].connected)
      continue;
    snprintf(line, sizeof(line), "-> [%d %s] %s", i, players[i].name, message);
    log_line("chat", line);
  }
  return 1;
}

static cell AMX_NATIVE_CALL n_SetPlayerPos(AMX *amx, const cell *params)
{
  char line[256];
  (void)amx;
  snprintf(line, sizeof(line), "SetPlayerPos(playerid=%d, x=%.2f, y=%.2f, z=%.2f)",
           (int)params[1], (double)amx_ctof(params[2]),
           (double)amx_ctof(params[3]), (double)amx_ctof(params[4]));
  log_line("native", line);
  if(!valid_player(params[1]))
    return 0;
  players[params[1]].x = amx_ctof(params[2]);
  players[params[1]].y = amx_ctof(params[3]);
  players[params[1]].z = amx_ctof(params[4]);
  return 1;
}

static cell AMX_NATIVE_CALL n_GetPlayerPos(AMX *amx, const cell *params)
{
  cell *addr = NULL;
  char line[256];
  if(!valid_player(params[1]))
    return 0;
  /* amx_ftoc reads a whole cell from its argument, so go through
   * a cell-sized temporary: float on 32-bit cells, double on 64. */
  {
    double vx = players[params[1]].x;
    double vy = players[params[1]].y;
    double vz = players[params[1]].z;
    float fx = (float)vx, fy = (float)vy, fz = (float)vz;
    if(amx_GetAddr(amx, params[2], &addr) == AMX_ERR_NONE && addr != NULL)
      *addr = PAWN_CELL_SIZE == 64 ? amx_ftoc(vx) : amx_ftoc(fx);
    if(amx_GetAddr(amx, params[3], &addr) == AMX_ERR_NONE && addr != NULL)
      *addr = PAWN_CELL_SIZE == 64 ? amx_ftoc(vy) : amx_ftoc(fy);
    if(amx_GetAddr(amx, params[4], &addr) == AMX_ERR_NONE && addr != NULL)
      *addr = PAWN_CELL_SIZE == 64 ? amx_ftoc(vz) : amx_ftoc(fz);
  }
  snprintf(line, sizeof(line), "GetPlayerPos(playerid=%d) -> (%.2f, %.2f, %.2f)",
           (int)params[1], (double)players[params[1]].x,
           (double)players[params[1]].y, (double)players[params[1]].z);
  log_line("native", line);
  return 1;
}

static cell AMX_NATIVE_CALL n_SetPlayerHealth(AMX *amx, const cell *params)
{
  char line[256];
  (void)amx;
  snprintf(line, sizeof(line), "SetPlayerHealth(playerid=%d, health=%.1f)",
           (int)params[1], (double)amx_ctof(params[2]));
  log_line("native", line);
  if(!valid_player(params[1]))
    return 0;
  players[params[1]].health = amx_ctof(params[2]);
  return 1;
}

static cell AMX_NATIVE_CALL n_GivePlayerMoney(AMX *amx, const cell *params)
{
  char line[256];
  (void)amx;
  snprintf(line, sizeof(line), "GivePlayerMoney(playerid=%d, amount=%d)",
           (int)params[1], (int)params[2]);
  log_line("native", line);
  if(!valid_player(params[1]))
    return 0;
  players[params[1]].money += (int)params[2];
  snprintf(line, sizeof(line), "player %d (%s) money is now %d",
           (int)params[1], players[params[1]].name, players[params[1]].money);
  log_line("state", line);
  return 1;
}

static cell AMX_NATIVE_CALL n_GetPlayerMoney(AMX *amx, const cell *params)
{
  (void)amx;
  if(!valid_player(params[1]))
    return 0;
  return players[params[1]].money;
}

static cell AMX_NATIVE_CALL n_GetPlayerName(AMX *amx, const cell *params)
{
  if(params[1] < 0 || params[1] >= MAX_PLAYERS)
    return 0;
  set_string(amx, params[2], players[params[1]].name, params[3]);
  return (cell)strlen(players[params[1]].name);
}

static cell AMX_NATIVE_CALL n_IsPlayerConnected(AMX *amx, const cell *params)
{
  (void)amx;
  return valid_player(params[1]) ? 1 : 0;
}

static cell AMX_NATIVE_CALL n_Kick(AMX *amx, const cell *params)
{
  char line[256];
  (void)amx;
  snprintf(line, sizeof(line), "Kick(playerid=%d)", (int)params[1]);
  log_line("native", line);
  if(valid_player(params[1]))
    players[params[1]].kicked = 1;
  return 1;
}

static cell AMX_NATIVE_CALL n_Ban(AMX *amx, const cell *params)
{
  char line[256];
  (void)amx;
  snprintf(line, sizeof(line), "Ban(playerid=%d)", (int)params[1]);
  log_line("native", line);
  if(valid_player(params[1])) {
    players[params[1]].banned = 1;
    players[params[1]].kicked = 1;
  }
  return 1;
}

static cell AMX_NATIVE_CALL n_SetGameModeText(AMX *amx, const cell *params)
{
  char text[256];
  char line[384];
  get_string(amx, params[1], text, sizeof(text));
  snprintf(line, sizeof(line), "SetGameModeText(\"%s\")", text);
  log_line("native", line);
  return 1;
}

/* Timers run on the simulated clock: the scenario advances time and
 * due timers fire in due order, like a real server tick would. */
static cell AMX_NATIVE_CALL n_SetTimer(AMX *amx, const cell *params)
{
  char funcname[64];
  char line[192];
  get_string(amx, params[1], funcname, sizeof(funcname));
  for(int i = 0; i < MAX_TIMERS; i++) {
    if(timers[i].active)
      continue;
    timers[i].active = 1;
    timers[i].repeating = params[3] != 0;
    timers[i].interval_ms = (long)params[2];
    timers[i].due_ms = sim_now_ms + (long)params[2];
    snprintf(timers[i].funcname, sizeof(timers[i].funcname), "%s", funcname);
    snprintf(line, sizeof(line), "SetTimer(\"%s\", %d, %d) -> id %d",
             funcname, (int)params[2], (int)params[3], next_timer_id);
    log_line("native", line);
    return next_timer_id++;
  }
  log_line("native", "SetTimer failed: no free timer slot");
  return 0;
}

static const AMX_NATIVE_INFO sim_Natives[] = {
  { "printf",               n_printf },
  { "format",               n_format },
  { "SendClientMessage",    n_SendClientMessage },
  { "SendClientMessageToAll", n_SendClientMessageToAll },
  { "SetPlayerPos",         n_SetPlayerPos },
  { "GetPlayerPos",         n_GetPlayerPos },
  { "SetPlayerHealth",      n_SetPlayerHealth },
  { "GivePlayerMoney",      n_GivePlayerMoney },
  { "GetPlayerMoney",       n_GetPlayerMoney },
  { "GetPlayerName",        n_GetPlayerName },
  { "IsPlayerConnected",    n_IsPlayerConnected },
  { "Kick",                 n_Kick },
  { "Ban",                  n_Ban },
  { "SetGameModeText",      n_SetGameModeText },
  { "SetTimer",             n_SetTimer },
  { NULL, NULL }
};

/* ------------------------------------------------------------------ */
/* Callback dispatch: call a public by name, pushing arguments in    */
/* reverse order the way the AMX stack expects. String arguments go  */
/* through amx_PushString and are released after the call.            */
/* ------------------------------------------------------------------ */

typedef struct {
  int is_string;
  cell value;
  const char *text;
} Arg;

#define ARG_INT(v)  { 0, (cell)(v), NULL }
#define ARG_STR(s)  { 1, 0, (s) }

static AMX *g_amx = NULL;

static cell call_public(const char *name, const Arg *args, int argc,
                        const char *description)
{
  int index = -1;
  cell ret = 0;
  cell heap_mark = 0;
  int err;
  char line[512];

  snprintf(line, sizeof(line), "calling %s", description);
  log_line("callback", line);

  err = amx_FindPublic(g_amx, name, &index);
  if(err != AMX_ERR_NONE) {
    snprintf(line, sizeof(line), "%s not found in gamemode, skipped", name);
    log_line("callback", line);
    return 0;
  }

  /* Push right to left. Strings are allotted on the AMX heap; the
   * first allotment marks where to release back to afterwards. */
  for(int i = argc - 1; i >= 0; i--) {
    if(args[i].is_string) {
      cell amx_addr = 0;
      err = amx_PushString(g_amx, &amx_addr, NULL, args[i].text, 0, 0);
      if(err == AMX_ERR_NONE && heap_mark == 0)
        heap_mark = amx_addr;
    } else {
      err = amx_Push(g_amx, args[i].value);
    }
    if(err != AMX_ERR_NONE) {
      snprintf(line, sizeof(line), "pushing argument for %s failed: %s",
               name, aux_StrError(err));
      log_line("error", line);
      return 0;
    }
  }

  err = amx_Exec(g_amx, &ret, index);
  if(heap_mark != 0)
    amx_Release(g_amx, heap_mark);
  if(err != AMX_ERR_NONE) {
    snprintf(line, sizeof(line), "%s raised run time error %d: %s",
             name, err, aux_StrError(err));
    log_line("error", line);
    return 0;
  }
  snprintf(line, sizeof(line), "%s returned %d", name, (int)ret);
  log_line("callback", line);
  return ret;
}

/* Advance the simulated clock, firing due timers in due order. */
static void advance_time(long ms)
{
  long target = sim_now_ms + ms;
  for(;;) {
    int due = -1;
    for(int i = 0; i < MAX_TIMERS; i++) {
      if(!timers[i].active || timers[i].due_ms > target)
        continue;
      if(due < 0 || timers[i].due_ms < timers[due].due_ms)
        due = i;
    }
    if(due < 0)
      break;
    sim_now_ms = timers[due].due_ms;
    {
      char description[128];
      snprintf(description, sizeof(description), "%s() [timer]",
               timers[due].funcname);
      if(timers[due].repeating)
        timers[due].due_ms += timers[due].interval_ms;
      else
        timers[due].active = 0;
      call_public(timers[due].funcname, NULL, 0, description);
    }
  }
  sim_now_ms = target;
}

/* ------------------------------------------------------------------ */
/* Scripted players                                                   */
/* ------------------------------------------------------------------ */

static void connect_player(int playerid, const char *name)
{
  char description[128];
  Arg args[] = { ARG_INT(playerid) };

  memset(&players[playerid], 0, sizeof(players[playerid]));
  players[playerid].connected = 1;
  players[playerid].health = 100.0f;
  snprintf(players[playerid].name, sizeof(players[playerid].name),
           "%s", name);

  snprintf(description, sizeof(description),
           "OnPlayerConnect(playerid=%d) [%s connecting]", playerid, name);
  call_public("OnPlayerConnect", args, 1, description);

  /* A real server kicks after the callback returns if Kick/Ban was
   * called inside it; the disconnect callback still fires. */
  if(players[playerid].kicked) {
    char line[192];
    snprintf(line, sizeof(line), "player %d (%s) was %s during connect",
             playerid, name, players[playerid].banned ? "banned" : "kicked");
    log_line("server", line);
    {
      Arg dargs[] = { ARG_INT(playerid), ARG_INT(2) }; /* reason: kicked */
      snprintf(description, sizeof(description),
               "OnPlayerDisconnect(playerid=%d, reason=2) [%s]",
               playerid, name);
      call_public("OnPlayerDisconnect", dargs, 2, description);
    }
    players[playerid].connected = 0;
  }
}

static void spawn_player(int playerid)
{
  char description[128];
  Arg args[] = { ARG_INT(playerid) };
  if(!players[playerid].connected)
    return;
  players[playerid].spawned = 1;
  snprintf(description, sizeof(description),
           "OnPlayerSpawn(playerid=%d) [%s]", playerid,
           players[playerid].name);
  call_public("OnPlayerSpawn", args, 1, description);
}

static void player_command(int playerid, const char *command)
{
  char description[256];
  Arg args[] = { ARG_INT(playerid), ARG_STR(command) };
  if(!players[playerid].connected)
    return;
  snprintf(description, sizeof(description),
           "OnPlayerCommandText(playerid=%d, \"%s\") [%s]",
           playerid, command, players[playerid].name);
  if(call_public("OnPlayerCommandText", args, 2, description) == 0)
    log_line("server", "command not handled by gamemode (returned 0)");
}

static void player_text(int playerid, const char *text)
{
  char description[256];
  Arg args[] = { ARG_INT(playerid), ARG_STR(text) };
  if(!players[playerid].connected)
    return;
  snprintf(description, sizeof(description),
           "OnPlayerText(playerid=%d, \"%s\") [%s]",
           playerid, text, players[playerid].name);
  call_public("OnPlayerText", args, 2, description);
}

static void disconnect_player(int playerid, int reason)
{
  char description[160];
  Arg args[] = { ARG_INT(playerid), ARG_INT(reason) };
  if(!players[playerid].connected)
    return;
  snprintf(description, sizeof(description),
           "OnPlayerDisconnect(playerid=%d, reason=%d) [%s]",
           playerid, reason, players[playerid].name);
  call_public("OnPlayerDisconnect", args, 2, description);
  players[playerid].connected = 0;
}

static void dump_players(void)
{
  for(int i = 0; i < MAX_PLAYERS; i++) {
    char line[256];
    if(players[i].name[0] == '\0')
      continue;
    snprintf(line, sizeof(line),
             "player %d %-12s connected=%d spawned=%d kicked=%d banned=%d "
             "pos=(%.2f, %.2f, %.2f) health=%.1f money=%d",
             i, players[i].name, players[i].connected, players[i].spawned,
             players[i].kicked, players[i].banned,
             (double)players[i].x, (double)players[i].y,
             (double)players[i].z, (double)players[i].health,
             players[i].money);
    log_line("state", line);
  }
}

/* ------------------------------------------------------------------ */
/* main: load the gamemode, register natives, play the scenario.     */
/* ------------------------------------------------------------------ */

int main(int argc, char *argv[])
{
  extern AMX_NATIVE_INFO core_Natives[];
  extern AMX_NATIVE_INFO string_Natives[];
  extern AMX_NATIVE_INFO float_Natives[];
  AMX amx;
  cell ret = 0;
  int err;
  char line[256];

  if(argc != 2) {
    printf("Usage: %s <gamemode.amx>\n", argv[0]);
    return 1;
  }

  memset(players, 0, sizeof(players));
  memset(timers, 0, sizeof(timers));
  g_amx = &amx;

  log_line("server", "simserver starting (fake SA-MP/open.mp host, reference AMX VM)");
  snprintf(line, sizeof(line), "loading gamemode %s", argv[1]);
  log_line("server", line);

  err = aux_LoadProgram(&amx, argv[1], NULL);
  if(err != AMX_ERR_NONE) {
    snprintf(line, sizeof(line), "loading failed: %s", aux_StrError(err));
    log_line("error", line);
    return 1;
  }

  amx_Register(&amx, core_Natives, -1);
  amx_Register(&amx, string_Natives, -1);
  /* Float arithmetic in Pawn is native calls (floatadd and
   * friends); a real server registers them, so does this host. */
  amx_Register(&amx, float_Natives, -1);
  err = amx_Register(&amx, sim_Natives, -1);
  if(err != AMX_ERR_NONE) {
    snprintf(line, sizeof(line), "registering natives failed: %s",
             aux_StrError(err));
    log_line("error", line);
    return 1;
  }
  log_line("server", "natives registered: core, string, float, fake player/server set");

  /* Gamemode entry point, then init, like a real server. */
  err = amx_Exec(&amx, &ret, AMX_EXEC_MAIN);
  if(err != AMX_ERR_NONE) {
    snprintf(line, sizeof(line), "main() raised run time error %d: %s",
             err, aux_StrError(err));
    log_line("error", line);
    return 1;
  }
  log_line("server", "main() returned, dispatching OnGameModeInit");
  call_public("OnGameModeInit", NULL, 0, "OnGameModeInit()");

  /* --- Scenario ------------------------------------------------- */
  log_line("server", "--- scenario: three scripted players ---");

  /* Player 0: normal player, spawns, chats, uses commands. */
  advance_time(1000);
  connect_player(0, "DeviceBlack");
  spawn_player(0);
  advance_time(500);
  player_text(0, "e ai, servidor simulado");
  player_command(0, "/pos");
  player_command(0, "/dinheiro");
  player_command(0, "/curar");

  /* Player 1: banned name; the hookcb chain must cut before the
   * gamemode public ever sees the connect. */
  advance_time(1000);
  connect_player(1, "CheaterBanido");

  /* Player 2: normal player who teleports and earns money, proving
   * the native hooks rewrite arguments for every player. */
  advance_time(1000);
  connect_player(2, "Mikael");
  spawn_player(2);
  player_command(2, "/teleporte");
  player_command(2, "/dinheiro");
  player_text(2, "funcionou o hook?");

  /* Timers the gamemode set fire on the simulated clock. */
  advance_time(5000);

  /* Everyone leaves; gamemode exits cleanly. */
  disconnect_player(0, 1);
  disconnect_player(2, 1);
  call_public("OnGameModeExit", NULL, 0, "OnGameModeExit()");

  log_line("server", "--- final player state ---");
  dump_players();
  log_line("server", "simserver done");

  aux_FreeProgram(&amx);
  return 0;
}
