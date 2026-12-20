# ODM block gear v3

The gear every player wears when no Blender meshes have been imported. It's built only from plain Roblox Parts (blocks, cylinders and balls), so nothing has to be uploaded or imported. Its layout copies the [ODM gear v2 Blender design](odm-gear-v2-blender.md).

![Three-quarter view](../assets/odm/review/block_gear_v3_three_quarter.png)

## What it has (114 parts)

- **Belt** with a steel buckle.
- **Harness:**
  - front: two chest straps over the shoulders, a chest band with three buckles, and rings;
  - back: an X of straps with a round plate where they cross, and a top band.
- **Central unit** on the lower back:
  - a dark box with a fan on its back face;
  - two exhaust pipes on top;
  - a wire reel on each side.
- **Two gas tanks** below the unit, angled down toward the hips, with rounded ends, bands and brass valves.
- **Anchor launchers** on the front of the hips. Each has a housing, a reel drum, a barrel and an anchor tip pointing forward. The **cables leave from the anchor tips**.
- **Blade boxes** hanging beside the thighs:
  - the back end tilts down;
  - black end caps, four blade slots on the outer face and two bands;
  - spare blade edges showing at the back;
  - a small canister underneath;
  - a strap and bracket up to the belt.
- **Leg straps:** two bands round each thigh, a strap down the front and back of the thigh, a band under each knee, and steel buckles.
- **Grips:** a guard, trigger, lever and blade mount, with a long blade. The blade hides while you reload or when it's dull.

The launchers stay inside the line of the arms, and the blade boxes hang below the hands, so the hanging arms don't pass through the gear.

## Files

| File | What it is |
| --- | --- |
| `blender/odm/block_gear_v3.py` | Defines every part. Writes the layout and renders the review images. |
| `roblox/ServerScriptService/AOT_BlockGearLayout.lua` | Generated layout the game reads. Don't edit by hand. |
| `roblox/ServerScriptService/AOT_CharacterBuilder.lua` | `buildBlockGear` welds the parts to the character. |
| `assets/odm/review/block_gear_v3_*.png` | Front, back, side and three-quarter renders. |
| `build/AOT_ODMGear_Preview.rbxmx` | A model to drop into Studio and look at (see below). |

## Look at it in Studio without playing

`build/AOT_ODMGear_Preview.rbxmx` is a stand-in blocky R15 body wearing the gear. Everything in it is an anchored Part.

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

- [ ] Spawn: the gear is on, with the belt, harness straps, launchers in front of the hips, the box with a fan on the lower back, two tanks, and blade boxes beside the thighs.
- [ ] Hooks: the cables leave from the anchor tips in front of the hips.
- [ ] Movement: walking and swinging, the arms don't pass through the launchers or blade boxes.
- [ ] Reload: the hand blades disappear and come back.
