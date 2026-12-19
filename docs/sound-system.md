# Sound System (v1)

Every sound in the game is a named **slot** in one config file. The code that plays them is done. Filling the slots with good audio is the remaining job.

## Files

| File | Studio location | Type |
| --- | --- | --- |
| `roblox/ReplicatedStorage/AOT_Shared/AOT_SoundConfig.lua` | `ReplicatedStorage/AOT_Shared/AOT_SoundConfig` | ModuleScript |
| `roblox/StarterPlayer/StarterPlayerScripts/AOT_SoundClient.client.lua` | `StarterPlayer/StarterPlayerScripts/AOT_SoundClient` | LocalScript |

No server changes are needed. The sound client listens to the same signals the visual effects use. The playtest place `build/AOT_Playtest.rbxlx` is rebuilt with both files.

## Placeholders and empty slots

Claude can't browse Roblox's audio library, and audio IDs it made up could point at nothing or at the wrong sound. So the placeholders are **only sounds bundled with the Roblox client** (`rbxasset://sounds/…`): the classic sword slash, lunge and unsheath, the falling-wind loop, the landing thud and a UI ping. They're there so you can judge **timing and mix** during the playtest, not as final sounds. Slots with no good built-in match are **empty** and stay silent until filled.

| Slot | Plays when | 3D? | Placeholder |
| --- | --- | --- | --- |
| `GasBoostLoop` | a player boosts | yes | wind, pitched up |
| `ReelLoop` | a player is reeling on a hook | yes | **empty**: cable winch |
| `HookImpact` | a hook bites | yes | landing thud, pitched up |
| `HookFireLocal` | you press a hook key | no | **empty**: hook launch |
| `Slash` | any player's accepted swing | yes | sword slash |
| `NapeHit` / `NapeKill` / `LimbHit` | your hits | no | sword lunge, different pitches |
| `BladeBroken` | your blades go dull | no | **empty**: metal snap |
| `Reloaded` / `Resupplied` | blades refilled | no | unsheath |
| `WindLoop` | you fly fast (louder and higher with speed) | no | falling wind |
| `TitanFootstep` | titan steps within 400 studs | yes | landing thud, pitched far down |
| `TitanDeathSteam` | a titan dies | yes | **empty**: long steam hiss |
| `TitanGrabRoar` | a titan grabs anyone | yes | **empty**: roar |
| `PlayerGrabbedLocal` | you get grabbed | no | **empty**: sting |
| `MissionStart` / `MissionComplete` / `MissionFailed` | round flow | no | UI ping at different pitches |
| `RankUp` | your promotion | no | UI ping, high |
| **Music**: `Intermission`, `Mission`, `Success`, `Failed` | each round phase, crossfaded | no | **all empty** |

## Filling a slot

1. In Studio, open **Toolbox → Audio** (Creator Store) and search, for example "steam hiss" or "monster roar". Or upload your own audio under **Creator Hub → Audio**.
2. Copy the audio's asset ID.
3. In `AOT_SoundConfig`, set the slot's Id, for example `TitanGrabRoar = { Id = "rbxassetid://<the id>", Volume = 1.5, RollOff = 300 }`.
4. Check that the audio is allowed in your experience. Audio you upload, and Roblox-provided Creator Store audio, works. Other people's private audio won't play.
5. Rebuild the playtest place (`python3 tools/build_playtest_place.py`), or paste the updated config into Studio.

Each slot can also set `Volume`, `Pitch`, `PitchVariance` (random ± per play, so repeats don't sound identical) and `RollOff` (how far away it can be heard).

## Mixing

- Three **SoundGroups** are created in SoundService on each client: `AOT_SFX` (1.0), `AOT_Music` (0.35) and `AOT_UI` (0.6). Change `SFXVolume`, `MusicVolume` and `UIVolume` to rebalance everything at once.
- 3D sounds fade out with distance (inverse tapered roll-off) up to each slot's `RollOff`. Sounds beyond that range aren't created at all.
- Music crossfades over 2 s (`MusicFadeSeconds`) when the round phase changes.

## Test in Studio

1. Open the rebuilt `build/AOT_Playtest.rbxlx` and press Play.
2. Slash: swish. Cut a dummy's nape: a heavier stab. Kill: deepest stab. Reload: unsheath.
3. Fly fast: wind gets louder and higher. Boost: hiss. Hook a wall: thunk.
4. Stand near a walking titan: deep thuds with each step.
5. Mission start, complete and fail, and rank-up: a ping each.
6. Check Output for "Failed to load sound" warnings, and copy them if any appear. If a bundled placeholder isn't in your Roblox version, that slot stays silent until you fill it.

## Known limitations (v1)

- **Placeholder quality.** Real audio is needed, and the slots marked empty above matter most: reel, death steam, roar, music.
- **No volume settings menu for players yet.** The mixer groups are ready for one.
- **No reverb between buildings or footstep sounds per surface.**
- **Untested:** none of this has been run in Studio yet.
