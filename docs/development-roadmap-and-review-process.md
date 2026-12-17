# Development Roadmap and Review Process

This document records the agreed build order and collaboration workflow for the AOT-inspired Roblox game.

## Collaboration

- Build the project in small, reviewable stages.
- Commit source scripts, Blender scripts, documentation, configuration, and generated assets to this repository as they are created.
- The user will review progress and provide feedback at checkpoints.
- Do not claim an asset or system is finished until it has been generated, imported where applicable, and tested.
- Keep a clear distinction between blockouts, prototypes, and production-ready assets.
- Claude can use this repository as a handoff source once the user grants access through Claude's GitHub integration.

## Technical standards

- Standard Roblox R15 humanoid rig only. Do not substitute R6 or a custom humanoid skeleton.
- R15 compatibility for player characters, clothing, equipment, animations, and Titan humanoid rigs.
- Multiplayer-safe implementation, with authoritative gameplay decisions on the server.
- Client scripts handle player input, camera, and local visual feedback.
- Optimize geometry, textures, effects, and scripts for Roblox performance across supported devices.
- Document every system's Roblox Studio location, dependencies, setup, configuration, and test procedure.

## Build order

### Phase 1 — Character foundations and uniforms
- [x] Record uniform scope and strict R15 requirements.
- [x] Add an initial Survey Corps fitting blockout generator.
- [x] Add a separate Survey Corps detail-guide pass.
- [ ] Refine the jacket into clean, wearable geometry.
- [ ] Model trousers and boots.
- [ ] Model complete harness straps, buckles, and insignia.
- [ ] Create Garrison and Military Police uniform variants.
- [ ] Fit and test all pieces against a real standard R15 avatar.

### Phase 2 — Equipment and weapons
- [ ] Model ODM gear as separate equippable components.
- [ ] Model blades, blade replacements, gas canisters, and fittings.
- [ ] Verify R15 attachment points, animation clearance, and multiplayer replication.
- [ ] Implement grappling and traversal only after the equipment model and attachment layout are validated.

### Phase 3 — Titans
- [ ] Build standard R15-based Titan prototypes.
- [ ] Create pure, abnormal, crawling, intelligent, and shifter variants.
- [ ] Validate scale, rig joints, animation deformation, hit regions, and performance.

### Phase 4 — World and environment
- [ ] Establish the playable world layout and district blockouts.
- [ ] Build walls, gates, streets, rooftops, and landmarks.
- [ ] Add destructible structures and wall-breach scenarios.
- [ ] Optimize streaming, collision, and multiplayer performance.

### Phase 5 — Gameplay systems
- [ ] Third-person character controls and camera.
- [ ] ODM movement and combat.
- [ ] Titan AI, targeting, damage, and defeat behavior.
- [ ] Missions, story progression, levels, and stat points.
- [ ] Multiplayer replication, persistence, and anti-exploit validation.
- [ ] Audio, UI, menus, and effects.

### Phase 6 — Integration and release preparation
- [ ] Assemble the systems in a clean Roblox Studio place.
- [ ] Run multiplayer and device-performance tests.
- [ ] Fix bugs and polish visuals, sound, and onboarding.
- [ ] Document publishing and maintenance steps.

## Review checkpoints

At the end of each meaningful stage, provide:
1. What was added to GitHub, with direct file links.
2. What is a blockout, prototype, or tested final asset.
3. How to inspect or test it in Blender or Roblox Studio.
4. Known limitations and the next planned stage.

The user can review at any checkpoint. Feedback should be incorporated before treating the affected stage as complete.
