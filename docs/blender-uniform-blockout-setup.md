# Blender Uniform Blockout — How to Run

## Files

- `blender/uniforms/survey_corps_r15_blockout.py` — Blender Python starter script.
- `docs/uniform-pack-01-r15.md` — agreed uniform scope and R15 constraints.

## Run in Blender

1. Open Blender and switch to the **Scripting** workspace.
2. Choose **Open**, then open `survey_corps_r15_blockout.py` from this repository.
3. Press **Run Script**.
4. The scene will contain a neutral R15-shaped fitting proxy and a rough Survey Corps jacket, shirt, belt, and harness guide pieces.
5. Save the generated scene as `AOT_SurveyCorps_R15_Blockout.blend`.

## Important limitations

- This is an early blockout generator, not a finished anime-accurate uniform.
- The mannequin uses approximate visual proportions for fitting. It is not an official Roblox rig and does not contain Roblox Motor6D joints, Humanoid, or an export-ready R15 skeleton.
- Before finalizing geometry, import or recreate a reference avatar using the target Roblox R15 body package and verify fit against the actual avatar scale settings.
- Keep the standard R15 character rig in Roblox Studio. The clothing must be fitted to it; never replace the rig with this Blender proxy.
- Next modeling pass: refine jacket silhouette and sleeves, create trousers and boots, then model harness straps and buckles as separate components. Check shoulder, elbow, hip, and knee deformation with R15 animations.

## GitHub handoff

Claude can use the Python script and this document as the starting point. Commit the resulting `.blend`, exported meshes, and texture files after they have actually been generated and tested; do not treat this starter script as the final asset.