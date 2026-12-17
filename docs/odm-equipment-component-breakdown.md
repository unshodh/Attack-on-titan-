# ODM Equipment Component Breakdown

## Core wearable assembly
- Waist belt and buckle: primary support assembly.
- Rear plate and back canister: central rear silhouette.
- Left/right hip housings: mirrored but independently fitted assemblies.
- Gas canisters: separate replaceable prop meshes.
- Blade cassettes: separate left/right storage components.
- Sword grips: separate hand-held accessories, not permanently fused to the avatar hands.
- Harness straps and connectors: flexible/deforming garment components where they cross moving joints.

## Modeling requirements
- Keep mirrored left/right parts as separate objects until fitting is complete.
- Give each accessory a clean pivot and consistent naming.
- Use separate collision proxies if visual geometry is too complex.
- Avoid rigid geometry that bridges elbows, wrists, hips, or knees.
- Maintain clearance for standard R15 shoulder, elbow, wrist, waist, hip, knee, and ankle articulation.
- Keep blade edges and decorative details from producing unnecessary collision.

## Production gate
A component moves from Blockout to Prototype only after geometry/material review. It moves to R15-fit-tested only after attachment and movement tests on a genuine standard R15 avatar in Studio. Multiplayer-tested requires a multi-client test.
