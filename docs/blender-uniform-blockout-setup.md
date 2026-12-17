# Blender Uniform Blockout — How to Run

## Files

- `blender/uniforms/survey_corps_r15_blockout.py` — creates the fitting proxy and first uniform blockout.
- `blender/uniforms/survey_corps_detail_pass.py` — adds collar, cuff, button, pocket, hem, buckle, and harness-connector detail guides.
- `blender/uniforms/survey_corps_trousers_boots_guides.py` — adds separate trouser-leg and boot-shape guides.
- `docs/uniform-pack-01-r15.md` — agreed uniform scope and R15 constraints.

## Run in Blender

Run these scripts in this order, in the same Blender scene:

1. Open Blender and switch to the **Scripting** workspace.
2. Open `survey_corps_r15_blockout.py` and press **Run Script**.
3. Open `survey_corps_detail_pass.py` and press **Run Script**.
4. Open `survey_corps_trousers_boots_guides.py` and press **Run Script**.
5. Save the generated scene as `AOT_SurveyCorps_R15_Blockout.blend`.

The detail and trousers/boots scripts each create their own collection and can be rerun safely; each replaces only its own generated collection.

## Important limitations

- These scripts create early modeling guides, not a finished anime-accurate uniform or production-ready clothing.
- The mannequin uses approximate visual proportions for fitting. It is not an official Roblox rig and does not contain Roblox Motor6D joints, Humanoid, or an export-ready R15 skeleton.
- The added details, trousers, and boots are simple blockout geometry. They still need shaping, topology cleanup, UVs, materials, and proper attachment/weighting.
- Before finalizing geometry, import or recreate a reference avatar using the target Roblox R15 body package and verify fit against the actual avatar scale settings.
- Keep the standard R15 character rig in Roblox Studio. The clothing must be fitted to it; never replace the Blender proxy with a custom humanoid rig.
- Next modeling pass: refine the jacket into proper clothing surfaces, replace blocky harness guides with continuous shaped straps and hardware, then test shoulder, elbow, hip, and knee deformation with R15 animations.

## GitHub handoff

Claude can use the scripts and this document as the starting point. Commit the resulting `.blend`, exported meshes, and texture files after they have actually been generated and tested; do not treat these starter scripts as final assets.
