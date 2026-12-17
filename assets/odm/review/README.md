# ODM Model Pictures and Review Gallery

This folder is reserved for **actual renders from the Blender model**. Claude must save the rendered PNG files here and commit them to GitHub so they appear in this repository.

## Required images

Use these filenames so the gallery stays consistent:

- `odm-front.png` — full front view
- `odm-back.png` — full rear view
- `odm-left.png` — left side
- `odm-right.png` — right side
- `odm-three-quarter.png` — three-quarter view
- `odm-r15-fit-front.png` — complete gear fitted to a genuine R15 avatar
- `odm-hip-mechanism-detail.png` — close-up of the paired hip mechanisms
- `odm-gas-assembly-detail.png` — close-up of the gas assembly and feed routing
- `odm-blade-cassette-detail.png` — close-up of blade storage
- `odm-hand-grip-detail.png` — close-up of the handles and guards

## Rules for submitted pictures

1. Images must be rendered from the actual committed Blender scene.
2. R15 fit images must use a genuine standard Roblox R15 reference avatar.
3. Do not submit the SVG construction schematics, concept art, or generated mockups as proof of a completed 3D model.
4. Keep the model visible and large enough to inspect; use neutral lighting and uncluttered backgrounds.
5. If an image is only a proxy/blockout, label it clearly as a prototype.
6. Commit the editable `.blend` source and the delivery report alongside the images.

## Current status

**Prototype, not accepted.** The images in this folder are real Cycles renders of
`assets/odm/source/AOT_ODM_Gear_v2.blend`, built by
`blender/odm/build_odm_review.py` from `blender/odm/odm_gear_v2_redesign.py`.
The design matches the owner's reference picture (central back unit with two
reels, curved arms to wooden-grip launchers, long olive blade boxes with gas
cylinders).

- Present: odm-front, odm-back, odm-left, odm-right, odm-three-quarter,
  odm-hip-mechanism-detail, odm-gas-assembly-detail, odm-blade-cassette-detail,
  odm-hand-grip-detail, plus the pipeline's ODM_REVIEW_*.png five views.
- Missing on purpose: `odm-r15-fit-front.png`. The grey body in these renders
  uses standard R15 part sizes but is NOT the genuine Roblox avatar mesh, so it
  does not count as R15 fit proof. It needs an avatar exported from Studio.
- Not yet done: Studio import, pose/clearance tests, two-client test.
