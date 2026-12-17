"""
ODM gear v2 redesign (see docs/odm-anime-accurate-roblox-redesign.md).

Run in Blender 4.2+ (tested on 5.3) from the Scripting workspace. Builds a NEW
scene; it does not touch the old blockout scripts.

Units: 1 Blender unit = 1 Roblox stud. -Y is the character's front, +Z is up.

The R15 figure in ODM_R15_Fit_References uses standard blocky R15 part sizes
as a fitting guide. It is NOT the genuine Roblox avatar mesh: before export,
import a real R15 avatar from Studio and check the fit against it.

The layout follows the owner's reference picture: a dark central unit on the
lower back carrying two flared cable reels, curved arms forward to launcher
units with wooden grips, struts down to two olive blade boxes (front blade
slots with hilts, side vents, clamping bands) each topped by a long gas
cylinder, plus the leather harness that holds it all on an R15 body.
Object and collection names match blender/odm/odm_gear_geometry_qa.py, and
cables are converted to meshes so odm_gear_fbx_export.py includes them.
"""

import math

import bmesh
import bpy
from mathutils import Matrix, Vector

# ---------------------------------------------------------------- scene setup
for obj in list(bpy.data.objects):
    bpy.data.objects.remove(obj)
for col in list(bpy.data.collections):
    bpy.data.collections.remove(col)

scene = bpy.context.scene
COLLECTION_NAMES = [
    "ODM_Harness",
    "ODM_Left_Housing",
    "ODM_Right_Housing",
    "ODM_Back_Unit",
    "ODM_Gas_Canisters",
    "ODM_Blade_Cassettes",
    "ODM_Blades",
    "ODM_Handles",
    "ODM_Cable_Guides",
    "ODM_Fasteners",
    "ODM_R15_Fit_References",
]
C = {}
for name in COLLECTION_NAMES:
    C[name] = bpy.data.collections.new(name)
    scene.collection.children.link(C[name])


def material(name, color, metallic=0.0, roughness=0.6):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return m


M = {
    "skin": material("R15_Reference_Grey", (0.07, 0.075, 0.085), 0.0, 0.85),
    "leather": material("Leather_Brown", (0.20, 0.09, 0.035), 0.0, 0.55),
    "leather_dark": material("Leather_Dark", (0.09, 0.04, 0.018), 0.0, 0.6),
    "gunmetal": material("Gunmetal_Housing", (0.11, 0.12, 0.13), 0.85, 0.38),
    "steel": material("Brushed_Steel", (0.62, 0.64, 0.66), 1.0, 0.28),
    "blade": material("Blade_Steel", (0.80, 0.82, 0.85), 1.0, 0.12),
    "brass": material("Aged_Brass", (0.55, 0.40, 0.17), 1.0, 0.35),
    "paint": material("Painted_Metal_Olive", (0.22, 0.24, 0.20), 0.4, 0.5),
    "black": material("Rubber_Black", (0.02, 0.02, 0.02), 0.0, 0.7),
    "cable": material("Steel_Cable", (0.30, 0.31, 0.32), 1.0, 0.4),
}


def finish(obj, mat, col, bevel=0.0, segments=3, smooth=True):
    obj.data.materials.append(mat)
    for old in list(obj.users_collection):
        old.objects.unlink(obj)
    C[col].objects.link(obj)
    if bevel:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = segments
        mod.limit_method = "ANGLE"
    if smooth and obj.type == "MESH":
        for poly in obj.data.polygons:
            poly.use_smooth = True
        obj.modifiers.new("WeightedNormal", "WEIGHTED_NORMAL")
    return obj


