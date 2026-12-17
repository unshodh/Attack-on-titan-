# ODM Five-View Review Cameras

Run `blender/odm/odm_gear_review_cameras.py` after the detailed ODM prototype generator in the same Blender scene.

The script creates:
- Front orthographic review camera
- Back orthographic review camera
- Left orthographic review camera
- Right orthographic review camera
- Three-quarter perspective review camera

To render the complete set, open Blender's Python Console and run:

```python
render_review_set("//odm_review/")
```

Create/choose an output directory with sufficient disk space. The renders are for visual inspection; they are not proof of anime accuracy, real R15 fitting, or Roblox Studio compatibility. Compare each view against approved anime reference images and a genuine standard R15 avatar before approval.
