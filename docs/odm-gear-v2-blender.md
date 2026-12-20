# ODM Gear v2 (Blender)

## What it is
A rebuilt omni-directional mobility gear set, made entirely by one Blender Python script so it can be regenerated at any time. It replaces the plain-block gear that `AOT_CharacterBuilder` makes in game with bevelled, smooth-shaded meshes:

- **Belt** with a front buckle, keepers and rivets.
- **Central unit** at the lower back: a rounded gunmetal housing with a steel fan housing (blades, hub and guard spokes), side end caps and two exhaust nozzles.
- **Two gas tanks** behind the hips, held to the unit by clamps.
- **Anchor launchers** on the front of each hip: wire reel drum, barrel housing and a steel harpoon anchor in the muzzle.
- **Blade boxes** on each thigh: long scabbards that taper towards the front, four blade grooves on the outer face, a recessed inner panel, reinforcing bands, a rounded nose cap, a rear frame with four blade ends showing, a release lever, a hanger arm up to the back of the belt, and a gas canister clamped underneath.
- **Leather harness**: shoulder straps that run down the chest and cross in an X on the back, chest and back bands, buckles, D-rings and a back crossing plate; two thigh straps plus front and side straps on each thigh; a calf strap with a buckle on each lower leg.
- **Handles** in each hand: ridged grip, pommel, blade clamp housing with a cross guard, two trigger levers and a guard loop, and a long, thin, straight blade with a slanted tip and a sharpened lower edge.

Every piece is a separate mesh with **one material**, named `<R15 body part>_<piece>`, for example `LowerTorso_BladeBox_L`, `LowerTorso_BladeBox_L_Trim`, `LeftHand_Grip` or `UpperTorso_Harness`. That gives 32 pieces in total. Pieces that use more than one material are split up (`_Trim`, `_Canister`, `_Blades`, `_Hardware` and so on) because a Roblox MeshPart takes a single Material and Color.

The gear is fitted around a stand-in R15 mannequin built from the default blocky R15 part sizes at scale 1. It stands about 5.9 studs tall. The mannequin is only there for fitting and renders, and it is never exported.

## Files

| File | What it is |
| --- | --- |
| `blender/odm/odm_gear_v2.py` | The build script (the real source). |
| `assets/odm/source/AOT_ODMGear_v2.blend` | Saved scene: gear plus mannequin. |
| `assets/odm/export/AOT_ODMGear_v2.fbx` | Gear only, triangulated, Y-up, for the Roblox 3D Importer. |
| `assets/odm/export/odm_gear_v2_offsets.json` | Weld offset for each piece from its body part. |
| `assets/odm/review/odm_gear_v2_front.png`, `_back.png`, `_side.png`, `_three_quarter.png`, `_closeup.png` | Cycles review renders. |

## How to run
With Blender's Python module (bpy; tested with bpy 5.3), or a Blender install:

```
python blender/odm/odm_gear_v2.py                  # build, export, render all views (about 6 min on 4 CPU cores)
python blender/odm/odm_gear_v2.py --skip-render    # build and export only (a few seconds)
python blender/odm/odm_gear_v2.py --only closeup   # render one view: front, back, side, three_quarter, closeup
python blender/odm/odm_gear_v2.py --samples 16     # faster, noisier renders (default 48)
blender -b -P blender/odm/odm_gear_v2.py -- --skip-render   # same, using a Blender install
```

The script starts from an empty scene each time and overwrites the FBX, the JSON, the .blend file and the renders. Renders use Cycles on the CPU with denoising, at a maximum of 1280 px.

## Coordinates and units
- 1 Blender unit = 1 stud.
- The gear is built in Roblox space: +Y up, -Z is the front of the character, +Z the back, and +X the character's right. In Blender the character faces -Y, as usual.
- The FBX is written with Y up and the character facing -Z, so the numbers in the file match Roblox axes directly. The file's unit is declared as metres, but the numbers are studs (for example, a blade box is 2.5 long).
- Every piece's origin is the centre of its bounding box, and its rotation is zero. This matches how Roblox places a MeshPart (its Position is the centre of its bounds).

## Importing into Roblox Studio
1. Open the place. Go to **Home > Import 3D** (also on the Avatar tab) and pick `assets/odm/export/AOT_ODMGear_v2.fbx`.
2. In the import preview:
   - Set **File Dimensions** to **Studs**. Then check the size: the whole set is about 3.3 studs wide and each blade box is about 2.5 studs long. If it comes in 100 times too big or too small, the unit setting is wrong.
   - Keep the meshes **separate** (do not merge them into one mesh), with no rig.
   - Import as a model. Leave it unanchored, or untick Anchored afterwards.
3. You should get a Model with 32 MeshParts, named as in the JSON file.
4. You don't need to set materials, colours or collision by hand: the game does it when it welds the pieces.
5. In ServerStorage, make a Folder named **AOT_ServerAssets** (if it isn't there) and inside it a Folder named **ODMGearV2**. Put the imported model inside **ODMGearV2**. Don't use the `ODM` folder: that one belongs to the older accessory-based equipment system and turns the block gear off.

That's it. Press Play: every character gets the new gear.

## How the game uses it
- `tools/make_odm_gear_layout.py` turns `odm_gear_v2_offsets.json` into the ModuleScript `ServerScriptService/AOT_ODMGearV2Layout` (already generated and in the place file). Re-run it after changing the Blender script.
- When `ServerStorage/AOT_ServerAssets/ODMGearV2` exists, `AOT_CharacterBuilder` clones each mesh by name and welds it to its body part at the listed offset (`C0 = CFrame.new(position)`).
- It also:
  - sets the Roblox material and colour from the layout, and makes every piece massless, non-colliding and ignored by hooks and blades
  - stretches the offsets to the player's real body part sizes (limited to 0.7–1.5×), so other avatar shapes still roughly fit
  - moves the cable attachments to the launcher muzzles, at (±0.78, 0.12, -1.25) on LowerTorso
  - hides the hand blades while reloading or out of blade durability, like the block blades
- If the folder holds none of the expected meshes, the game warns in Output and uses the block gear. If only some are found, it uses those and warns.

## Known limitations
- **Fit is measured on the blocky R15 at scale 1.** The game stretches the offsets to other body sizes, but the meshes themselves don't change size, so straps can still float off or sink into very different bodies.
- **Blade boxes ride on LowerTorso,** like the block version, so they do not swing with the thighs. They sit outside the leg and below the hanging hands, but big arm or leg poses can still clip.
- **The grips are mostly hidden inside the blocky R15 hands** (the hand is 1 × 0.3 × 1 stud). Only the guard, triggers and blade housing show. Smaller mesh hands will show more of them.
- **The blades are plain.** There are no snap-off segment lines, and each blade is only 16 triangles.
- **Materials are flat in Roblox.** The colours and materials come from the JSON. The brushed-metal grain and leather bump are Blender-only. Making them match would need SurfaceAppearance textures, which this script does not bake.
- **Triangle counts:** 32 pieces, about 43,000 triangles in total. The largest piece is `UpperTorso_Harness` at about 6,800. Every piece is under the 10,000 limit, but the full set is heavy for many players on screen. Lower the strap and lathe segment counts in the script if needed.
- The design is our own anime-style take on this kind of gear, not a copy of any official model.
