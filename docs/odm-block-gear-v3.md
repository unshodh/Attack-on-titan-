# ODM block gear v3

The gear every player wears when no Blender meshes have been imported. It's built only from plain Roblox Parts (blocks, cylinders and balls), so nothing has to be uploaded or imported. Its layout copies the [ODM gear v2 Blender design](odm-gear-v2-blender.md).

![Three-quarter view](../assets/odm/review/block_gear_v3_three_quarter.png)

> For the smooth gear made in Blender, see [ODM gear v4 (mesh)](odm-gear-v4-mesh.md). The block gear below is what the game uses until that model is imported.

## What it has

The layout follows the anime gear and the usual Roblox AoT game gear:

- **Belt** with a steel buckle.
- **Harness:**
  - front: chest straps over the shoulders, a chest band with three buckles, and rings;
  - back: an X of straps with a round plate where they cross.
- **Central unit** on the lower back: a round hub with a domed lid and a capped bolt in the middle, a small fin and lug on top.
- **Wire reels:** a big open reel drum on each side of the hub. Each has a black core with the wire, a cage of rings and bars, spokes and bolts on the outer face, a fin on top and a J-hook hanging underneath.
- **Gas exhaust:** under the central unit, a manifold with **two exhaust arms** pointing back and down. The gas blasts out of them when you boost or reel. The game puts an attachment on each (`AOT_GasNozzleLeft` / `AOT_GasNozzleRight` on LowerTorso, facing the way the gas goes), and `AOT_VFXClient` emits the gas from them.
- **Anchor launchers:** one at each hip pointing forward. The **cables leave from the launcher muzzles**.
- **Blade boxes (scabbards):**
  - they hang from each hip and run **backward**, with the back end tilted down;
  - black end caps, blade slots on the outer face, and grip sockets on the front.
- **Gas tanks on top of the blade boxes,** as in the anime. Each has a rounded end, straps, a brass valve and a hose up to the central unit.
- **Leg straps:** two bands round each thigh, straps down the front and back of the thigh, a band under each knee, and buckles.
- **Grips:** a guard, trigger, lever and blade mount, with a long blade. The blade hides while you reload or when it's dull.

![Side view](../assets/odm/review/block_gear_v3_side.png)
![Gas from the exhaust nozzles](../assets/odm/review/block_gear_v3_gas.png)

## Hooks

The harpoon at the end of each cable is designed in the same script. Its four-blade broadhead is made of wedges, and the script writes it to `ReplicatedStorage/AOT_Shared/AOT_HookHeadLayout.lua`. `AOT_HookVisualsClient` draws it, with the wire, on every screen (see [ODM movement](odm-movement-system.md)).

![Hook close-up](../assets/odm/review/block_gear_v3_hook_closeup.png)
![Hooks in a wall](../assets/odm/review/block_gear_v3_hooks.png)

## Files

| File | What it is |
| --- | --- |
| `blender/odm/block_gear_v3.py` | Defines every part. Writes the layout and renders the review images. |
| `roblox/ServerScriptService/AOT_BlockGearLayout.lua` | Generated gear layout the game reads. Don't edit by hand. |
| `roblox/ReplicatedStorage/AOT_Shared/AOT_HookHeadLayout.lua` | Generated harpoon layout. Don't edit by hand. |
| `roblox/ServerScriptService/AOT_CharacterBuilder.lua` | `buildBlockGear` welds the parts to the character. |
| `assets/odm/review/block_gear_v3_*.png` | Front, back, side and three-quarter renders. |
| `build/AOT_ODMGear_Preview.rbxmx` | A model to drop into Studio and look at (see below). |

## Look at it in Studio without playing

`build/AOT_ODMGear_Preview.rbxmx` is a stand-in blocky R15 body wearing the gear. Everything in it is an anchored Part. Hooks aren't in it; they only appear when fired.

1. In Studio, right-click **Workspace**, choose **Insert from File** and pick the file.
2. It appears at the world origin, feet on the ground, as **AOT_ODMGear_Preview**.

It's only for looking at, and the game doesn't use it. Straps show as SmoothPlastic here; in the game they use the Leather material. The script rewrites this file each time it runs.

## Changing it

1. Edit the parts in `blender/odm/block_gear_v3.py`:
   - positions are in studs, on a standard blocky R15 body, with the front of the character at -Z;
   - `fit=True` makes a strap's size follow the body part's size.
2. Run it from the repository root:
   - `python3 blender/odm/block_gear_v3.py` writes only the layout;
   - Blender's Python (`bpy`) also writes the renders. A full run takes about 30 seconds.
3. Rebuild the playtest files with `python3 tools/build_playtest_place.py`.

## How the game picks the gear

`AOT_CharacterBuilder.BuildGear` checks in this order:

1. If the meshes are imported in `ServerStorage/AOT_ServerAssets/ODMGearV2`, it uses the Blender mesh gear.
2. Otherwise, if the old `ServerStorage/AOT_ServerAssets/ODM` folder exists, it builds no gear here. That folder belongs to the accessory-based equipment system.
3. Otherwise, it builds this block gear.

On bigger or smaller bodies, the offsets and strap sizes scale with each body part, from 0.7× to 1.5×.

## Test

- [ ] Spawn: the gear is on, with the belt, harness straps, launchers in front of the hips, the round hub with an open reel drum on each side on the lower back, two tanks, and blade boxes beside the thighs.
- [ ] Hooks: the cables leave from the launcher muzzles at the hips; a harpoon flies point-first and sinks in; the wire whips in flight and snaps straight; letting go winds it back.
- [ ] Gas: hold boost or reel in; the gas comes out of the two nozzles under the back unit, going back and down, not from the middle of the back.
- [ ] With two players (Test > Clients and Servers), each sees the other's hooks fly smoothly.
- [ ] Movement: walking and swinging, the arms don't pass through the launchers or blade boxes.
- [ ] Reload: the hand blades disappear and come back.
