""" 
Generate consistent multi-view review cameras for the ODM prototype.
Run AFTER odm_gear_anime_detail_prototype.py in the same Blender scene.
Creates front/back/left/right/three-quarter cameras and a render helper.
It does not certify anime accuracy or R15 fit.
"""
import bpy
from mathutils import Vector

scene = bpy.context.scene
target = Vector((0.0, 0.0, 3.15))
views = {
    "ODM_REVIEW_FRONT": (0.0, -10.5, 3.35),
    "ODM_REVIEW_BACK": (0.0, 10.5, 3.35),
    "ODM_REVIEW_LEFT": (-10.5, 0.0, 3.35),
    "ODM_REVIEW_RIGHT": (10.5, 0.0, 3.35),
    "ODM_REVIEW_THREE_QUARTER": (7.5, -9.5, 5.0),
}
for name, location in views.items():
    data = bpy.data.cameras.new(name + "_DATA")
    cam = bpy.data.objects.new(name, data)
    scene.collection.objects.link(cam)
    cam.location = location
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    data.lens = 58
    data.type = "ORTHO" if name != "ODM_REVIEW_THREE_QUARTER" else "PERSP"
    if data.type == "ORTHO":
        data.ortho_scale = 7.0

# Store render settings and a useful active review camera.
scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.render.resolution_x = 1400
scene.render.resolution_y = 1400
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.camera = bpy.data.objects.get("ODM_REVIEW_THREE_QUARTER")

def render_review_set(output_directory="//odm_review/"):
    """Render all five review angles; create the output folder first."""
    import os
    os.makedirs(bpy.path.abspath(output_directory), exist_ok=True)
    previous_camera = scene.camera
    previous_path = scene.render.filepath
    for name in views:
        camera = bpy.data.objects.get(name)
        if camera is None:
            raise RuntimeError("Missing review camera: " + name)
        scene.camera = camera
        scene.render.filepath = output_directory + name + ".png"
        bpy.ops.render.render(write_still=True)
    scene.camera = previous_camera
    scene.render.filepath = previous_path

print("ODM review cameras created. Run render_review_set() from Blender's Python Console to render all five views.")
