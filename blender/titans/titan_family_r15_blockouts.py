"""
AOT-inspired Titan family static model blockouts, built from R15-named segments.
Run in Blender > Scripting > Run Script.

Creates four distinct static Titan silhouettes:
- Pure Titan
- Abnormal Titan
- Crawling Titan
- Intelligent Titan / shifter base form

These are visual blockouts, NOT Roblox character rigs. No Humanoid, Motor6D,
skin weights, animations, AI, or combat behavior are generated. The R15-named
segments are kept separate to guide a later standard-R15 rig conversion.
"""

import bpy
from mathutils import Vector

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for c in list(bpy.data.collections):
    if c.name != "Collection":
        bpy.data.collections.remove(c)

scene = bpy.context.scene
root = bpy.data.collections.get("Collection")
root.name = "AOT_Titan_Family_R15_Blockouts"

def collection(name):
    c = bpy.data.collections.new(name)
    scene.collection.children.link(c)
    return c

def material(name, color, roughness=0.82):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = roughness
    return m

skin_a = material("Titan skin | warm pale", (0.62, 0.39, 0.30))
skin_b = material("Titan skin | ruddy", (0.48, 0.22, 0.17))
skin_c = material("Titan skin | grey", (0.43, 0.38, 0.35))
muscle = material("Titan muscle accents", (0.34, 0.12, 0.095))
teeth = material("Titan teeth", (0.82, 0.77, 0.63))
eye = material("Titan eyes", (0.78, 0.18, 0.10))
ground_mat = material("Studio ground", (0.055, 0.06, 0.07))

def move(obj, col):
    for old in list(obj.users_collection):
        old.objects.unlink(obj)
    col.objects.link(obj)

def segment(name, loc, dims, mat, col, bevel=0.06):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.object
    o.name = name
    o.dimensions = dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        b = o.modifiers.new("Anatomy_softening", "BEVEL")
        b.width = bevel
        b.segments = 3
        o.modifiers.new("Weighted_normals", "WEIGHTED_NORMAL")
    o.data.materials.append(mat)
    move(o, col)
    return o

def ellipsoid(name, loc, dims, mat, col):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16, location=loc)
    o = bpy.context.object
    o.name = name
    o.scale = (dims[0] / 2, dims[1] / 2, dims[2] / 2)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    for poly in o.data.polygons:
        poly.use_smooth = True
    o.data.materials.append(mat)
    move(o, col)
    return o

def build_upright(label, x, height, build, skin, torso_scale=(1, 1, 1),
                  head_scale=(1, 1, 1), limb_scale=(1, 1, 1), accent=False):
    col = collection(label + " | static R15 segment blockout")
    # Scale factor relative to a 6-unit tall guide. All parts remain separate.
    s = height / 6.0
    def pos(v):
        return (x + v[0] * s, v[1] * s, v[2] * s)
    def dims(v):
        return tuple(k * s for k in v)
    def part(n, p, d, mat=skin, bevel=0.055):
        return segment(label + "_" + n, pos(p), dims(d), mat, col, bevel * s)
    def oval(n, p, d, mat=skin):
        return ellipsoid(label + "_" + n, pos(p), dims(d), mat, col)

    # Standard R15 part-name family retained as separate pieces.
    part("LowerTorso", (0, 0, 3.0), (1.05*torso_scale[0], .68*torso_scale[1], .72*torso_scale[2]))
    part("UpperTorso", (0, 0, 4.0), (1.25*torso_scale[0], .72*torso_scale[1], 1.05*torso_scale[2]))
    oval("Head", (0, -.015, 5.0), (.72*head_scale[0], .72*head_scale[1], .82*head_scale[2]))
    part("LeftUpperArm", (-.91, 0, 4.0), (.48*limb_scale[0], .55, .88*limb_scale[2]))
    part("RightUpperArm", (.91, 0, 4.0), (.48*limb_scale[0], .55, .88*limb_scale[2]))
    part("LeftLowerArm", (-.91, 0, 3.18), (.42*limb_scale[0], .48, .82*limb_scale[2]))
    part("RightLowerArm", (.91, 0, 3.18), (.42*limb_scale[0], .48, .82*limb_scale[2]))
    part("LeftHand", (-.91, -.01, 2.68), (.40, .34, .34))
    part("RightHand", (.91, -.01, 2.68), (.40, .34, .34))
    part("LeftUpperLeg", (-.34, 0, 2.05), (.58*limb_scale[0], .62, 1.08*limb_scale[2]))
    part("RightUpperLeg", (.34, 0, 2.05), (.58*limb_scale[0], .62, 1.08*limb_scale[2]))
    part("LeftLowerLeg", (-.34, 0, 1.05), (.50*limb_scale[0], .56, .92*limb_scale[2]))
    part("RightLowerLeg", (.34, 0, 1.05), (.50*limb_scale[0], .56, .92*limb_scale[2]))
    part("LeftFoot", (-.34, -.16, .48), (.52, .82, .34))
    part("RightFoot", (.34, -.16, .48), (.52, .82, .34))

    # Broad anatomy overlays remain separate sculpting guides.
    if accent:
        oval("Pectoral_Left_Guide", (-.34, -.38, 4.25), (.62, .18, .42), muscle)
        oval("Pectoral_Right_Guide", (.34, -.38, 4.25), (.62, .18, .42), muscle)
        oval("Abdominal_Center_Guide", (0, -.36, 3.45), (.52, .16, .62), muscle)

    # Mouth, teeth, and eyes are detail markers for later sculpting.
    oval("Jaw_Guide", (0, -.31, 4.77), (.48, .24, .3), skin)
    for side, ex in (("L", -.19), ("R", .19)):
        oval("Eye_" + side, (ex, -.355, 5.08), (.10, .045, .09), eye)
    oval("Mouth_Teeth_Guide", (0, -.44, 4.82), (.25, .035, .06), teeth)

    bpy.ops.object.text_add(location=(x - .8*s, .15*s, height + .4))
    txt = bpy.context.object
    txt.name = label + "_Label"
    txt.data.body = label.replace("_", " ")
    txt.data.size = .22 * s
    txt.data.extrude = .001
    txt.data.materials.append(teeth)
    move(txt, col)
    return col

