#include <sourcemod>
#include <sdktools>
#include <cstrike>

#pragma semicolon 1
#pragma newdecls required

#define PLUGIN_VERSION "1.1.0"
#define HINT_SOUND "UI/hint.wav"
#define CS_PLAYER_STATE_PICKINGCLASS 3

ConVar gCvarEnabled = null;
ConVar gCvarTime = null;
ConVar gCvarRespawnDelay = null;
ConVar gCvarSoundSeconds = null;
ConVar gCvarSound = null;
ConVar gCvarRestartGame = null;

char gCountdownSound[PLATFORM_MAX_PATH];

Handle gWarmupTimer = null;

bool gIsCSS;
bool gLateLoad;
bool gConfigsExecuted;
bool gWarmupRunning;
bool gWarmupCompleted;
int gWarmupRemaining;

public Plugin myinfo =
{
	name = "Ayrton Warmup",
	author = "Ayrton09",
	description = "Simple warmup for CS:S and CS:GO.",
	version = PLUGIN_VERSION,
	url = "https://github.com/Ayrton09/ayrton-warmup"
};

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int errMax)
{
	EngineVersion engine = GetEngineVersion();
	if (engine != Engine_CSS && engine != Engine_CSGO)
	{
		strcopy(error, errMax, "Ayrton Warmup requires CS:S or CS:GO because it uses CS_RespawnPlayer.");
		return APLRes_Failure;
	}

	gIsCSS = (engine == Engine_CSS);
	gLateLoad = late;
	return APLRes_Success;
}

public void OnPluginStart()
{
	LoadTranslations("ayrton_warmup.phrases");

	CreateConVar("ayrton_warmup_version", PLUGIN_VERSION, "Ayrton Warmup version.", FCVAR_SPONLY | FCVAR_NOTIFY | FCVAR_DONTRECORD);
	gCvarEnabled = CreateConVar("ayrton_warmup_enable", "1", "Enables or disables automatic warmup at map start.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	gCvarTime = CreateConVar("ayrton_warmup_time", "40", "Warmup duration in seconds. 0 disables warmup.", _, true, 0.0, true, 3600.0);
	gCvarRespawnDelay = CreateConVar("ayrton_warmup_respawn_delay", "0.2", "Seconds before a dead player is respawned during warmup.", _, true, 0.1, true, 10.0);
	gCvarSoundSeconds = CreateConVar("ayrton_warmup_sound_seconds", "5", "The countdown message plays a sound during the last N seconds. 0 = never.", _, true, 0.0, true, 3600.0);
	gCvarSound = CreateConVar("ayrton_warmup_sound", "buttons/blip1.wav", "Countdown sound, relative to the sound/ folder (e.g. ayrton/beep.mp3). Empty = no sound. Applied on map change.");

	AutoExecConfig(true, "ayrton_warmup");

	gCvarRestartGame = FindConVar("mp_restartgame");

	gCvarEnabled.AddChangeHook(ConVarChanged_Warmup);
	gCvarTime.AddChangeHook(ConVarChanged_Warmup);

	AddCommandListener(Command_JoinClass, "joinclass");

	HookEventEx("round_start", Event_RoundStart, EventHookMode_PostNoCopy);
	HookEventEx("player_death", Event_PlayerDeath, EventHookMode_Post);
	HookEventEx("player_team", Event_PlayerTeam, EventHookMode_Post);
}

public void OnMapStart()
{
	gConfigsExecuted = false;
	gWarmupCompleted = false;
	StopWarmup(false);
}

public void OnMapEnd()
{
	gConfigsExecuted = false;
	StopWarmup(false);
}

public void OnConfigsExecuted()
{
	gConfigsExecuted = true;

	PrepareCountdownSound();

	if (gLateLoad)
	{
		// Loaded or reloaded mid-map: never restart a match that is already in progress.
		gLateLoad = false;
		gWarmupCompleted = true;
		return;
	}

	TryStartWarmup();
}

public void ConVarChanged_Warmup(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (!gConfigsExecuted)
	{
		return;
	}

	if (!gCvarEnabled.BoolValue || gCvarTime.IntValue <= 0)
	{
		StopWarmup(true);
		return;
	}

	if (gWarmupRunning && convar == gCvarTime)
	{
		StartWarmup(gCvarTime.IntValue);
		return;
	}

	TryStartWarmup();
}

public Action CS_OnTerminateRound(float &delay, CSRoundEndReason &reason)
{
	// Keep a single round alive for the whole warmup (no elimination, time or objective round ends).
	if (gWarmupRunning)
	{
		return Plugin_Handled;
	}

	return Plugin_Continue;
}

public void Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
	if (gWarmupRunning)
	{
		RespawnWarmupPlayers();
		AnnounceTime(gWarmupRemaining);
	}
}

