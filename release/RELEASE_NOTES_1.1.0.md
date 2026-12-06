# Ayrton Warmup 1.1.0

Warmup for Counter-Strike: Source and CS:GO servers: countdown, instant respawn and a clean match restart.

## Install

Extract `ayrton_warmup-1.1.0.zip` into the game folder (`cstrike/` or `csgo/`) and restart the server or change the map. The translation file is required.

## Included Files

```text
addons/sourcemod/plugins/ayrton_warmup.smx
addons/sourcemod/scripting/ayrton_warmup.sp
addons/sourcemod/translations/ayrton_warmup.phrases.txt
```

## Changes

- Round ends are blocked during the warmup: a wiped team, the round timer or the bomb no longer end the round.
- Players and bots who join a team during the warmup respawn.
- A Counter-Strike: Source player who switches teams respawns after picking a class.
- Loading or reloading the plugin in the middle of a map no longer restarts the match.
- Every message is translated, and each player reads it in their game language: English, Spanish, Portuguese, Russian, German, French and Chinese (Simplified and Traditional).
- New `ayrton_warmup_respawn_delay` (default `0.2`).
- New `ayrton_warmup_sound` (default `buttons/blip1.wav`) and `ayrton_warmup_sound_seconds` (default `5`): the countdown plays that sound during the last seconds, and the hint HUD sound is muted.

## Notes

- Built against SourceMod 1.12.0-git7264.
- If the server already has `cfg/sourcemod/ayrton_warmup.cfg`, add the new ConVars to it by hand or delete it so it is generated again.