# Height values are art-direction targets, not official lore or Roblox scale values.
build_upright("Pure_Titan", -7.0, 7.0, "upright", skin_a,
              torso_scale=(1.15, 1.0, 1.0), head_scale=(1.0, 1.0, 1.0),
              limb_scale=(1.0, 1.0, 1.0), accent=True)
build_upright("Abnormal_Titan", -2.3, 8.0, "upright", skin_b,
              torso_scale=(1.0, .95, 1.05), head_scale=(.88, .92, 1.0),
              limb_scale=(1.12, 1.0, 1.08), accent=True)
build_upright("Intelligent_Titan_Shifter_Base", 2.3, 7.0, "upright", skin_c,
              torso_scale=(1.0, .95, 1.0), head_scale=(.94, .95, 1.0),
              limb_scale=(.96, 1.0, 1.0), accent=True)

# Crawler uses the same named R15 segments arranged in a low, forward-reaching pose.
crawler_col = collection("Crawling_Titan | static R15 segment blockout")
def crawler_part(name, loc, dims, mat=skin_b, bevel=.05):
    return segment("Crawling_Titan_" + name, loc, dims, mat, crawler_col, bevel)

crawler_part("LowerTorso", (8.0, 0.15, 1.25), (1.35, 1.75, .72))
crawler_part("UpperTorso", (8.0, -.85, 1.65), (1.5, 1.35, .9))
ellipsoid("Crawling_Titan_Head", (8.0, -1.75, 1.62), (.78, .78, .78), skin_b, crawler_col)
crawler_part("LeftUpperArm", (7.15, -1.0, 1.35), (.48, 1.05, .48))
crawler_part("RightUpperArm", (8.85, -1.0, 1.35), (.48, 1.05, .48))
crawler_part("LeftLowerArm", (7.05, -1.8, .75), (.42, .9, .42))
crawler_part("RightLowerArm", (8.95, -1.8, .75), (.42, .9, .42))
crawler_part("LeftHand", (7.05, -2.35, .52), (.48, .5, .24))
crawler_part("RightHand", (8.95, -2.35, .52), (.48, .5, .24))
crawler_part("LeftUpperLeg", (7.45, 1.0, 1.2), (.62, 1.15, .58))
crawler_part("RightUpperLeg", (8.55, 1.0, 1.2), (.62, 1.15, .58))
crawler_part("LeftLowerLeg", (7.3, 1.9, .68), (.52, .9, .48))
crawler_part("RightLowerLeg", (8.7, 1.9, .68), (.52, .9, .48))
crawler_part("LeftFoot", (7.3, 2.45, .4), (.55, .72, .3))
crawler_part("RightFoot", (8.7, 2.45, .4), (.55, .72, .3))
for side, ex in (("L", 7.82), ("R", 8.18)):
    ellipsoid("Crawling_Titan_Eye_" + side, (ex, -2.08, 1.75), (.10, .045, .09), eye, crawler_col)

# Presentation floor, camera and lights.
bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 0, .05))
floor = bpy.context.object
floor.name = "Titan_Presentation_Floor"
floor.data.materials.append(ground_mat)
move(floor, root)

bpy.ops.object.camera_add(location=(12, -22, 12))
cam = bpy.context.object
cam.name = "Titan_Family_Camera"
cam.rotation_euler = (Vector((0, 0, 3.1)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.lens = 48
scene.camera = cam
bpy.ops.object.light_add(type="AREA", location=(0, -10, 14))
light = bpy.context.object
light.name = "Titan_Family_Softbox"
light.data.energy = 2600
light.data.shape = "DISK"
light.data.size = 12
light.rotation_euler = (Vector((0, 0, 3)) - light.location).to_track_quat("-Z", "Y").to_euler()

scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.render.resolution_x = 1800
scene.render.resolution_y = 1100
scene.render.resolution_percentage = 100
scene.world.color = (0.12, 0.12, 0.12)

print("Titan family static blockouts created. These are not rigged, animated, or validated Roblox R15 models.")