public void Event_PlayerDeath(Event event, const char[] name, bool dontBroadcast)
{
	if (!gWarmupRunning)
	{
		return;
	}

	ScheduleRespawn(event.GetInt("userid"), gCvarRespawnDelay.FloatValue);
}

public void Event_PlayerTeam(Event event, const char[] name, bool dontBroadcast)
{
	if (!gWarmupRunning || event.GetBool("disconnect"))
	{
		return;
	}

	int team = event.GetInt("team");
	if (team != CS_TEAM_T && team != CS_TEAM_CT)
	{
		return;
	}

	// Covers bots and CS:GO, which never send joinclass.
	ScheduleRespawn(event.GetInt("userid"), 0.5);
}

public Action Command_JoinClass(int client, const char[] command, int argc)
{
	if (!gWarmupRunning || client <= 0 || client > MaxClients || !IsClientInGame(client))
	{
		return Plugin_Continue;
	}

	ScheduleRespawn(GetClientUserId(client), 0.3);
	return Plugin_Continue;
}

public Action Timer_WarmupTick(Handle timer)
{
	if (!gWarmupRunning)
	{
		gWarmupTimer = null;
		return Plugin_Stop;
	}

	gWarmupRemaining--;
	if (gWarmupRemaining <= 0)
	{
		gWarmupTimer = null;
		FinishWarmup();
		return Plugin_Stop;
	}

	AnnounceTime(gWarmupRemaining);
	return Plugin_Continue;
}

public Action Timer_RespawnClient(Handle timer, any userid)
{
	if (!gWarmupRunning)
	{
		return Plugin_Stop;
	}

	int client = GetClientOfUserId(userid);
	if (client > 0)
	{
		RespawnClientIfNeeded(client);
	}

	return Plugin_Stop;
}

void TryStartWarmup()
{
	if (!gConfigsExecuted || gWarmupRunning || gWarmupCompleted)
	{
		return;
	}

	if (!gCvarEnabled.BoolValue)
	{
		return;
	}

	int seconds = gCvarTime.IntValue;
	if (seconds <= 0)
	{
		return;
	}

	StartWarmup(seconds);
}

