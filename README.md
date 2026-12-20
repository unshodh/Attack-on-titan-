## Anime-accuracy standard

The project-wide visual requirement is anime-accurate modeling adapted to Roblox, not generic placeholder interpretations. Follow [the project art bible](docs/project-wide-anime-accurate-roblox-art-bible.md) and [Claude's build directive](docs/claude-anime-accurate-build-directive.md) for every asset. Models are not approved until actual Blender geometry, review renders, exports, and Roblox Studio validation are available.

# Attack on Titan — Roblox Game

**[All updates so far](docs/CHANGELOG.md)**

**[Smooth ODM gear: how to import it into Studio](docs/odm-gear-v4-mesh.md)**

A realistic, multiplayer Attack on Titan-inspired experience built in Roblox Studio.

## Non-negotiable project standards

- **Character rig:** Standard Roblox R15. Do not replace the player character with R6 or a custom humanoid skeleton.
- **Visual target:** High-detail Roblox visuals using carefully built MeshParts, Parts, PBR-style materials/SurfaceAppearance where supported, strong lighting, and optimized effects.
- **Playable assets:** Deliver assets as usable Roblox models, scripts, textures, animations, and documented setup steps—not concept art alone.
- **Compatibility:** Player equipment and clothing must attach cleanly to R15 body parts and work with R15 animations.
- **Multiplayer:** Gameplay-critical logic must be validated on the server; clients handle input, camera, and responsive visual feedback.
- **Performance:** Assets and effects must be budgeted for a multiplayer Roblox experience and tested on more than one device class.
- **Documentation:** Every system must include its intended location in Studio, dependencies, configuration, and test steps.

## Development roadmap

1. R15 character foundation and attachment conventions.
2. Soldier equipment and regiment uniforms: Survey Corps, Garrison, Military Police.
3. ODM gear: canisters, handles, blades, hooks, cables, effects, and movement/combat systems.
4. Titan roster and behaviors.
5. World: districts, walls, gates, buildings, breaches, and destruction.
6. Missions, story progression, levels, stats, combat, transformations, audio, UI, and multiplayer polish.

## Proposed repository layout

```text
assets/
  characters/
  uniforms/
  equipment/
  odm/
  titans/
  environment/
  audio/
  textures/
  animations/
src/
  client/
  server/
  shared/
  modules/
docs/
  asset-pipeline.md
  setup.md
  testing.md
  decisions/
```

This is a starting convention; we will adapt it to the actual Roblox Studio project format and any chosen sync workflow rather than assume a toolchain.

## Asset delivery checklist

For each asset or system, record:

- Purpose and visual reference
- R15 attachment/rig requirements
- Source files and Roblox-ready deliverable
- Texture/material and performance notes
- Explorer placement and dependencies
- Multiplayer/security considerations
- Studio test procedure and known limitations

## Collaboration with Claude

Keep source files, implementation notes, setup instructions, and decisions in this repository. Do not put credentials, API keys, private player data, or unpublished secrets in Git. Claude must be granted access to this GitHub repository separately in Claude's GitHub integration.

## Gameplay systems

**New to Studio? Start with [How to open the game in Roblox Studio](docs/HOW_TO_OPEN_IN_STUDIO.md).**

**Playtest:** open [`build/AOT_Playtest.rbxlx`](build/AOT_Playtest.rbxlx) in Roblox Studio and follow [the playtest guide](docs/PLAYTEST.md). Rebuild it after script changes with `python3 tools/build_playtest_place.py`.

- [ODM movement system (v1)](docs/odm-movement-system.md): grapple hooks, reeling, swinging, gas and boost. Includes Studio install and test steps.
- [Reference research: ODM gear and titans](docs/reference-research.md): what we learned from the anime and other Roblox AoT games, and what we changed.
- [Character look, ODM gear and customization (v1)](docs/character-and-customization.md): uniform, part-built gear and harness, and the CUSTOMIZE menu page.
- [Blade combat system (v1)](docs/blade-combat-system.md): nape cuts with speed-based damage, limb hits, blade durability and reloads, training dummies, and the Titan model convention.
- [Titan AI system (v1)](docs/titan-ai-system.md): Pure and Abnormal Titans that wander, chase, grab and eat players, react to limb cuts and die from nape cuts. Includes spawning and placeholder giants until Titan models are imported.
- [District 01 playable map (v2)](docs/district-01-playable-map.md): 1120-stud walled district with a breached gate, streets, rooftops, supply stations, training yard, Titan spawns and pathfinding, plus Future lighting, bloom, sun rays, colour grading and detailed materials.
- [Progression (v1)](docs/progression-system.md): saved stats (DataStore), XP, seven ranks from Trainee to Captain, and stacking rank perks.
- [Visual effects (v1)](docs/visual-effects.md): gas puffs, hook impacts, blade arcs, blood and steam, titan footstep dust and shake, speed lines, and screen vignettes.
- [Sound (v1)](docs/sound-system.md): every game sound as a configurable slot (3D and UI), speed-driven wind, phase music with crossfades, and built-in placeholder sounds.
- [Main menu and settings (v1)](docs/main-menu-and-settings.md): title screen, in-game menu, saved settings (volumes, camera shake, speed effects, HUD size, controller options) and a controls page.
- [Xbox controller support (v1)](docs/xbox-controller-support.md): trigger/bumper layout for flying, hook aim assist, rumble and on-screen button hints.

## Current ODM modeling handoff

**Claude: begin with these files before creating the production ODM model.**

1. [Illustrated Claude ODM build instructions](docs/claude-odm-visual-build-instructions.md)
2. [ODM visual guide index](docs/odm-visual-guides-index.md)
3. [Front-view ODM construction schematic](assets/reference/odm-front-build-guide.svg)
4. [Rear-view ODM construction schematic](assets/reference/odm-back-build-guide.svg)
5. [Real R15 reference-avatar workflow](docs/odm-r15-reference-avatar-workflow.md)
6. [Anime-accurate ODM redesign brief](docs/odm-anime-accurate-roblox-redesign.md)

The SVGs are original layout schematics only. Use approved anime reference images for the actual design details. Build and save the editable Blender model, export the Roblox-ready components, render real review views, and record R15 pose-test results. Do not mark the asset complete until those deliverables exist.
