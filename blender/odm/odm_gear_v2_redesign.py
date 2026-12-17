"""
ODM gear v2 redesign (see docs/odm-anime-accurate-roblox-redesign.md).

Run in Blender 4.2+ (tested on 5.3) from the Scripting workspace. Builds a NEW
scene; it does not touch the old blockout scripts.

Units: 1 Blender unit = 1 Roblox stud. -Y is the character's front, +Z is up.

The R15 figure in ODM_R15_Fit_References uses standard blocky R15 part sizes
as a fitting guide. It is NOT the genuine Roblox avatar mesh: before export,
import a real R15 avatar from Studio and check the fit against it.

Gear is built as separate objects in the collections the brief asks for:
harness straps, hip reel housings with grapple launchers, back engine unit,
gas canisters with valves and pipes, blade cassettes with spare blades,
handles with blades, cables and fasteners.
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
box("Harness_Belt_Buckle_Frame", (0, -0.6, 2.82), (0.36, 0.05, 0.34), M["brass"], "ODM_Fasteners", 0.03)
box("Harness_Belt_Buckle_Inset", (0, -0.625, 2.82), (0.24, 0.02, 0.22), M["leather_dark"], "ODM_Harness", 0.01)
cyl("Harness_Belt_Buckle_Pin", (0, -0.64, 2.82), 0.018, 0.3, M["steel"], "ODM_Fasteners", rot=(0, 0, 0))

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
    box("Harness_Chest_Buckle_" + side, (0.6 * sx, -0.59, 4.01), (0.2, 0.03, 0.2), M["steel"], "ODM_Fasteners", 0.02)
    bolt("Fastener_Chest_Rivet_" + side, (0.6 * sx, -0.61, 4.01), (0, -1, 0), 0.03)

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
            "ODM_Fasteners", 0.012)

# ------------------------------------------------------------- back engine unit
BY = 0.74
box("BackUnit_Mount_Plate", (0, 0.6, 2.95), (1.0, 0.06, 0.5), M["gunmetal"], "ODM_Back_Unit", 0.03)
box("BackUnit_Body", (0, BY, 2.98), (0.9, 0.34, 0.62), M["paint"], "ODM_Back_Unit", 0.09)
box("BackUnit_Top_Cover", (0, BY, 3.31), (0.78, 0.3, 0.08), M["gunmetal"], "ODM_Back_Unit", 0.03)
cyl("BackUnit_Fan_Housing", (0, BY + 0.19, 2.98), 0.25, 0.08, M["gunmetal"], "ODM_Back_Unit", rot=(math.pi / 2, 0, 0))
cyl("BackUnit_Fan_Hub", (0, BY + 0.24, 2.98), 0.06, 0.06, M["brass"], "ODM_Back_Unit", rot=(math.pi / 2, 0, 0))
for k in range(8):
    a = k * math.pi / 4
    blade = box(f"BackUnit_Fan_Vane_{k}", (0.13 * math.cos(a), BY + 0.235, 2.98 + 0.13 * math.sin(a)),
                (0.2, 0.012, 0.05), M["steel"], "ODM_Back_Unit", 0.004, rot=(0.35, a, 0))
    blade.rotation_euler = (0, -a, 0)
torus("BackUnit_Fan_Rim", (0, BY + 0.235, 2.98), 0.25, 0.02, M["steel"], "ODM_Back_Unit", rot=(math.pi / 2, 0, 0))
for sx in (-1, 1):
    box(f"BackUnit_Side_Fin_{sx}", (0.47 * sx, BY, 2.98), (0.05, 0.28, 0.5), M["gunmetal"], "ODM_Back_Unit", 0.015)
    for z in (2.75, 3.2):
        bolt(f"Fastener_BackUnit_{sx}_{z}", (0.38 * sx, BY + 0.175, z), (0, 1, 0))

# ------------------------------------------------- hip reel housings + launchers
# Housings sit at the back corners of the hips, behind the arm line (arm depth
# is y -0.5..0.5), so hanging arms do not pass through them.
for side, sx in (("Left", -1), ("Right", 1)):
    col = f"ODM_{side}_Housing"
    hx, hy, hz = 0.9 * sx, 0.78, 2.88
    box(f"{side}_Housing_Bracket", (0.6 * sx, 0.62, hz), (0.3, 0.1, 0.3), M["gunmetal"], col, 0.02)
    box(f"{side}_Housing_Casing", (hx, hy, hz), (0.34, 0.5, 0.56), M["paint"], col, 0.08)
    box(f"{side}_Housing_Top_Plate", (hx, hy, hz + 0.3), (0.3, 0.42, 0.05), M["gunmetal"], col, 0.02)
    box(f"{side}_Housing_Back_Panel", (hx, hy + 0.26, hz), (0.26, 0.03, 0.42), M["gunmetal"], col, 0.015)
    # Cable reel drum on the outside face.
    cyl(f"{side}_Reel_Drum", (hx + 0.2 * sx, hy, hz + 0.04), 0.22, 0.1, M["steel"], col, rot=(0, math.pi / 2, 0))
    cyl(f"{side}_Reel_Cover", (hx + 0.26 * sx, hy, hz + 0.04), 0.18, 0.04, M["gunmetal"], col,
        rot=(0, math.pi / 2, 0))
    cyl(f"{side}_Reel_Hub", (hx + 0.29 * sx, hy, hz + 0.04), 0.05, 0.04, M["brass"], col, rot=(0, math.pi / 2, 0))
    for k in range(6):
        a = k * math.pi / 3
        bolt(f"Fastener_{side}_Reel_{k}", (hx + 0.285 * sx, hy + 0.13 * math.cos(a), hz + 0.04 + 0.13 * math.sin(a)),
             (sx, 0, 0), 0.018)
    # Grapple launcher on the lower outside of the housing, pointing forward and slightly out.
    lx, lz = 1.12 * sx, 2.62
    yaw = -0.12 * sx
    launch_rot = (math.pi / 2, 0, yaw)
    box(f"{side}_Launcher_Body", (lx, 0.42, lz), (0.2, 0.42, 0.2), M["gunmetal"], col, 0.05, rot=(0, 0, yaw))
    cyl(f"{side}_Launcher_Barrel", (lx + 0.03 * sx, 0.08, lz), 0.075, 0.32, M["steel"], col, rot=launch_rot)
    cone(f"{side}_Launcher_Muzzle", (lx + 0.045 * sx, -0.11, lz), 0.075, 0.1, 0.08, M["gunmetal"], col,
         rot=launch_rot)
    cone(f"{side}_Anchor_Hook_Tip", (lx + 0.055 * sx, -0.19, lz), 0.05, 0.0, 0.12, M["blade"], col, rot=launch_rot)
    torus(f"{side}_Launcher_Guide_Ring", (lx + 0.02 * sx, 0.18, lz), 0.095, 0.015, M["brass"], "ODM_Cable_Guides",
          rot=launch_rot)
    tube(f"{side}_Cable_Reel_To_Launcher", [(hx + 0.2 * sx, hy - 0.15, hz - 0.12), (lx, 0.62, lz + 0.05),
                                            (lx, 0.45, lz)], 0.014, M["cable"], "ODM_Cable_Guides")
    tube(f"{side}_Gas_Pipe_Back_To_Housing", [(0.42 * sx, BY + 0.05, 3.15), (0.6 * sx, BY + 0.1, 3.3),
                                               (hx, hy, hz + 0.32)], 0.028, M["brass"], "ODM_Cable_Guides")

# ------------------------------------------- blade cassettes + gas canisters
for side, sx in (("Left", -1), ("Right", 1)):
    bx = 1.34 * sx
    tilt = 0.32  # back end hangs lower
    rot = (tilt, 0, 0)
    cy, cz = 0.22, 1.5
    box(f"{side}_Blade_Cassette_Body", (bx, cy, cz), (0.34, 1.6, 0.44), M["paint"], "ODM_Blade_Cassettes", 0.05,
        rot=rot)
    box(f"{side}_Blade_Cassette_Lid", (bx, cy - 0.02, cz + 0.24), (0.3, 1.5, 0.06), M["gunmetal"],
        "ODM_Blade_Cassettes", 0.02, rot=rot)
    box(f"{side}_Blade_Cassette_Outer_Plate", (bx + 0.18 * sx, cy, cz), (0.03, 1.4, 0.34), M["gunmetal"],
        "ODM_Blade_Cassettes", 0.015, rot=rot)
    # Strap hanger from belt to cassette.
    strap(f"Harness_Cassette_Hanger_{side}", [(1.02 * sx, 0.1, 2.68), (1.12 * sx, 0.12, 2.3),
                                              (1.18 * sx, 0.15, 1.9)], (0.5 * sx, 0, 2.4), 0.1, S,
          M["leather_dark"], axis_mask=(1, 1, 0))
    # Spare blade tips visible at the front slot (4 per side, two columns).
    fwd = Vector((0, -math.cos(tilt), math.sin(tilt)))
    front = Vector((bx, cy, cz)) + fwd * 0.82
    for i in range(4):
        off = Vector(((-0.075 + 0.05 * i) * sx, 0, 0))
        box(f"{side}_Spare_Blade_{i + 1}", front + off + fwd * 0.03, (0.02, 0.12, 0.3), M["blade"], "ODM_Blades",
            0.004, rot=rot)
    # Locking latch.
    box(f"{side}_Cassette_Latch", Vector((bx + 0.19 * sx, cy, cz)) + fwd * 0.55, (0.03, 0.12, 0.14),
        M["brass"], "ODM_Fasteners", 0.01, rot=rot)
    # Gas canister along the top-outer edge.
    up = Vector((0, math.sin(tilt), math.cos(tilt)))
    can_c = Vector((bx + 0.02 * sx, cy, cz)) + up * 0.42
    can_rot = (math.pi / 2 + tilt, 0, 0)
    cyl(f"{side}_Gas_Canister", can_c, 0.16, 1.0, M["steel"], "ODM_Gas_Canisters", rot=can_rot, bevel=0.0)
    dome(f"{side}_Gas_Canister_Cap_Front", can_c + fwd * 0.5, 0.16, 0.1, M["steel"], "ODM_Gas_Canisters",
         rot=can_rot)
    dome(f"{side}_Gas_Canister_Cap_Back", can_c - fwd * 0.5, 0.16, 0.1, M["steel"], "ODM_Gas_Canisters",
         rot=can_rot)
    for t in (-0.32, 0.0, 0.32):
        cyl(f"{side}_Gas_Canister_Collar_{t}", can_c + fwd * t, 0.168, 0.04, M["gunmetal"], "ODM_Gas_Canisters",
            rot=can_rot, bevel=0.005)
    valve = can_c + fwd * 0.64
    cyl(f"{side}_Gas_Valve", valve, 0.05, 0.12, M["brass"], "ODM_Gas_Canisters", rot=can_rot)
    cyl(f"{side}_Gas_Valve_Knob", valve + Vector((0, 0, 0.08)), 0.04, 0.03, M["black"], "ODM_Gas_Canisters")
    tube(f"{side}_Gas_Pipe_Canister_To_Housing", [valve + fwd * 0.05, valve + Vector((0, -0.1, 0.35)),
                                                   Vector((1.12 * sx, 0.55, 2.62))], 0.022, M["brass"],
         "ODM_Cable_Guides")
    # Mount clamp between canister and cassette.
    for t in (-0.3, 0.3):
        box(f"{side}_Canister_Clamp_{t}", Vector((bx + 0.02 * sx, cy, cz)) + up * 0.25 + fwd * t,
            (0.1, 0.06, 0.12), M["gunmetal"], "ODM_Fasteners", 0.01, rot=rot)

# ---------------------------------------------------------- handles + blades
for side, sx in (("Left", -1), ("Right", 1)):
    hx, hz = 1.5 * sx, 2.25
    box(f"{side}_Handle_Body", (hx, -0.42, hz + 0.18), (0.16, 0.55, 0.16), M["gunmetal"], "ODM_Handles", 0.04)
    cyl(f"{side}_Handle_Grip", (hx, -0.3, hz - 0.02), 0.075, 0.38, M["leather_dark"], "ODM_Handles",
        rot=(0.25, 0, 0))
    for k in range(4):
        torus(f"{side}_Handle_Grip_Wrap_{k}", (hx, -0.3 - 0.02 * k, hz + 0.1 - 0.08 * k), 0.078, 0.008,
              M["leather"], "ODM_Handles", rot=(0.25, 0, 0))
    box(f"{side}_Handle_Trigger", (hx, -0.47, hz + 0.02), (0.04, 0.05, 0.14), M["steel"], "ODM_Handles", 0.01,
        rot=(-0.3, 0, 0))
    torus(f"{side}_Handle_Trigger_Guard", (hx, -0.45, hz + 0.04), 0.1, 0.012, M["steel"], "ODM_Handles",
          rot=(0, math.pi / 2, 0))
    box(f"{side}_Handle_Blade_Socket", (hx, -0.74, hz + 0.18), (0.12, 0.12, 0.2), M["steel"], "ODM_Handles", 0.02)
    # Blade: long, thin, with a slanted tip and segment break lines.
    blade_len = 2.4
    me = bpy.data.meshes.new(f"{side}_Blade")
    bm = bmesh.new()
    y0, y1, h = -0.8, -0.8 - blade_len, 0.2
    prof = [(y0, hz + 0.08), (y0, hz + 0.08 + h), (y1 + 0.25, hz + 0.08 + h), (y1, hz + 0.08 + 0.05)]
    vs = []
    for xoff in (-0.012, 0.012):
        vs.append([bm.verts.new((hx + xoff, y, z)) for y, z in prof])
    bm.faces.new(vs[0])
    bm.faces.new(list(reversed(vs[1])))
    for i in range(4):
        bm.faces.new((vs[0][i], vs[1][i], vs[1][(i + 1) % 4], vs[0][(i + 1) % 4]))
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    blade = bpy.data.objects.new(f"{side}_Blade", me)
    scene.collection.objects.link(blade)
    finish(blade, M["blade"], "ODM_Blades", smooth=False)
    for k in range(1, 7):
        y = y0 - k * 0.3
        box(f"{side}_Blade_Segment_Line_{k}", (hx, y, hz + 0.08 + h / 2), (0.028, 0.008, h * 0.96), M["gunmetal"],
            "ODM_Blades", 0)

# ------------------------------------------------- ready pose for the arms
# Arms swing forward 50 degrees at the shoulder, the ODM "blades drawn" stance.
# This pose only moves the reference arms and the hand-held parts; the worn gear
# does not move. In Roblox this is an animation pose, not a rig change.
ARM_SWING = math.radians(50)
for side, sx in (("Left", -1), ("Right", 1)):
    pivot = Vector((1.5 * sx, 0, 4.5))
    rot = Matrix.Rotation(-ARM_SWING, 4, "X")
    xform = Matrix.Translation(pivot) @ rot @ Matrix.Translation(-pivot)
    held = [o for o in scene.objects
            if o.name.startswith((f"{side}_Handle", f"{side}_Blade_Segment")) or o.name == f"{side}_Blade"
            or o.name in (f"R15_Ref_{side}UpperArm", f"R15_Ref_{side}LowerArm", f"R15_Ref_{side}Hand")]
    for o in held:
        o.matrix_world = xform @ o.matrix_world
    # Control cable from the back of the handle to the hip housing.
    start = xform @ Vector((1.5 * sx, -0.16, 2.45))
    tube(f"{side}_Handle_Control_Cable", [start, start + Vector((0, 0.35, -0.35)),
                                          Vector((1.1 * sx, 0.55, 2.75))], 0.014, M["black"], "ODM_Cable_Guides")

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
cam.rotation_euler = (Vector((0, 0, 2.9)) - cam.location).to_track_quat("-Z", "Y").to_euler()
scene.camera = cam
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = 1400
scene.render.resolution_y = 1400

gear = [o for o in scene.objects if o.users_collection[0].name.startswith("ODM_")
        and o.users_collection[0].name != "ODM_R15_Fit_References"]
print(f"ODM v2 built: {len(gear)} gear objects in {len(COLLECTION_NAMES)} collections. "
      "Check fit on a genuine R15 avatar before export.")