void StartWarmup(int seconds)
{
	StopWarmup(false);

	gWarmupRunning = true;
	gWarmupRemaining = seconds;

	RespawnWarmupPlayers();
	AnnounceTime(seconds);

	gWarmupTimer = CreateTimer(1.0, Timer_WarmupTick, _, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
}

void StopWarmup(bool announce)
{
	bool wasRunning = gWarmupRunning;

	if (gWarmupTimer != null)
	{
		delete gWarmupTimer;
		gWarmupTimer = null;
	}

	gWarmupRunning = false;
	gWarmupRemaining = 0;

	if (announce && wasRunning)
	{
		PrintHintTextToAll("%t\n%t", "Warmup Prefix", "Warmup Disabled");
		StopHintSound();
	}
}

void FinishWarmup()
{
	gWarmupRunning = false;
	gWarmupCompleted = true;
	gWarmupRemaining = 0;

	PrintHintTextToAll("%t\n%t", "Warmup Prefix", "Warmup Finished");
	StopHintSound();

	if (gCvarRestartGame == null)
	{
		LogError("mp_restartgame was not found; the match could not be restarted automatically.");
		return;
	}

	gCvarRestartGame.IntValue = 1;
}

void ScheduleRespawn(int userid, float delay)
{
	if (userid > 0)
	{
		CreateTimer(delay, Timer_RespawnClient, userid, TIMER_FLAG_NO_MAPCHANGE);
	}
}

void RespawnWarmupPlayers()
{
	for (int client = 1; client <= MaxClients; client++)
	{
		RespawnClientIfNeeded(client);
	}
}

void RespawnClientIfNeeded(int client)
{
	if (client <= 0 || client > MaxClients)
	{
		return;
	}

	if (!IsClientInGame(client) || IsPlayerAlive(client))
	{
		return;
	}

	int team = GetClientTeam(client);
	if (team != CS_TEAM_T && team != CS_TEAM_CT)
	{
		return;
	}

	// On CS:S a player who just switched teams is still choosing a class;
	// the joinclass listener respawns them once they pick one.
	if (gIsCSS && HasEntProp(client, Prop_Send, "m_iPlayerState")
		&& GetEntProp(client, Prop_Send, "m_iPlayerState") == CS_PLAYER_STATE_PICKINGCLASS)
	{
		return;
	}

	CS_RespawnPlayer(client);
}

void AnnounceTime(int seconds)
{
	if (seconds <= 0)
	{
		return;
	}

	// Each client gets the text in their own game language (see translations/ayrton_warmup.phrases.txt).
	PrintHintTextToAll("%t\n%t", "Warmup Prefix", seconds == 1 ? "Warmup Countdown Singular" : "Warmup Countdown", seconds);

	// The hint's own sound is always muted; only ayrton_warmup_sound is played.
	StopHintSound();

	if (gCountdownSound[0] != '\0' && seconds <= gCvarSoundSeconds.IntValue)
	{
		EmitSoundToAll(gCountdownSound);
	}
}

void PrepareCountdownSound()
{
	gCountdownSound[0] = '\0';

	char value[PLATFORM_MAX_PATH];
	gCvarSound.GetString(value, sizeof(value));
	TrimString(value);
	ReplaceString(value, sizeof(value), "\\", "/");

	// Accept both "ayrton/beep.mp3" and "sound/ayrton/beep.mp3".
	char sound[PLATFORM_MAX_PATH];
	strcopy(sound, sizeof(sound), value[StrContains(value, "sound/", false) == 0 ? 6 : 0]);

	if (sound[0] == '\0')
	{
		return;
	}

	char path[PLATFORM_MAX_PATH];
	FormatEx(path, sizeof(path), "sound/%s", sound);

	// Searches loose files and the game's VPKs, so stock sounds work too.
	if (!FileExists(path, true))
	{
		LogError("ayrton_warmup_sound: \"%s\" was not found; the countdown will be silent.", path);
		return;
	}

	// Only loose files need to be sent to clients; stock sounds are already in their game files.
	if (FileExists(path, false))
	{
		AddFileToDownloadsTable(path);
	}

	if (!PrecacheSound(sound, true))
	{
		LogError("ayrton_warmup_sound: \"%s\" could not be precached; the countdown will be silent.", path);
		return;
	}

	strcopy(gCountdownSound, sizeof(gCountdownSound), sound);
}

void StopHintSound()
{
	// CS:S plays a sound with every hint message.
	if (!gIsCSS)
	{
		return;
	}

	for (int client = 1; client <= MaxClients; client++)
	{
		if (IsClientInGame(client) && !IsFakeClient(client))
		{
			StopSound(client, SNDCHAN_STATIC, HINT_SOUND);
		}
	}
}