def box(name, loc, dims, mat, col, bevel=0.03, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object
    o.name = name
    o.scale = dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(o, mat, col, bevel)


def cyl(name, loc, r, depth, mat, col, rot=(0, 0, 0), verts=40, bevel=0.015):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    o = bpy.context.object
    o.name = name
    return finish(o, mat, col, bevel, 2)


def cone(name, loc, r1, r2, depth, mat, col, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=36, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    o = bpy.context.object
    o.name = name
    return finish(o, mat, col, 0.01, 2)


def torus(name, loc, major, minor, mat, col, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, location=loc, rotation=rot,
                                     major_segments=40, minor_segments=12)
    o = bpy.context.object
    o.name = name
    return finish(o, mat, col)


def dome(name, loc, r, length, mat, col, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=20, radius=r, location=loc, rotation=rot)
    o = bpy.context.object
    o.name = name
    o.scale = (1, 1, length / r)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(o, mat, col)


def catmull(points, steps=10, closed=False):
    pts = [Vector(p) for p in points]
    n = len(pts)
    out = []
    count = n if closed else n - 1
    for i in range(count):
        p0 = pts[(i - 1) % n] if (closed or i > 0) else pts[i]
        p1 = pts[i]
        p2 = pts[(i + 1) % n]
        p3 = pts[(i + 2) % n] if (closed or i + 2 < n) else pts[(i + 1) % n]
        for s in range(steps):
            t = s / steps
            t2, t3 = t * t, t * t * t
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
                              + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    if not closed:
        out.append(pts[-1])
    return out


def strap(name, points, center, width, thick, mat=None, col="ODM_Harness", closed=False,
          axis_mask=(1, 1, 1), steps=10):
    """Flat strap lying on the body: width runs across the surface, thickness points outward."""
    mat = mat or M["leather"]
    pts = catmull(points, steps, closed)
    c = Vector(center)
    mask = Vector(axis_mask)
    bm = bmesh.new()
    rings = []
    n = len(pts)
    for i, p in enumerate(pts):
        nxt = pts[(i + 1) % n] if (closed or i + 1 < n) else p
        prv = pts[(i - 1) % n] if (closed or i > 0) else p
        tangent = (nxt - prv).normalized()
        out = (p - c)
        out = Vector((out.x * mask.x, out.y * mask.y, out.z * mask.z))
        out = (out - tangent * out.dot(tangent)).normalized()
        side = tangent.cross(out).normalized()
        a = p + side * width / 2
        b = p - side * width / 2
        rings.append([bm.verts.new(a), bm.verts.new(b), bm.verts.new(b + out * thick), bm.verts.new(a + out * thick)])
    segs = n if closed else n - 1
    for i in range(segs):
        r0, r1 = rings[i], rings[(i + 1) % n]
        for k in range(4):
            bm.faces.new((r0[k], r0[(k + 1) % 4], r1[(k + 1) % 4], r1[k]))
    if not closed:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    scene.collection.objects.link(o)
    finish(o, mat, col)
    # stitching line: thin raised seam along the middle
    return o


def tube(name, points, radius, mat, col, steps=12):
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = radius
    curve.bevel_resolution = 4
    curve.use_fill_caps = True
    spline = curve.splines.new("POLY")
    pts = catmull(points, steps)
    spline.points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        spline.points[i].co = (p.x, p.y, p.z, 1)
    o = bpy.data.objects.new(name, curve)
    scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    finish(o, mat, col, smooth=False)
    return o


def ring_points(cx, cy, z, hw, hd, n=24, power=4.0):
    """Rounded-rectangle loop (superellipse) around a body part."""
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        ca, sa = math.cos(a), math.sin(a)
        x = cx + hw * math.copysign(abs(ca) ** (2 / power), ca)
        y = cy + hd * math.copysign(abs(sa) ** (2 / power), sa)
        pts.append((x, y, z))
    return pts


def bolt(name, loc, normal, r=0.025, col="ODM_Fasteners"):
    n = Vector(normal).normalized()
    rot = n.to_track_quat("Z", "Y").to_euler()
    return cyl(name, loc, r, 0.03, M["steel"], col, rot=rot, verts=6, bevel=0.006)


# ---------------------------------------------------- R15 reference (guide only)
R15 = [
    ("Head", (0, 0, 5.2), (1.2, 1.2, 1.2)),
    ("UpperTorso", (0, 0, 3.8), (2.0, 1.0, 1.6)),
    ("LowerTorso", (0, 0, 2.8), (2.0, 1.0, 0.4)),
    ("LeftUpperArm", (-1.5, 0, 4.0), (1.0, 1.0, 1.2)),
    ("LeftLowerArm", (-1.5, 0, 2.9), (1.0, 1.0, 1.0)),
    ("LeftHand", (-1.5, 0, 2.25), (1.0, 1.0, 0.3)),
    ("RightUpperArm", (1.5, 0, 4.0), (1.0, 1.0, 1.2)),
    ("RightLowerArm", (1.5, 0, 2.9), (1.0, 1.0, 1.0)),
    ("RightHand", (1.5, 0, 2.25), (1.0, 1.0, 0.3)),
    ("LeftUpperLeg", (-0.5, 0, 2.0), (1.0, 1.0, 1.2)),
    ("LeftLowerLeg", (-0.5, 0, 0.9), (1.0, 1.0, 1.0)),
    ("LeftFoot", (-0.5, 0, 0.2), (1.0, 1.0, 0.4)),
    ("RightUpperLeg", (0.5, 0, 2.0), (1.0, 1.0, 1.2)),
    ("RightLowerLeg", (0.5, 0, 0.9), (1.0, 1.0, 1.0)),
    ("RightFoot", (0.5, 0, 0.2), (1.0, 1.0, 0.4)),
]
for part, loc, dims in R15:
    box("R15_Ref_" + part, loc, (dims[0] * 0.98, dims[1] * 0.98, dims[2] * 0.98), M["skin"],
        "ODM_R15_Fit_References", bevel=0.06)

# ------------------------------------------------------------------- harness
S = 0.03  # strap thickness
# Main waist belt around LowerTorso, plus a second slimmer belt just above.
strap("Harness_Waist_Belt", ring_points(0, 0, 2.82, 1.05, 0.55, 32), (0, 0, 2.82), 0.30, 0.04,
      closed=True, axis_mask=(1, 1, 0))
strap("Harness_Upper_Belt", ring_points(0, 0, 3.18, 1.04, 0.545, 32), (0, 0, 3.18), 0.14, S,
      M["leather_dark"], closed=True, axis_mask=(1, 1, 0))
# Central buckle.
box("Harness_Buckle_Frame", (0, -0.6, 2.82), (0.36, 0.05, 0.34), M["brass"], "ODM_Harness", 0.03)
box("Harness_Belt_Buckle_Inset", (0, -0.625, 2.82), (0.24, 0.02, 0.22), M["leather_dark"], "ODM_Harness", 0.01)
cyl("Harness_Belt_Buckle_Pin", (0, -0.64, 2.82), 0.018, 0.3, M["steel"], "ODM_Harness", rot=(0, 0, 0))

# Shoulder straps: front of belt, over the shoulders, down to the back.
for side, sx in (("L", -1), ("R", 1)):
    x = 0.55 * sx
    pts = [(0.42 * sx, -0.555, 2.98), (x, -0.545, 3.55), (x * 1.08, -0.545, 4.15),
           (x * 1.12, -0.36, 4.62), (x * 1.12, 0.0, 4.64), (x * 1.12, 0.36, 4.62),
           (x * 1.08, 0.545, 4.15), (x, 0.545, 3.55), (0.42 * sx, 0.555, 2.98)]
    strap("Harness_Shoulder_Strap_" + side, pts, (x, 0, 3.7), 0.2, S)
    box("Harness_Shoulder_Pad_" + side, (x * 1.12, 0.0, 4.655), (0.3, 0.42, 0.03), M["leather_dark"],
        "ODM_Harness", 0.012)

# Chest strap across the front and back, with buckles where it crosses the shoulder straps.
strap("Harness_Chest_Strap_Front", [(-1.0, -0.545, 4.0), (0, -0.55, 4.02), (1.0, -0.545, 4.0)],
      (0, 0, 4.0), 0.16, S, axis_mask=(0, 1, 0))
strap("Harness_Back_Strap", [(-1.0, 0.545, 3.75), (0, 0.55, 3.77), (1.0, 0.545, 3.75)],
      (0, 0, 3.75), 0.16, S, axis_mask=(0, 1, 0))
for side, sx in (("L", -1), ("R", 1)):
    box("Harness_Chest_Buckle_" + side, (0.6 * sx, -0.59, 4.01), (0.2, 0.03, 0.2), M["steel"], "ODM_Harness", 0.02)
    bolt("Harness_Chest_Rivet_" + side, (0.6 * sx, -0.61, 4.01), (0, -1, 0), 0.03, col="ODM_Harness")

# Thigh straps: the signature wrapped straps around each UpperLeg.
for side, sx in (("L", -1), ("R", 1)):
    cx = 0.5 * sx
    for i, z in enumerate((2.3, 1.95, 1.6)):
        strap(f"Harness_Thigh_Band_{side}_{i + 1}", ring_points(cx, 0, z - 0.04 * i * 0, 0.54, 0.54, 28),
              (cx, 0, z), 0.12, S, closed=True, axis_mask=(1, 1, 0))
    # Outer-thigh connector strap from belt down through the bands.
    strap("Harness_Thigh_Connector_" + side,
          [(0.98 * sx, -0.2, 2.7), (1.05 * sx, -0.15, 2.3), (1.05 * sx, -0.1, 1.95), (1.05 * sx, -0.05, 1.55)],
          (cx, 0, 2.0), 0.13, S, M["leather_dark"], axis_mask=(1, 1, 0))
    # Front diagonal strap from belt buckle side down the front of the thigh.
    strap("Harness_Thigh_Front_" + side,
          [(0.3 * sx, -0.555, 2.66), (0.45 * sx, -0.555, 2.3), (0.55 * sx, -0.555, 1.9), (0.62 * sx, -0.555, 1.55)],
          (cx, 0, 2.0), 0.11, S, axis_mask=(1, 1, 0))
    for z in (2.3, 1.95, 1.6):
        box(f"Harness_Thigh_Buckle_{side}_{z}", (1.08 * sx, -0.08, z), (0.04, 0.12, 0.13), M["steel"],
            "ODM_Harness", 0.012)

# ------------------------------------------------------- back unit with reels
# Layout follows the owner's reference picture: a dark central unit on the
# lower back carrying two flared cable reels, curved arms reaching forward to
# the launcher units with wooden grips, and struts down to the two olive blade
# boxes, each topped by a long gas cylinder.
M["dark"] = material("Dark_Engine_Metal", (0.035, 0.037, 0.04), 0.8, 0.45)
M["olive"] = material("Olive_Blade_Box", (0.30, 0.30, 0.22), 0.3, 0.55)
M["olive_dark"] = material("Olive_Blade_Box_Dark", (0.20, 0.20, 0.15), 0.3, 0.6)
M["wood"] = material("Wood_Grip", (0.30, 0.14, 0.06), 0.0, 0.45)
M["rust"] = material("Reel_Rim_Bronze", (0.32, 0.20, 0.12), 0.8, 0.4)
M["tank"] = material("Gas_Tank_Grey", (0.62, 0.63, 0.65), 0.9, 0.3)

BU = Vector((0, 0.84, 2.95))
box("BackUnit_Mount_Plate", (0, 0.6, 2.92), (0.72, 0.08, 0.42), M["gunmetal"], "ODM_Back_Unit", 0.02)
box("BackUnit_Core", BU, (0.6, 0.36, 0.6), M["dark"], "ODM_Back_Unit", 0.07)
box("BackUnit_Back_Cover", BU + Vector((0, 0.19, 0)), (0.48, 0.03, 0.48), M["gunmetal"], "ODM_Back_Unit", 0.02)
for k, (dx, dz) in enumerate(((-1, -1), (-1, 1), (1, -1), (1, 1))):
    bolt(f"Fastener_BackUnit_{k}", BU + Vector((0.19 * dx, 0.21, 0.19 * dz)), (0, 1, 0))

for side, sx in (("Left", -1), ("Right", 1)):
    d = Vector((0.75 * sx, 0.45, 0.4)).normalized()
    rot = d.to_track_quat("Z", "Y").to_euler()
    base = BU + Vector((0.3 * sx, 0.05, 0.08))
    cone(f"{side}_Reel_Bell", base + d * 0.12, 0.1, 0.27, 0.24, M["gunmetal"], "ODM_Back_Unit", rot=rot)
    drum_c = base + d * 0.3
    cyl(f"{side}_Reel_Drum", drum_c, 0.33, 0.12, M["dark"], "ODM_Back_Unit", rot=rot)
    torus(f"{side}_Reel_Rim", drum_c + d * 0.06, 0.32, 0.03, M["rust"], "ODM_Back_Unit", rot=rot)
    cyl(f"{side}_Reel_Hub", drum_c + d * 0.07, 0.07, 0.06, M["brass"], "ODM_Back_Unit", rot=rot)
    # spokes across the open face of the reel
    q = d.to_track_quat("Z", "Y")
    for k in range(6):
        a = k * math.pi / 3
        local = Vector((math.cos(a), math.sin(a), 0))
        p = drum_c + d * 0.065 + (q @ local) * 0.17
        spoke = box(f"{side}_Reel_Spoke_{k}", p, (0.3, 0.035, 0.02), M["steel"], "ODM_Back_Unit", 0.005)
        spoke.rotation_euler = (q @ Matrix.Rotation(a, 3, "Z").to_quaternion()).to_euler()
    # Curved arm from the back unit forward to the launcher unit at the hip front.
    lx, ly, lz = 0.98 * sx, -0.84, 2.95
    tube(f"{side}_Launcher_Arm", [(0.3 * sx, 0.72, 2.9), (0.8 * sx, 0.5, 2.95), (1.06 * sx, 0.0, 2.97),
                                  (lx, ly + 0.25, lz)], 0.045, M["gunmetal"], f"ODM_{side}_Housing")
    tube(f"{side}_Launcher_Arm_Brace", [(0.3 * sx, 0.72, 2.78), (0.78 * sx, 0.5, 2.82), (1.03 * sx, 0.05, 2.85),
                                        (lx, ly + 0.25, lz - 0.08)], 0.025, M["gunmetal"], f"ODM_{side}_Housing")
    box(f"{side}_Launcher_Arm_Elbow", (1.0 * sx, 0.25, 2.92), (0.12, 0.16, 0.2), M["dark"], f"ODM_{side}_Housing", 0.03)
    # Launcher unit with wooden grip panel.
    box(f"ODM_{side}_Main_Casing", (lx, ly, lz), (0.2, 0.46, 0.25), M["dark"], f"ODM_{side}_Housing", 0.05)
    box(f"Handle_{side}_Grip", (lx + 0.115 * sx, ly + 0.02, lz - 0.005), (0.05, 0.36, 0.2), M["wood"],
        "ODM_Handles", 0.02)
    for k in range(3):
        box(f"{side}_Grip_Groove_{k}", (lx + 0.142 * sx, ly - 0.08 + 0.09 * k, lz), (0.008, 0.015, 0.16),
            M["leather_dark"], "ODM_Handles", 0)
    box(f"{side}_Launcher_Front_Block", (lx, ly - 0.27, lz), (0.18, 0.1, 0.2), M["gunmetal"], f"ODM_{side}_Housing",
        0.03)
    cyl(f"ODM_{side}_Launcher_Muzzle", (lx, ly - 0.36, lz + 0.02), 0.055, 0.1, M["steel"], f"ODM_{side}_Housing",
        rot=(math.pi / 2, 0, 0))
    torus(f"{side}_Muzzle_Ring", (lx, ly - 0.41, lz + 0.02), 0.06, 0.012, M["brass"], "ODM_Cable_Guides",
          rot=(math.pi / 2, 0, 0))
    bolt(f"Fastener_{side}_Launcher_Top", (lx, ly + 0.1, lz + 0.13), (0, 0, 1))

# ------------------------------------------------- blade boxes + gas cylinders
for side, sx in (("Left", -1), ("Right", 1)):
    bx, by, bz = 1.32 * sx, 0.1, 1.5
    L, H, W = 2.3, 0.48, 0.42  # long boxes, as in the reference
    T = L - 0.3  # gas cylinder body length
    box(f"Blade_{side}_Cassette_Shell", (bx, by, bz), (W, L, H), M["olive"], "ODM_Blade_Cassettes", 0.04)
    box(f"{side}_Box_Base_Rail", (bx, by, bz - H / 2 - 0.02), (W - 0.06, L - 0.1, 0.05), M["olive_dark"],
        "ODM_Blade_Cassettes", 0.015)
    # Front block with blade slots and protruding hilts.
    fy = by - L / 2 - 0.1
    box(f"{side}_Box_Front_Block", (bx, fy, bz), (W + 0.02, 0.22, H + 0.04), M["olive_dark"],
        "ODM_Blade_Cassettes", 0.03)
    for col_i, xo in enumerate((-0.09, 0.09)):
        for row in range(4):
            z = bz - 0.16 + row * 0.105
            box(f"{side}_Box_Slot_{col_i}_{row}", (bx + xo, fy - 0.11, z), (0.12, 0.02, 0.07), M["black"],
                "ODM_Blade_Cassettes", 0)
            box(f"{side}_Blade_Hilt_{col_i}_{row}", (bx + xo, fy - 0.2, z), (0.035, 0.18, 0.045), M["gunmetal"],
                "ODM_Blades", 0.008)
            box(f"{side}_Blade_Hilt_Tip_{col_i}_{row}", (bx + xo, fy - 0.29, z), (0.09, 0.03, 0.055), M["steel"],
                "ODM_Blades", 0.008)
    # Side vent grille on the outer face.
    gx = bx + (W / 2 + 0.005) * sx
    box(f"{side}_Box_Vent_Recess", (gx, by + 0.05, bz - 0.02), (0.012, 1.0, 0.24), M["black"],
        "ODM_Blade_Cassettes", 0)
    for k in range(14):
        box(f"{side}_Box_Vent_Louver_{k}", (gx + 0.01 * sx, by - 0.405 + k * 0.07, bz - 0.02), (0.02, 0.022, 0.22),
            M["olive_dark"], "ODM_Blade_Cassettes", 0.004)
    # Gas cylinder on top with domed ends, collars and valve.
    cz = bz + H / 2 + 0.15
    can_rot = (math.pi / 2, 0, 0)
    cyl(f"Gas_{side}_Bottle", (bx, by + 0.05, cz), 0.15, T, M["tank"], "ODM_Gas_Canisters", rot=can_rot, bevel=0.0)
    dome(f"Gas_{side}_Cap_Front", (bx, by + 0.05 - T / 2, cz), 0.15, 0.09, M["tank"], "ODM_Gas_Canisters", rot=can_rot)
    dome(f"Gas_{side}_Cap_Back", (bx, by + 0.05 + T / 2, cz), 0.15, 0.09, M["tank"], "ODM_Gas_Canisters", rot=can_rot)
    cyl(f"Gas_{side}_Valve", (bx, by + 0.05 - T / 2 - 0.12, cz), 0.045, 0.12, M["brass"], "ODM_Gas_Canisters", rot=can_rot)
    cyl(f"Gas_{side}_Valve_Knob", (bx, by + 0.05 - T / 2 - 0.14, cz + 0.07), 0.035, 0.03, M["black"], "ODM_Gas_Canisters")
    # Clamping bands around box and cylinder.
    for k, yb in enumerate((by - 0.32 * L, by - 0.05 * L, by + 0.2 * L, by + 0.4 * L)):
        box(f"{side}_Box_Clamp_{k}", (bx, yb, bz + 0.12), (W + 0.04, 0.07, H + 0.38), M["dark"], "ODM_Fasteners", 0.02)
        bolt(f"Fastener_{side}_Clamp_{k}", (bx + (W / 2 + 0.03) * sx, yb, bz + 0.12), (sx, 0, 0))
    # Strut from the back unit down to the box, and the gas line back up.
    tube(f"{side}_Box_Strut", [(0.18 * sx, 0.82, 2.66), (0.75 * sx, 0.75, 2.35), (1.15 * sx, 0.68, 2.08),
                               (bx, 0.62, cz + 0.12)], 0.032, M["gunmetal"], f"ODM_{side}_Housing")
    tube(f"CableGuide_{side}_Visible_Run", [(bx, by + 0.05 - T / 2 - 0.2, cz + 0.02), (bx - 0.05 * sx, by - 0.5, cz + 0.45),
                                            (0.95 * sx, 0.45, 2.75), (0.3 * sx, BU.y + 0.05, 2.75)], 0.018,
         M["black"], "ODM_Cable_Guides")
    # Leather hanger from belt to the box.
    strap(f"Harness_Box_Hanger_{side}", [(1.03 * sx, 0.12, 2.68), (1.1 * sx, 0.14, 2.3), (1.12 * sx, 0.15, 1.95)],
          (0.5 * sx, 0, 2.3), 0.1, S, M["leather_dark"], axis_mask=(1, 1, 0))

# Cables and pipes are built as curves; convert them to real meshes so the
# geometry QA and FBX export scripts include them.
bpy.ops.object.select_all(action="DESELECT")
curves = [o for o in scene.objects if o.type == "CURVE"]
for o in curves:
    o.select_set(True)
if curves:
    bpy.context.view_layer.objects.active = curves[0]
    bpy.ops.object.convert(target="MESH")
bpy.ops.object.select_all(action="DESELECT")

# ------------------------------------------------------- presentation setup
bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 0, 0))
floor = bpy.context.object
floor.name = "Presentation_Floor"
floor.data.materials.append(material("Studio_Floor", (0.05, 0.055, 0.06), 0, 0.9))
floor.hide_select = True

