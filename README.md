# Ayrton Warmup

[![Release](https://img.shields.io/github/v/release/Ayrton09/ayrton-warmup?label=release&color=blue)](https://github.com/Ayrton09/ayrton-warmup/releases/latest)
[![Compile](https://github.com/Ayrton09/ayrton-warmup/actions/workflows/compile.yml/badge.svg)](https://github.com/Ayrton09/ayrton-warmup/actions/workflows/compile.yml)
![SourceMod](https://img.shields.io/badge/SourceMod-1.12%2B-orange)
![Game](https://img.shields.io/badge/game-CS%3AS%20%7C%20CS%3AGO-orange)
[![License](https://img.shields.io/badge/license-GPLv3-blue)](LICENSE)

A simple warmup for Counter-Strike: Source and CS:GO servers. When a map starts, players get a countdown with free respawns, and when it reaches zero the match restarts clean.

**[Download the latest release](https://github.com/Ayrton09/ayrton-warmup/releases/latest)** · [Installation](#installation) · [ConVars](#convars) · [Countdown sound](#countdown-sound) · [Translations](#translations)

---

## Features

- Warmup at the start of every map, with a countdown on the hint HUD every second.
- Instant respawn: players who die during the warmup come back after `ayrton_warmup_respawn_delay` seconds.
- Players who join during the warmup spawn right away, bots included.
- The round never ends during the warmup: a wiped team, the round timer, the bomb or the hostages do not interrupt it.
- When the countdown ends, the match restarts with `mp_restartgame 1`, resetting scores and money.
- Countdown sound during the last seconds, with any sound you want or none at all.
- Every player reads the messages in their own game language: English, Spanish, Portuguese, Russian, German, French and Chinese (Simplified and Traditional).
- Safe to load or reload mid-match: it never restarts a match that is already in progress.

## Requirements

- SourceMod 1.12 or newer.
- Counter-Strike: Source or CS:GO, with the `cstrike` extension that comes with SourceMod.

## Installation

1. Download `ayrton_warmup-X.Y.Z.zip` from the [latest release](https://github.com/Ayrton09/ayrton-warmup/releases/latest).
2. Extract it into the game folder (for Counter-Strike: Source, `cstrike/`).
3. Restart the server or change the map.

Installed files:

```text
addons/sourcemod/plugins/ayrton_warmup.smx
addons/sourcemod/scripting/ayrton_warmup.sp
addons/sourcemod/translations/ayrton_warmup.phrases.txt
```

The translation file is required: without it the plugin does not load.

## ConVars

| ConVar | Default | Description |
| --- | --- | --- |
| `ayrton_warmup_enable` | `1` | `1` runs the warmup at the start of every map, `0` disables it. |
| `ayrton_warmup_time` | `40` | Warmup length in seconds, from `0` to `3600`. `0` disables the warmup. |
| `ayrton_warmup_respawn_delay` | `0.2` | Seconds before a dead player respawns during the warmup, from `0.1` to `10`. |
| `ayrton_warmup_sound_seconds` | `5` | The countdown plays a sound during the last N seconds. `0` never plays it. |
| `ayrton_warmup_sound` | `buttons/blip1.wav` | Countdown sound, relative to the `sound/` folder. Empty plays no sound. |
| `ayrton_warmup_version` | | Plugin version, read only. |

ConVars are written to `cfg/sourcemod/ayrton_warmup.cfg` on first run. A server that already has that file keeps it as it is: add new ConVars to it by hand, or delete it so it is generated again.

When they take effect:

- Setting `ayrton_warmup_enable 0` during the warmup stops it and tells the players.
- Changing `ayrton_warmup_time` during the warmup restarts the countdown with the new length.
- Once the warmup of a map is over, changing these two does not start it again; the next warmup runs on the next map.
- `ayrton_warmup_sound` is applied on the next map change.
- `ayrton_warmup_respawn_delay` and `ayrton_warmup_sound_seconds` apply right away.

## Countdown sound

The default sound, `buttons/blip1.wav`, ships with the game, so players download nothing. To use your own:

```text
ayrton_warmup_sound "ayrton/beep.mp3"
```

- Put the file under the game's `sound/` folder, in this example `cstrike/sound/ayrton/beep.mp3`. The value may also start with `sound/`.
- The plugin adds the file to the download table. Players receive it from `sv_downloadurl` when a FastDL host is set (upload the same file, or its `.bz2` copy, there), or from the server itself while `sv_allowdownload` is on.
- If the file does not exist, the countdown is silent and the SourceMod error log says why.
- Leave the value empty for a silent countdown.

The hint HUD has its own sound in Counter-Strike: Source. The plugin always mutes it, so only `ayrton_warmup_sound` is heard.

## Translations

Messages live in `addons/sourcemod/translations/ayrton_warmup.phrases.txt` and can be edited freely, the `[Warmup]` prefix included.

| Code | Language |
| --- | --- |
| `en` | English |
| `es` | Spanish |
| `pt` | Portuguese (Brazil) |
| `ru` | Russian |
| `de` | German |
| `fr` | French |
| `chi` | Chinese (Simplified) |
| `zho` | Chinese (Traditional) |

Each player gets the language their game is set to. When that language is missing, SourceMod uses the server language (`ServerLang` in `configs/core.cfg`), then English. To add a language, add a line with its code from `configs/languages.cfg` to every phrase. Reload the file with `sm_reload_translations`.

The hint HUD fits about 250 bytes, so keep each message short, especially in languages that use more bytes per character.

## How it works

- The warmup starts once the map's configs are executed. Loading or reloading the plugin in the middle of a map does not start one.
- Round ends are blocked with `CS_OnTerminateRound` while the warmup runs.
- In Counter-Strike: Source, a player who switches teams respawns after picking a class.
- Team scores can go up during the warmup when a whole team dies at once; the restart at the end sets them back to zero.

## Building

```text
spcomp -i <sourcemod>/addons/sourcemod/scripting/include addons/sourcemod/scripting/ayrton_warmup.sp
```

Every push is compiled by GitHub Actions against the latest SourceMod 1.12 build with warnings treated as errors.

## License

Released under the GNU General Public License v3.0 or later. See [LICENSE](LICENSE).
