# Visual Effects (v1)

Effects that make movement, combat and titans feel physical. Everything is built from Roblox particles, beams and GUI, so no imported art is needed.

## Files

| File | Studio location | Type |
| --- | --- | --- |
| `roblox/ReplicatedStorage/AOT_Shared/AOT_VFXConfig.lua` | `ReplicatedStorage/AOT_Shared/AOT_VFXConfig` | ModuleScript |
| `roblox/StarterPlayer/StarterPlayerScripts/AOT_VFXClient.client.lua` | `StarterPlayer/StarterPlayerScripts/AOT_VFXClient` | LocalScript |

This step also updated these earlier files. Re-copy them, or just use the rebuilt `build/AOT_Playtest.rbxlx`:
- `AOT_ODMConfig` and `AOT_ODMMovementServer`: the server shares each player's boosting state (`ODM_Boosting`).
- `AOT_CombatConfig` and `AOT_CombatServer`: the server shares each accepted swing (`AOT_SlashAt`), and cuts now spray blood as well as steam.

## Effects

| Effect | Who sees it | What triggers it |
| --- | --- | --- |
| **Gas blasts** from the two exhaust nozzles under the back unit (back and down) | everyone | boosting (heavy), reeling on each hook (lighter) |
| **Hook impact** dust and sparks | everyone within 400 studs | a hook anchoring |
| **Blade arcs**: two crossing white sweeps in front of the body | everyone within 300 studs | every swing the server accepts |
| **Blood spray**: red droplets that fall, plus steam | everyone | cuts; nape cuts get more |
| **Titan footsteps**: dust at each foot, scaled to titan size | everyone within 450 studs | titans walking (stride ≈ 0.35 × height) |
| **Footstep shake** | players within 160 studs | titan steps; stronger the closer you are and the bigger the titan |
| **Nape steam**: a steady plume from the nape | everyone | the nape regenerating after damage |
| **Speed lines**: white streaks at the screen edges | you | flying faster than 70 studs/s, strongest at top speed |
| **Kill flash and shake** | you | your nape kill; nape hits shake lightly |
| **Hook shake** (light) | you | your own hooks biting |
| **Grab vignette**: pulsing red screen edges | you | being held by a titan |
| **Low-gas vignette**: orange screen edges | you | gas below 15% |
| **Nape marker**: a small white diamond on the titan's nape | you | living titans within 180 studs (`NapeMarkers`, `NapeMarkerDistance`) |

The earlier systems already had cables, cut steam, titan death steam and the field-of-view widening with speed. All of that is unchanged.

## How it works

- **Cosmetic only.** Each client draws all of these itself, so they cost no network traffic. The only new replicated data is two character attributes, `ODM_Boosting` and `AOT_SlashAt`. These are set by the server, and only when they change.
- **Camera shake** builds up "trauma" that decays each second. The shake is applied after Roblox's camera updates each frame, so it never drifts the view.
- **Particle amounts scale with each player's Roblox graphics quality**: full at level 7 and above, down to 35% on the lowest settings. Automatic counts as full.

## Tuning

Everything is in `AOT_VFXConfig`. Each effect has an on/off switch (`GasPuffs`, `BladeArcs`, `SpeedLines`, `CameraShake`, `TitanFootsteps`, …) plus its own strength or range. Common tweaks:
- **Less shake:** lower `ShakeMaxDegrees`, or set `CameraShake = false`.
- **Speed lines sooner or later:** change `SpeedLinesStartSpeed`.
- **Blade arc colour or length:** change `BladeArcColor` and `BladeArcSeconds`.

## Test in Studio

1. Open the rebuilt `build/AOT_Playtest.rbxlx` and press Play.
2. Boost (Space in the air): grey puffs stream from your back, and white streaks appear at the screen edges at speed.
3. Hook a wall: dust and sparks where it hits, with a slight shake.
4. Slash (left click): two white arcs sweep in front of you.
5. Cut a dummy's nape: blood and steam. Kill it: white flash and a big shake.
6. Stand near a walking titan: dust under its feet and the camera shakes with each step. Cut its nape once: it steams from the nape while healing.
7. Get grabbed: red pulsing edges. Use up your gas: orange edges.
8. Test → Clients and Servers with 2 players: each player sees the other's gas puffs, arcs and hook impacts.
9. Check FPS (Shift+F5) with several titans walking nearby. If it drops, lower the graphics quality: particle counts drop with it.

## Known limitations (v1)

- **Default particle texture:** all particles use Roblox's default texture. Custom smoke, spark and blood textures would look better once uploaded.
- **Blade arcs come from the body, not blades.** They'll be re-anchored to the blade models once those are imported.
- **Sound:** see the [sound system](sound-system.md).
- **Untested:** none of this has been run in Studio yet.