world = scene.world or bpy.data.worlds.new("World")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.08, 0.085, 0.095, 1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.6

for name, loc, energy, size in (("Key_Light", (5, -7, 9), 1600, 6), ("Rim_Light", (-6, 6, 7), 900, 5),
                                ("Fill_Light", (-6, -5, 3), 400, 6)):
    bpy.ops.object.light_add(type="AREA", location=loc)
    light = bpy.context.object
    light.name = name
    light.data.energy = energy
    light.data.size = size
    light.rotation_euler = (Vector((0, 0, 2.8)) - light.location).to_track_quat("-Z", "Y").to_euler()

bpy.ops.object.camera_add(location=(6.5, -9.5, 5.2))
cam = bpy.context.object
cam.name = "ODM_v2_Camera"
cam.data.lens = 60
cam.rotation_euler = (Vector((0, 0, 2.4)) - cam.location).to_track_quat("-Z", "Y").to_euler()
scene.camera = cam
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = 1400
scene.render.resolution_y = 1400

gear = [o for o in scene.objects if o.users_collection[0].name.startswith("ODM_")
        and o.users_collection[0].name != "ODM_R15_Fit_References"]
print(f"ODM v2 built: {len(gear)} gear objects in {len(COLLECTION_NAMES)} collections. "
      "Check fit on a genuine R15 avatar before export.")
