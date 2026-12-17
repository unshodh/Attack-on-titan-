# Modular Wall and Building Asset Specification

## Purpose
Production specification for reusable Roblox district architecture. This defines asset contracts; it does not claim mesh assets or Studio models have already been authored.

## Scale and coordinates
- Establish and verify a Blender-to-stud conversion in Studio before production.
- Use a consistent module grid; start with 16-stud wall widths and integer-multiple floor heights, then validate against an R15 avatar.
- Apply transforms before export. Put wall pivots at bottom-center, building panels at a lower snap corner, and doors at the hinge.
- Naming prefixes: `AOT_Wall_`, `AOT_Gate_`, `AOT_Building_`, `AOT_Rubble_`.

## Wall module family
| Asset | Variants | Notes |
|---|---|---|
| Straight wall | Intact, cracked, breached | End-to-end snap points |
| Corner wall | Inner, outer, damaged | 90-degree snap |
| Wall cap | Straight, corner | Battlements as separate decoration |
| Wall walkway | Straight, corner, stair transition | Simple walkable collision |
| Gate | Closed, open, damaged | Gate leaf separate, hinge pivot |
| Gatehouse | Left pier, right pier, lintel, arch | Independent modules |
| Rubble | Small, medium, large | Anchored, low-complexity collision |

## Building module family
| Asset | Variants | Notes |
|---|---|---|
| Foundation | Small, medium, corner | Grid-aligned footprint |
| Exterior wall | Solid, window, door, damaged | Separate render and collision |
| Interior wall | Solid, doorway | Optional for first playable district |
| Floor | Ground, upper | Consistent thickness and snap height |
| Roof | Flat, pitched, corner, damaged | Simple collision |
| Support | Beam, post, lintel | Reusable timber/stone |
| Stair | Straight, landing, turn | Walkable collision |
| Rubble | Small, medium, large | Anchored by default |

## Destruction contract
Each destructible module is one Model with `Intact` and `Damaged` folders, numeric `MaxHealth` attribute, and `AOT_Destructible` CollectionService tag. Use `AOT_DestructionService` for server state changes. Server combat code must validate attack range, cooldown, attack state, and line of sight. Never trust client-supplied damage.

## Performance
- Separate render geometry from simple collision geometry.
- Decorative trim and rubble dressing should generally have `CanCollide = false`.
- Avoid hundreds of independent physics fragments; use prebuilt anchored rubble variants.
- Use simplified distant variants and streamable district chunks.
- Profile rendering and physics with multiple clients.

## Studio acceptance tests
1. Snap modules without gaps or overlapping collision.
2. Walk and jump on walkways, stairs, roofs, and floors.
3. Verify gate pivots.
4. Verify intact/damaged visibility and collision switch on the server.
5. Verify two clients see the same state and late joiners receive it.
6. Test StreamingEnabled and profile representative player counts.

## Delivery checklist
Blender source files, exported meshes, Roblox `.rbxm`/`.rbxmx` packages, texture maps, collision meshes, preview renders, dimensions/pivots/snap points, health values, and test notes.

**Status:** Specification only. No Blender scene, exported mesh, or Roblox model package is created by this document.
