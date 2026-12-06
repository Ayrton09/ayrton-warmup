# Changelog

## 1.1.0

- Blocked round ends during the warmup, so a wiped team, the round timer or the bomb no longer end the round.
- Respawned players who join a team during the warmup, including bots.
- Kept a Counter-Strike: Source player who switches teams dead until they pick a class.
- Stopped starting the warmup when the plugin is loaded or reloaded in the middle of a map, which used to restart a match in progress.
- Translated every message. Each player reads it in their game language: English, Spanish, Portuguese, Russian, German, French and Chinese (Simplified and Traditional).
- Added `ayrton_warmup_respawn_delay` (default `0.2`), with one respawn timer per death.
- Added `ayrton_warmup_sound` (default `buttons/blip1.wav`) and `ayrton_warmup_sound_seconds` (default `5`): the countdown plays that sound during the last seconds, and the hint HUD sound is muted.
- Used the singular "second" when one second is left.
- Logged an error when `mp_restartgame` is missing.

## 1.0.0

- First version: warmup at map start with a hint countdown, respawn during the warmup and `mp_restartgame` at the end.
