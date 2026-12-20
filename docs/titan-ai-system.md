# Titan AI System (v1)

Titans that wander, hunt players, grab and eat them, react to limb cuts, and steam away when their nape is cut.

## Files

| File | Studio location | Type |
| --- | --- | --- |
| `roblox/ReplicatedStorage/AOT_Shared/AOT_TitanConfig.lua` | `ReplicatedStorage/AOT_Shared/AOT_TitanConfig` | ModuleScript |
| `roblox/ServerScriptService/AOT_TitanBuilder.lua` | `ServerScriptService/AOT_TitanBuilder` | ModuleScript |
| `roblox/ServerScriptService/AOT_TitanController.lua` | `ServerScriptService/AOT_TitanController` | ModuleScript |
| `roblox/ServerScriptService/AOT_TitanService.server.lua` | `ServerScriptService/AOT_TitanService` | Script |

These files also add small changes to the earlier systems. A grabbed player can't fire hooks or slash, their cables are cut when grabbed, and they see a "GRABBED!" warning. Re-copy these files if you installed them earlier:
- `AOT_ODMConfig`, `AOT_ODMMovementServer`, `AOT_ODMClient`
- `AOT_CombatConfig`, `AOT_CombatServer`, `AOT_CombatClient`

## Titan types

| | Pure | Abnormal |
| --- | --- | --- |
| Height (each titan picks one) | 4, 7, 10, 13 or 15 m (12–45 studs); 10 m is most common | 7, 10, 13 or 15 m (21–45 studs) |
| Walk speed | 10 (6 when wandering) | 18, charges at 40 |
| Notices players within | 160 studs | 220 studs |
| Nape health | 100 (one full-speed cut) | 130 (two cuts) |
| Grab windup | 0.8 s | 0.5 s |
| Holds you for | 3 s | 2.5 s |
| Targeting | always the nearest player | 40% chance to pick a random player in range |
| Extra behaviour | none | charges players more than 50 studs away every 8 s, and jumps unpredictably while charging |

All values are in `AOT_TitanConfig`, under `Types`.

## Behaviour

1. **Wander:** with nobody in range, a titan strolls to random points within `WanderRadius` of its spawn.
2. **Chase:** it walks straight at its target and turns its head to watch them. Grabbed players aren't targeted.
3. **Grab:** when the target is close (within 0.6 × height horizontally, and not higher than the titan can reach), the right arm rises. This is the warning: you have the windup time to get away. When the windup ends, whoever is closest to the hand (within 0.22 × height) is caught. Approaching from behind is safe, as in the anime.
4. **Hold:** the player is welded into the hand, controlled by the server, with cables cut. If anyone cuts one of the titan's arms during the hold, the player is thrown free. Otherwise, when the hold ends they take 100 damage (eaten), which kills a default player.
5. **Limb cuts:** a leg cut stops the titan walking for 6 s. An arm cut cancels a grab in progress and blocks grabbing for 6 s.
6. **Death:** when the nape is cut (`AOT_Dead`), the titan stops and topples. It releases anyone held, steams, and fades out over 8 s. Its spawn replaces it after `RespawnSeconds`.
7. **Stuck:** if it makes no progress for 2.5 s (blocked by a building, or the target is on a roof), it jumps and wanders for 3 s, then hunts again.

## Spawning

Tag any part **`AOT_TitanSpawn`** in the Tag Editor. Titans appear on top of it, facing its front face. Optional attributes on the spawn part:

| Attribute | Type | Default | Meaning |
| --- | --- | --- | --- |
| `TitanType` | string | `Pure` | `Pure`, `Abnormal` or `Random` |
| `MaxAlive` | number | 1 | titans this spawn keeps alive |
| `RespawnSeconds` | number | 15 | delay before replacing a dead one |
| `WanderRadius` | number | 70 | idle wander distance from the spawn |

Titans are placed in `Workspace/AOT_World/Runtime/Titans`.

## Placeholder titans and real models

Until real titan models are imported, the builder makes a **placeholder**:
- a standard Roblox R15 rig (`Players:CreateHumanoidModelFromDescription`), scaled to titan height with `Model:ScaleTo`

**Titan heights.** Every titan, placeholder or imported, is an R15 rig scaled to its own height when it spawns:
- The height is picked from its type's `HeightClassesMeters` in `AOT_TitanConfig`, which follows the series' 3–15 m classes. One metre is about 3 studs (`StudsPerMeter`), and each titan gets ±5% so two of the same class still differ.
- Repeat a class in the list to make it more common.
- The height is stored on the model as the `AOT_TitanHeight` attribute.
- Grab reach, grab radius, path width, walk-animation speed and steam size all follow the titan's own height.
- Keep titans under 70 studs, or they won't fit down the 28-stud side streets.
- with a random build (skinny to bloated, often with an oversized head), a random skin tone, messy dark hair (some are bald) and a part-built face: a huge grin full of teeth, staring eyes, brows and a nose
- with a hidden **Nape** part. Players see a white diamond on it within 180 studs (`NapeMarkers` in `AOT_VFXConfig`). Set `ShowPlaceholderNape = true` to show the old red box instead

Because it's a real R15 rig, it walks with Roblox's default R15 idle and walk animations, slowed to match its size.

**To use real models**, put them in `ServerStorage/AOT_ServerAssets/Titans`, named `Pure` and `Abnormal`. The builder uses them automatically, with no code changes, as long as each one:
- is an R15 Humanoid model with `HumanoidRootPart`, `Head` (with its `Neck` Motor6D), `RightUpperArm` (with `RightShoulder`) and `RightHand`
- has a `Nape` part welded at the back of the neck, as described in the [combat system's titan convention](blade-combat-system.md#titan-model-convention)
- is built at its final size

The builder applies the type's stats, attributes and the `AOT_Titan` tag itself.

## Install and test in Studio

1. Install the [ODM movement](odm-movement-system.md) and [blade combat](blade-combat-system.md) systems, including their updated files listed above.
2. Create the four titan files at the locations in the table above.
3. Make an open test area of at least 300 × 300 studs with a few tall buildings. Add one spawn tagged `AOT_TitanSpawn`. Add a second with attribute `TitanType = "Abnormal"`.
4. Play (F5) and test:
   - Titans appear, walk with an animation, and wander while you're far away.
   - Come within 160 studs: the Pure titan turns its head to you and walks at you.
   - Let it reach you: its right arm rises, and if you stay in front you're grabbed ("GRABBED!"). After 3 s you die.
   - When the arm rises, run or swing behind it: the grab misses.
   - Swing in behind and cut the nape: it topples, steams and fades, and a new one spawns 15 s later.
   - Cut a leg: it stops walking for about 6 s.
   - The Abnormal is faster, sometimes ignores the nearest player, and charges from range.
   - Stand on a rooftop: titans gather below and keep moving instead of freezing.
5. Test → Clients and Servers with 2 players: let one get grabbed, and have the other cut the titan's arm. The held player is thrown free and can hook and slash again.
6. Watch the Output for `[AOT Titan]` warnings. A "Could not create placeholder rig" warning means rig creation failed; the spawn retries after `RespawnSeconds`.

## Known limitations (v1)

- **Pathfinding added:** titans now path through streets (see [District 01](district-01-playable-map.md#titan-pathfinding)).
- **Placeholder look:** placeholder titans are plain scaled R15 bodies using default player animations. Real titan models, animations, faces, sounds and footstep shake are still to come.
- **Simple grab and death poses:** the grab is a raised arm on the shoulder joint (no hand-closing or eating animation), and death is a stiff topple.
- **Only the right hand grabs.**
- **Cutting either arm frees the held player.** Cutting the grabbing arm specifically would need per-arm tracking.
- **Untested:** none of this has been run in Studio yet. Model scaling, animation playback on giant rigs, and holding a player under server control are the parts most likely to need tuning in the first playtest.

## Next steps

[District 01](district-01-playable-map.md) is done, including titan pathfinding. Titans spawn continuously; nothing pauses them unless a script sets `AOT_TitansEnabled` to false.
