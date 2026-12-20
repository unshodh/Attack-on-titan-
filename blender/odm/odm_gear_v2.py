"""
ODM gear v2 - Blender build script.

Builds the omni-directional mobility gear around a stand-in Roblox R15
mannequin, renders review images, writes per-piece weld offsets, and exports
an FBX for the Roblox Studio 3D Importer.

Run (Blender as a Python module, or inside Blender):
    python blender/odm/odm_gear_v2.py                # build, render, export
    python blender/odm/odm_gear_v2.py --skip-render  # build and export only
    python blender/odm/odm_gear_v2.py --only closeup # render a single view

Conventions
-----------
* 1 Blender unit = 1 Roblox stud.
* All gear is authored in Roblox space (Y up, -Z = front of the character,
  +X = the character's right) and converted to Blender space (Z up,
  character facing -Y) with R2B below.
* Each gear piece is one object with one material, named
  <R15BodyPart>_<Piece>, e.g. "LowerTorso_BladeBox_L". Its origin is the
  centre of its bounding box, which is where Roblox puts a MeshPart's
  position, so the JSON offsets can be used directly as weld C0 values.
* The mannequin lives in its own collection and is never exported.
"""

import json
import math
import os
import sys

import bpy  # noqa: I001  (bpy must be imported before bmesh when run as a module)
import bmesh
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
EXPORT_DIR = os.path.join(REPO, "assets", "odm", "export")
REVIEW_DIR = os.path.join(REPO, "assets", "odm", "review")
SOURCE_DIR = os.path.join(REPO, "assets", "odm", "source")
FBX_PATH = os.path.join(EXPORT_DIR, "AOT_ODMGear_v2.fbx")
BLEND_PATH = os.path.join(SOURCE_DIR, "AOT_ODMGear_v2.blend")
OFFSETS_PATH = os.path.join(EXPORT_DIR, "odm_gear_v2_offsets.json")

ARGS = sys.argv[1:]
if "--" in ARGS:
    ARGS = ARGS[ARGS.index("--") + 1:]
SKIP_RENDER = "--skip-render" in ARGS
ONLY = ARGS[ARGS.index("--only") + 1] if "--only" in ARGS else None
SAMPLES = int(ARGS[ARGS.index("--samples") + 1]) if "--samples" in ARGS else 48

PI = math.pi

# ---------------------------------------------------------------------------
# Space conversion: Roblox (x, y, z) -> Blender (-x, z, y). Proper rotation.
# ---------------------------------------------------------------------------
R2B = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
B2R = R2B.inverted()


def ang(rx=0.0, ry=0.0, rz=0.0):
    """Same order as Roblox CFrame.Angles(rx, ry, rz)."""
    return Matrix.Rotation(rx, 4, "X") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rz, 4, "Z")


def cf(x=0.0, y=0.0, z=0.0, rx=0.0, ry=0.0, rz=0.0):
    return Matrix.Translation((x, y, z)) @ ang(rx, ry, rz)


def look_cf(p0, p1, up=(0, 1, 0)):
    """Frame at the midpoint of p0-p1 whose local Z runs from p1 to p0."""
    p0, p1 = Vector(p0), Vector(p1)
    zax = (p0 - p1).normalized()
    upv = Vector(up)
    if abs(zax.dot(upv)) > 0.95:
        upv = Vector((1, 0, 0))
    xax = upv.cross(zax).normalized()
    yax = zax.cross(xax).normalized()
    m = Matrix((xax, yax, zax)).transposed().to_4x4()
    m.translation = (p0 + p1) / 2
    return m, (p0 - p1).length


# ---------------------------------------------------------------------------
# Stand-in R15 body (Roblox default "blocky" R15 part sizes, scale 1).
# Centres are in Roblox world space with the feet on y = 0.
# ---------------------------------------------------------------------------
R15 = {
    "Head": ((0.0, 5.31, 0.0), (1.2, 1.2, 1.2)),
    "UpperTorso": ((0.0, 3.91, 0.0), (2.0, 1.6, 1.0)),
    "LowerTorso": ((0.0, 2.91, 0.0), (2.0, 0.4, 1.0)),
}
for side, sx in (("Left", -1), ("Right", 1)):
    R15[side + "UpperArm"] = ((sx * 1.5, 4.1255, 0.0), (1.0, 1.169, 1.0))
    R15[side + "LowerArm"] = ((sx * 1.5, 3.015, 0.0), (1.0, 1.052, 1.0))
    R15[side + "Hand"] = ((sx * 1.5, 2.339, 0.0), (1.0, 0.3, 1.0))
    R15[side + "UpperLeg"] = ((sx * 0.5, 2.1015, 0.0), (1.0, 1.217, 1.0))
    R15[side + "LowerLeg"] = ((sx * 0.5, 0.8965, 0.0), (1.0, 1.193, 1.0))
    R15[side + "Foot"] = ((sx * 0.5, 0.15, 0.0), (1.0, 0.3, 1.0))

SIDES = ((-1, "L", "Left"), (1, "R", "Right"))

# ---------------------------------------------------------------------------
# Scene reset
# ---------------------------------------------------------------------------
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
scene.unit_settings.scale_length = 1.0

gear_col = bpy.data.collections.new("ODM_Gear_v2")
body_col = bpy.data.collections.new("R15_Mannequin_NOT_EXPORTED")
cutter_col = bpy.data.collections.new("Cutters")
stage_col = bpy.data.collections.new("Stage_NOT_EXPORTED")
for c in (gear_col, body_col, cutter_col, stage_col):
    scene.collection.children.link(c)
cutter_col.hide_render = True
# cutters must stay visible to the depsgraph for the booleans to evaluate

# ---------------------------------------------------------------------------
# Materials
# ---------------------------------------------------------------------------


def make_material(name, color, metallic, roughness, rough_var=0.0, noise_scale=60.0,
                  stretch=(1.0, 1.0, 1.0), bump=0.0, coat=0.0):
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    m.diffuse_color = (*color, 1.0)
    m.metallic = metallic
    m.roughness = roughness
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if coat and "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat
        bsdf.inputs["Coat Roughness"].default_value = 0.2
    if rough_var or bump:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        mp = nt.nodes.new("ShaderNodeMapping")
        mp.inputs["Scale"].default_value = stretch
        nz = nt.nodes.new("ShaderNodeTexNoise")
        nz.inputs["Scale"].default_value = noise_scale
        nz.inputs["Detail"].default_value = 8.0
        nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
        nt.links.new(mp.outputs["Vector"], nz.inputs["Vector"])
        if rough_var:
            mr = nt.nodes.new("ShaderNodeMapRange")
            mr.inputs["To Min"].default_value = roughness - rough_var
            mr.inputs["To Max"].default_value = roughness + rough_var
            nt.links.new(nz.outputs["Fac"], mr.inputs["Value"])
            nt.links.new(mr.outputs["Result"], bsdf.inputs["Roughness"])
        if bump:
            bp = nt.nodes.new("ShaderNodeBump")
            bp.inputs["Strength"].default_value = bump
            bp.inputs["Distance"].default_value = 0.01
            nt.links.new(nz.outputs["Fac"], bp.inputs["Height"])
            nt.links.new(bp.outputs["Normal"], bsdf.inputs["Normal"])
    return m


# name: (blender material, roblox material, roblox Color3 0-255)
MATS = {
    "steel": (make_material("ODM_BrushedSteel", (0.5, 0.515, 0.54), 1.0, 0.34, rough_var=0.08,
                            noise_scale=40.0, stretch=(1.0, 1.0, 30.0), bump=0.03),
              "Metal", (176, 180, 186)),
    "gunmetal": (make_material("ODM_Gunmetal", (0.085, 0.09, 0.1), 1.0, 0.36, rough_var=0.05,
                               noise_scale=25.0, bump=0.02),
                 "Metal", (62, 65, 72)),
    "leather": (make_material("ODM_Leather", (0.1, 0.045, 0.02), 0.0, 0.55, rough_var=0.12,
                              noise_scale=90.0, bump=0.12, coat=0.15),
                "Leather", (96, 60, 36)),
    "blade": (make_material("ODM_BladeSteel", (0.86, 0.88, 0.9), 1.0, 0.1, rough_var=0.03,
                            noise_scale=30.0, stretch=(1.0, 1.0, 40.0)),
              "Metal", (214, 220, 226)),
}
MANNEQUIN_MAT = make_material("Mannequin_Matte", (0.11, 0.125, 0.16), 0.0, 0.7)
FLOOR_MAT = make_material("Stage_Floor", (0.12, 0.12, 0.13), 0.0, 0.6)

# ---------------------------------------------------------------------------
# Mesh primitives (built in local Roblox axes)
# ---------------------------------------------------------------------------


def bm_box(sx, sy, sz, taper_y=1.0, taper_x=1.0):
    """Box; the front (-Z) end is scaled by taper_x / taper_y."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        x, y, z = v.co
        fx, fy = (taper_x, taper_y) if z < 0 else (1.0, 1.0)
        v.co = Vector((x * sx * fx, y * sy * fy, z * sz))
    return bm


AXIS_ROT = {
    "Z": Matrix.Identity(4),
    "X": Matrix.Rotation(PI / 2, 4, "Y"),
    "Y": Matrix.Rotation(-PI / 2, 4, "X"),
}


def bm_lathe(profile, segs=24, axis="Z", closed=False):
    """Surface of revolution. profile = [(radius, z), ...] about local Z."""
    bm = bmesh.new()
    rings = []
    for r, z in profile:
        if r < 1e-6:
            rings.append([bm.verts.new((0.0, 0.0, z))])
        else:
            rings.append([bm.verts.new((r * math.cos(2 * PI * i / segs), r * math.sin(2 * PI * i / segs), z))
                          for i in range(segs)])
    pairs = list(zip(rings, rings[1:]))
    if closed:
        pairs.append((rings[-1], rings[0]))
    for a, b in pairs:
        if len(a) == 1 and len(b) == 1:
            continue
        if len(a) == 1 or len(b) == 1:
            tip, ring = (a[0], b) if len(a) == 1 else (b[0], a)
            for i in range(segs):
                bm.faces.new((tip, ring[i], ring[(i + 1) % segs]))
        else:
            for i in range(segs):
                bm.faces.new((a[i], a[(i + 1) % segs], b[(i + 1) % segs], b[i]))
    if not closed:
        for ring in (rings[0], rings[-1]):
            if len(ring) > 1:
                bm.faces.new(ring)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.transform(bm, matrix=AXIS_ROT[axis], verts=bm.verts)
    return bm


def bm_cyl(r, length, axis="Z", segs=24):
    return bm_lathe([(r, -length / 2), (r, length / 2)], segs, axis)


def bm_ring(r_out, r_in, depth, axis="Z", segs=32):
    d = depth / 2
    return bm_lathe([(r_out, -d), (r_out, d), (r_in, d), (r_in, -d)], segs, axis, closed=True)


def chaikin(points, normals, iterations=3, closed=False):
    pts = [Vector(p) for p in points]
    nrm = [Vector(n).normalized() for n in normals]
    for _ in range(iterations):
        np_, nn = [], []
        count = len(pts) if closed else len(pts) - 1
        if not closed:
            np_.append(pts[0])
            nn.append(nrm[0])
        for i in range(count):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            na, nb = nrm[i], nrm[(i + 1) % len(pts)]
            np_ += [a.lerp(b, 0.25), a.lerp(b, 0.75)]
            nn += [na.lerp(nb, 0.25).normalized(), na.lerp(nb, 0.75).normalized()]
        if not closed:
            np_.append(pts[-1])
            nn.append(nrm[-1])
        pts, nrm = np_, nn
    return pts, nrm


def bm_sweep(points, normals, width, thick, closed=False):
    """Flat strap: rectangular section, `normals` point away from the body."""
    pts = [Vector(p) for p in points]
    n = len(pts)
    bm = bmesh.new()
    rings = []
    for i in range(n):
        if closed:
            t = pts[(i + 1) % n] - pts[i - 1]
        else:
            t = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
        t.normalize()
        nn = Vector(normals[i])
        nn = (nn - t * nn.dot(t)).normalized()
        b = t.cross(nn).normalized()
        p = pts[i]
        w, h = width / 2, thick / 2
        rings.append([bm.verts.new(p + b * sb * w + nn * sn * h)
                      for sb, sn in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    pairs = list(zip(rings, rings[1:]))
    if closed:
        pairs.append((rings[-1], rings[0]))
    for a, c in pairs:
        for k in range(4):
            bm.faces.new((a[k], a[(k + 1) % 4], c[(k + 1) % 4], c[k]))
    if not closed:
        bm.faces.new(rings[0])
        bm.faces.new(list(reversed(rings[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def ring_path(cx, cz, a, b, y, n=56, p=4.0, start=0.0, end=2 * PI, closed=True):
    """Points + outward normals of a rounded-rectangle loop in the XZ plane."""
    pts, nrm = [], []
    count = n if closed else n + 1
    for i in range(count):
        th = start + (end - start) * i / n
        c, s = math.cos(th), math.sin(th)
        x = a * math.copysign(abs(c) ** (2 / p), c)
        z = b * math.copysign(abs(s) ** (2 / p), s)
        gx = math.copysign(abs(x / a) ** (p - 1), x) / a
        gz = math.copysign(abs(z / b) ** (p - 1), z) / b
        pts.append((cx + x, y, cz + z))
        nrm.append(Vector((gx, 0, gz)).normalized() if (gx or gz) else Vector((c, 0, s)))
    return pts, nrm


def bm_blade(length, height, spine, tip_drop, z_back):
    """Long thin blade along -Z with a slanted (box-cutter style) tip and a
    sharpened lower edge."""
    bm = bmesh.new()
    h = height / 2
    sec = [(-spine / 2, h), (spine / 2, h), (0.004, -h + 0.02), (0.0, -h), (-0.004, -h + 0.02)]
    zf_top = z_back - length
    zf_bot = z_back - length + tip_drop
    back = [bm.verts.new((x, y, z_back)) for x, y in sec]
    front = []
    for x, y in sec:
        t = (y + h) / height  # 0 at the edge, 1 at the spine
        front.append(bm.verts.new((x, y, zf_bot + (zf_top - zf_bot) * t)))
    for i in range(len(sec)):
        j = (i + 1) % len(sec)
        bm.faces.new((back[i], back[j], front[j], front[i]))
    bm.faces.new(back)
    bm.faces.new(list(reversed(front)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


# ---------------------------------------------------------------------------
# Object helpers
# ---------------------------------------------------------------------------
PIECES = {}  # piece name -> {"body", "mat", "parts": [objects]}
_counter = [0]


def finish(ob, bevel=0.0, segs=2, angle=35.0, smooth=True):
    me = ob.data
    if smooth:
        me.shade_smooth()
        try:
            me.set_sharp_from_angle(angle=math.radians(angle))
        except Exception:
            pass
    if bevel:
        mod = ob.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = segs
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(angle)
        mod.harden_normals = True
        mod.use_clamp_overlap = True
    return ob


def put(piece, body, mat, bm, m_roblox, bevel=0.0, segs=2, angle=35.0, smooth=True):
    """Add a primitive (bmesh in local Roblox axes, placed by a Roblox-space
    matrix) to a gear piece."""
    _counter[0] += 1
    name = "%s__p%03d" % (piece, _counter[0])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    gear_col.objects.link(ob)
    ob.matrix_world = R2B @ m_roblox
    me.materials.append(MATS[mat][0])
    finish(ob, bevel, segs, angle, smooth)
    entry = PIECES.setdefault(piece, {"body": body, "mat": mat, "parts": []})
    assert entry["body"] == body and entry["mat"] == mat, piece
    entry["parts"].append(ob)
    return ob


def cut(target, bm, m_roblox):
    """Boolean-subtract a cutter from a primitive (applied at join time)."""
    me = bpy.data.meshes.new("cutter")
    bm.to_mesh(me)
    bm.free()
    c = bpy.data.objects.new("cutter", me)
    cutter_col.objects.link(c)
    c.matrix_world = R2B @ m_roblox
    mod = target.modifiers.new("Groove", "BOOLEAN")
    mod.operation = "DIFFERENCE"
    mod.object = c
    try:
        mod.solver = "EXACT"
    except Exception:
        pass
    # booleans must run before the bevel
    while target.modifiers.find("Groove") > 0 and target.modifiers[0].name != "Groove":
        bpy.context.view_layer.objects.active = target
        target.modifiers.move(target.modifiers.find("Groove"), 0)
    return c


def strut(piece, body, mat, p0, p1, w, t, bevel=0.015, up=(0, 1, 0)):
    m, length = look_cf(p0, p1, up)
    return put(piece, body, mat, bm_box(w, t, length), m, bevel=bevel)


def buckle(piece, body, mat, m_roblox, w=0.2, h=0.18, bar=0.035, depth=0.03):
    """Rectangular buckle frame with a centre prong, facing local -Z."""
    for (sx, sy, x, y) in ((w, bar, 0, h / 2 - bar / 2), (w, bar, 0, -h / 2 + bar / 2),
                           (bar, h, w / 2 - bar / 2, 0), (bar, h, -w / 2 + bar / 2, 0)):
        put(piece, body, mat, bm_box(sx, sy, depth), m_roblox @ cf(x, y, 0), bevel=0.008)
    put(piece, body, mat, bm_box(w * 0.55, bar * 0.6, depth * 0.8), m_roblox @ cf(w * 0.1, 0, -depth * 0.3),
        bevel=0.006)


def sweep(piece, body, mat, pts, nrm, width, thick, closed=False, smooth_iter=3):
    if smooth_iter:
        pts, nrm = chaikin(pts, nrm, smooth_iter, closed)
    return put(piece, body, mat, bm_sweep(pts, nrm, width, thick, closed), Matrix.Identity(4),
               bevel=0.006, angle=60.0)


# ---------------------------------------------------------------------------
# Mannequin
# ---------------------------------------------------------------------------


def build_mannequin():
    for name, (c, s) in R15.items():
        bm = bm_box(*s)
        me = bpy.data.meshes.new("Mannequin_" + name)
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new("Mannequin_" + name, me)
        body_col.objects.link(ob)
        ob.matrix_world = R2B @ cf(*c)
        me.materials.append(MANNEQUIN_MAT)
        finish(ob, bevel=0.06 if name != "Head" else 0.25, segs=3)
        if name == "Head":
            ob.modifiers["Bevel"].limit_method = "NONE"


# ---------------------------------------------------------------------------
# Gear
# ---------------------------------------------------------------------------
LT = "LowerTorso"
UT = "UpperTorso"


def build_belt():
    pts, nrm = ring_path(0, 0, 1.035, 0.535, 2.9, n=64, p=5)
    sweep("LowerTorso_Belt", LT, "leather", pts, nrm, 0.26, 0.04, closed=True, smooth_iter=0)
    # Belt keepers (thin loops) beside the buckle and at the hips.
    for x in (-0.32, 0.32):
        put("LowerTorso_Belt", LT, "leather", bm_box(0.07, 0.3, 0.03), cf(x, 2.9, -0.565), bevel=0.008)
    # Front buckle.
    buckle("LowerTorso_BeltHardware", LT, "steel", cf(0, 2.9, -0.575), w=0.34, h=0.32, bar=0.05, depth=0.04)
    # Rivets around the belt.
    for x in (-0.75, -0.55, 0.55, 0.75):
        put("LowerTorso_BeltHardware", LT, "steel", bm_lathe([(0.03, 0), (0.028, 0.012), (0, 0.02)], 10),
            cf(x, 2.9, -0.555, rx=PI), smooth=True)


def build_central_unit():
    P, B = "LowerTorso_CentralUnit", LT
    cy, cz = 3.0, 0.76
    # Main housing: a rounded block with a raised top cover.
    put(P, B, "gunmetal", bm_box(1.0, 0.6, 0.34), cf(0, cy, cz), bevel=0.07, segs=3)
    put(P, B, "gunmetal", bm_box(0.84, 0.1, 0.28), cf(0, cy + 0.33, cz - 0.02), bevel=0.03, segs=2)
    # Mounting plate onto the belt.
    put(P, B, "gunmetal", bm_box(0.72, 0.34, 0.1), cf(0, 2.9, 0.58), bevel=0.025)
    # Side gas manifolds (end caps of the housing).
    for s in (-1, 1):
        put(P, B, "gunmetal", bm_lathe([(0, -0.08), (0.15, -0.08), (0.17, -0.05), (0.17, 0.05),
                                        (0.15, 0.08), (0, 0.08)], 24, "X"),
            cf(s * 0.52, cy, cz), bevel=0.0)
        # Exhaust nozzles on top, angled out and back.
        put(P, B, "gunmetal", bm_lathe([(0.055, 0), (0.055, 0.12), (0.07, 0.14), (0.07, 0.2), (0.05, 0.2),
                                        (0.05, 0.02)], 16, "Z", closed=False),
            cf(s * 0.33, cy + 0.36, cz + 0.06, rx=-PI / 2 + 0.6, rz=s * 0.25), bevel=0.0)
    # Tank clamps and cradle.
    for s in (-1, 1):
        tank = tank_frame(s)
        for u in (-0.2, 0.18):
            put(P, B, "gunmetal", bm_ring(0.165, 0.14, 0.06, "X", 28), tank @ cf(u, 0, 0), bevel=0.0)
        strut(P, B, "gunmetal", (tank @ Vector((0.05, 0, 0))), (s * 0.35, cy - 0.15, cz - 0.02), 0.07, 0.06)
    # Fan housing (steel) on the back face.
    F = "LowerTorso_CentralUnit_Fan"
    fz = cz + 0.17
    put(F, B, "steel", bm_lathe([(0.27, 0.0), (0.27, 0.08), (0.255, 0.1), (0.215, 0.1), (0.205, 0.08),
                                 (0.205, 0.0)], 40, "Z", closed=True), cf(0, cy, fz), bevel=0.0)
    put(F, B, "steel", bm_lathe([(0, 0.13), (0.05, 0.12), (0.075, 0.09), (0.08, 0.0)], 20, "Z"),
        cf(0, cy, fz), bevel=0.0)
    for i in range(9):
        a = 2 * PI * i / 9
        put(F, B, "steel", bm_box(0.13, 0.07, 0.012), cf(0, cy, fz + 0.05) @ ang(0, 0, a) @ cf(0.14, 0, 0, rx=0.55),
            bevel=0.004)
    for i in range(4):  # guard spokes
        put(F, B, "steel", bm_box(0.5, 0.022, 0.02), cf(0, cy, fz + 0.1, rz=i * PI / 4), bevel=0.0)
    # Bolt heads at the housing corners.
    for x in (-0.42, 0.42):
        for y in (-0.22, 0.22):
            put(F, B, "steel", bm_lathe([(0.035, 0), (0.035, 0.02), (0.02, 0.035), (0, 0.035)], 6, "Z"),
                cf(x, cy + y, cz + 0.17), bevel=0.0)


def tank_frame(s):
    # Tank axis = local X (pointing outwards), outer end tilted up.
    return cf(s * 0.76, 2.58, 0.84, rz=s * 0.18) @ (ang(0, 0, 0) if s > 0 else ang(0, PI, 0))


def build_gas_tanks():
    for s, short, _ in SIDES:
        P = "LowerTorso_GasTank_" + short
        prof = [(0.0, -0.5), (0.05, -0.495), (0.1, -0.47), (0.13, -0.43), (0.145, -0.37), (0.15, -0.3),
                (0.15, 0.3), (0.145, 0.37), (0.13, 0.42), (0.1, 0.46), (0.06, 0.48), (0.05, 0.5),
                (0.05, 0.55), (0.07, 0.56), (0.07, 0.62), (0.0, 0.63)]
        # Lathe runs along local Z; turn it so +Z of the profile points inward (-X of the tank frame).
        put(P, LT, "steel", bm_lathe(prof, 32, "Z"), tank_frame(s) @ ang(0, -PI / 2, 0), bevel=0.0, angle=50)
        # A thin weld seam ring near the middle.
        put(P, LT, "steel", bm_ring(0.155, 0.145, 0.02, "X", 32), tank_frame(s) @ cf(0.05, 0, 0), bevel=0.0)


def build_launchers():
    for s, short, _ in SIDES:
        P, A = "LowerTorso_AnchorLauncher_" + short, "LowerTorso_AnchorLauncher_%s_Anchor" % short
        x, y = s * 0.78, 2.93
        # Mount plate on the belt.
        put(P, LT, "gunmetal", bm_box(0.34, 0.32, 0.08), cf(x, 2.9, -0.6), bevel=0.02)
        # Wire reel drum (axis X) with flanges and a hub.
        put(P, LT, "gunmetal", bm_lathe([(0, -0.12), (0.06, -0.125), (0.19, -0.12), (0.2, -0.1), (0.2, -0.085),
                                        (0.16, -0.075), (0.16, 0.075), (0.2, 0.085), (0.2, 0.1), (0.19, 0.12),
                                        (0.06, 0.125), (0, 0.12)], 32, "X"),
            cf(x, y, -0.8), bevel=0.0)
        # Wire wound on the drum (dark, slightly smaller than the flange).
        put(P, LT, "gunmetal", bm_cyl(0.175, 0.15, "X", 32), cf(x, y, -0.8))
        # Barrel housing: a short block over the drum and a barrel forward.
        put(P, LT, "gunmetal", bm_box(0.18, 0.16, 0.32), cf(x, y + 0.1, -0.86), bevel=0.03)
        put(P, LT, "gunmetal", bm_lathe([(0.0, -0.17), (0.07, -0.17), (0.07, 0.12), (0.085, 0.13),
                                        (0.085, 0.17), (0.055, 0.17), (0.055, 0.15), (0.0, 0.15)], 24, "Z"),
            cf(x, y + 0.1, -1.08, rx=PI), bevel=0.0)
        # Anchor (steel harpoon) sitting in the muzzle.
        put(A, LT, "steel", bm_lathe([(0, 0.0), (0.045, 0.0), (0.05, 0.05), (0.04, 0.1), (0.0, 0.22)], 16, "Z"),
            cf(x, y + 0.1, -1.24, rx=PI), bevel=0.0)
        for i in range(3):
            put(A, LT, "steel", bm_box(0.012, 0.07, 0.1),
                cf(x, y + 0.1, -1.27) @ ang(0, 0, i * 2 * PI / 3) @ cf(0, 0.05, 0, rx=-0.5), bevel=0.0)


def blade_box_frame(s):
    return cf(s * 1.43, 1.82, 0.08, rx=-0.08)


BOX_L, BOX_H, BOX_W, BOX_TAPER = 2.5, 0.6, 0.3, 0.75


def box_half_height(z):
    f = BOX_TAPER + (1 - BOX_TAPER) * (z + BOX_L / 2) / BOX_L
    return BOX_H * f / 2


def build_blade_boxes():
    for s, short, _ in SIDES:
        P = "LowerTorso_BladeBox_" + short
        T = P + "_Trim"
        C = P + "_Canister"
        BL = P + "_Blades"
        F = blade_box_frame(s)
        body = put(P, LT, "steel", bm_box(BOX_W, BOX_H, BOX_L, taper_y=BOX_TAPER), F, bevel=0.035, segs=3)
        # Four blade slots grooved into the outer face.
        for y in (-0.165, -0.055, 0.055, 0.165):
            cut(body, bm_box(0.06, 0.03, BOX_L - 0.75), F @ cf(s * BOX_W / 2, y * 0.95, 0.1))
        # Inner-face recess panel.
        cut(body, bm_box(0.04, 0.32, 1.3), F @ cf(-s * BOX_W / 2, 0.0, 0.15))

        # Rear frame (blades load from the back).
        zb = BOX_L / 2
        hb = box_half_height(zb - 0.08)
        put(T, LT, "gunmetal", bm_box(BOX_W + 0.05, hb * 2 + 0.05, 0.16), F @ cf(0, 0, zb - 0.05), bevel=0.025)
        # Front nose cap, rounded.
        zf = -BOX_L / 2
        hf = box_half_height(zf + 0.15)
        put(T, LT, "gunmetal", bm_box(BOX_W + 0.05, hf * 2 + 0.05, 0.34, taper_y=0.85, taper_x=0.85),
            F @ cf(0, 0, zf + 0.12), bevel=0.07, segs=4)
        # Reinforcing bands.
        for z in (-0.45, 0.55):
            h = box_half_height(z)
            put(T, LT, "gunmetal", bm_box(BOX_W + 0.03, h * 2 + 0.03, 0.09), F @ cf(0, 0, z), bevel=0.012)
        # Release lever on the top rear.
        put(T, LT, "gunmetal", bm_box(0.06, 0.06, 0.28), F @ cf(s * 0.05, box_half_height(0.9) + 0.03, 0.9),
            bevel=0.015)
        # Hanger bracket up to the back of the belt (behind the arm).
        top = F @ Vector((-s * 0.06, box_half_height(0.5), 0.5))
        belt = Vector((s * 0.97, 2.84, 0.57))
        strut(T, LT, "gunmetal", top, belt, 0.09, 0.05, bevel=0.015)
        for p in (top, belt):
            put(T, LT, "gunmetal", bm_cyl(0.06, 0.09, "X", 16), cf(*p), bevel=0.01)

        # Blade tangs showing at the rear, four side by side.
        for x in (-0.105, -0.035, 0.035, 0.105):
            put(BL, LT, "blade", bm_box(0.032, hb * 1.5, 0.16), F @ cf(x, 0, zb + 0.06), bevel=0.006)

        # Gas canister slung under the box.
        cz = 0.2
        cyl_y = -box_half_height(cz) - 0.165
        prof = [(0.0, -0.82), (0.06, -0.81), (0.11, -0.78), (0.14, -0.72), (0.15, -0.65), (0.15, 0.62),
                (0.14, 0.69), (0.11, 0.74), (0.06, 0.77), (0.045, 0.79), (0.045, 0.86), (0.065, 0.87),
                (0.065, 0.93), (0.0, 0.94)]
        canister_m = F @ cf(0, cyl_y, cz, rx=0.04)
        put(C, LT, "steel", bm_lathe(prof, 32, "Z"), canister_m, bevel=0.0, angle=50)
        put(C, LT, "steel", bm_ring(0.155, 0.145, 0.02, "Z", 32), canister_m @ cf(0, 0, -0.2), bevel=0.0)
        # Clamps holding the canister.
        for z in (-0.45, 0.45):
            put(T, LT, "gunmetal", bm_ring(0.17, 0.148, 0.07, "Z", 32), canister_m @ cf(0, 0, z), bevel=0.0)
            put(T, LT, "gunmetal", bm_box(0.08, 0.1, 0.07), canister_m @ cf(0, 0.17, z), bevel=0.01)

        # Leather hanging strap from the back of the belt to the rear of the box.
        a = Vector((s * 0.8, 2.82, 0.56))
        b = F @ Vector((0.0, box_half_height(0.95), 0.95))
        mid = (a + b) / 2 + Vector((s * 0.12, 0.05, 0.05))
        sweep("LowerTorso_Belt", LT, "leather", [a, mid, b],
              [Vector((0, 0, 1)), Vector((s, 0, 1)), Vector((s, 1, 0))], 0.1, 0.03)


def build_harness():
    P, H = "UpperTorso_Harness", "UpperTorso_HarnessHardware"
    zf, zb = -0.545, 0.545
    for s in (-1, 1):
        x = s * 0.47
        pts = [Vector((x, 3.04, zf)), Vector((x, 3.6, zf)), Vector((x, 4.3, zf))]
        nrm = [Vector((0, 0, -1))] * 3
        for i in range(1, 8):
            a = PI * i / 8  # 0 = front, PI = back
            p = Vector((x, 4.42 + 0.335 * math.sin(a), -0.545 * math.cos(a)))
            pts.append(p)
            nrm.append(Vector((0, math.sin(a), -math.cos(a))))
        pts += [Vector((x, 4.3, zb)), Vector((s * 0.2, 3.95, zb + (0.02 if s > 0 else 0.0))),
                Vector((-s * 0.75, 3.04, zb))]
        nrm += [Vector((0, 0, 1))] * 3
        if s > 0:
            pts = [p if p.z < 0.5 else Vector((p.x, p.y, p.z + 0.025)) for p in pts]
        sweep(P, UT, "leather", pts, nrm, 0.16, 0.035)
        # Chest buckles where the shoulder straps meet the chest band.
        buckle(H, UT, "steel", cf(x, 4.12, -0.605), w=0.21, h=0.19)
        # D-rings where the shoulder straps meet the belt.
        put(H, UT, "steel", bm_ring(0.07, 0.05, 0.025, "Z", 20), cf(x, 3.2, -0.58), bevel=0.0)
    # Chest band (front) and back band, wrapping into the armpits.
    for zsign, zz in ((-1, -0.58), (1, 0.6)):
        pts = [Vector((-0.97, 4.12, zsign * 0.42)), Vector((-0.92, 4.12, zz)), Vector((0.92, 4.12, zz)),
               Vector((0.97, 4.12, zsign * 0.42))]
        nrm = [Vector((-1, 0, zsign)), Vector((0, 0, zsign)), Vector((0, 0, zsign)), Vector((1, 0, zsign))]
        sweep(P, UT, "leather", pts, nrm, 0.13, 0.032, smooth_iter=3)
    # Centre chest buckle and back crossing plate.
    buckle(H, UT, "steel", cf(0, 4.12, -0.615), w=0.24, h=0.2)
    put(H, UT, "steel", bm_lathe([(0, 0.035), (0.11, 0.03), (0.14, 0.0), (0.0, 0.0)], 28, "Z"),
        cf(0, 3.95, 0.6), bevel=0.0)
    for i in range(4):
        a = PI / 4 + i * PI / 2
        put(H, UT, "steel", bm_lathe([(0.02, 0), (0.016, 0.012), (0, 0.016)], 8, "Z"),
            cf(0.085 * math.cos(a), 3.95 + 0.085 * math.sin(a), 0.63), bevel=0.0)


def build_leg_straps():
    for s, short, side in SIDES:
        up, low = side + "UpperLeg", side + "LowerLeg"
        cx = s * 0.5
        P, H = up + "_ThighStraps", up + "_ThighBuckles"
        for y in (2.45, 1.75):
            pts, nrm = ring_path(cx, 0, 0.535, 0.535, y, n=48, p=5)
            sweep(P, up, "leather", pts, nrm, 0.12, 0.035, closed=True, smooth_iter=0)
            buckle(H, up, "steel", cf(cx + s * 0.25, y, -0.565), w=0.17, h=0.15, bar=0.03)
        # Vertical strap from the belt line down the front-outside of the thigh.
        xs = cx + s * 0.25
        sweep(P, up, "leather", [Vector((xs, 2.74, -0.53)), Vector((xs, 2.2, -0.545)), Vector((xs, 1.7, -0.545))],
              [Vector((0, 0, -1))] * 3, 0.1, 0.03, smooth_iter=1)
        # Outer side strap.
        sweep(P, up, "leather", [Vector((cx + s * 0.545, 2.74, 0.0)), Vector((cx + s * 0.55, 2.1, 0.0)),
                                 Vector((cx + s * 0.545, 1.72, 0.0))],
              [Vector((s, 0, 0))] * 3, 0.1, 0.03, smooth_iter=1)
        # Calf strap.
        C = low + "_CalfStrap"
        pts, nrm = ring_path(cx, 0, 0.53, 0.53, 1.15, n=48, p=5)
        sweep(C, low, "leather", pts, nrm, 0.11, 0.033, closed=True, smooth_iter=0)
        buckle(low + "_CalfBuckle", low, "steel", cf(cx + s * 0.25, 1.15, -0.56), w=0.15, h=0.14, bar=0.028)


def build_hands():
    for s, short, side in SIDES:
        hand = side + "Hand"
        hx, hy = R15[hand][0][0], R15[hand][0][1]
        G, BLD = hand + "_Grip", hand + "_Blade"
        H = cf(hx, hy, 0)
        # Handle through the fist (along Z) with finger ridges.
        prof = [(0.0, 0.5), (0.06, 0.52), (0.1, 0.5), (0.11, 0.42), (0.1, 0.3), (0.112, 0.18), (0.1, 0.06),
                (0.112, -0.06), (0.1, -0.18), (0.112, -0.3), (0.105, -0.42), (0.0, -0.42)]
        put(G, hand, "gunmetal", bm_lathe(prof, 20, "Z"), H @ cf(0, -0.03, 0), bevel=0.0, angle=50)
        # Pommel with the wire port.
        put(G, hand, "gunmetal", bm_lathe([(0, 0.0), (0.12, 0.0), (0.13, 0.04), (0.1, 0.1), (0.05, 0.12),
                                           (0.0, 0.12)], 20, "Z"), H @ cf(0, -0.03, 0.5), bevel=0.0)
        # Blade clamp housing at the front with a cross guard.
        put(G, hand, "gunmetal", bm_box(0.17, 0.4, 0.2), H @ cf(0, -0.05, -0.56), bevel=0.03, segs=3)
        put(G, hand, "gunmetal", bm_box(0.3, 0.09, 0.07), H @ cf(0, 0.15, -0.49), bevel=0.02)
        # Trigger levers under the fingers and the guard loop.
        put(G, hand, "gunmetal", bm_box(0.05, 0.2, 0.06), H @ cf(0, -0.24, -0.3, rx=0.35), bevel=0.012)
        put(G, hand, "gunmetal", bm_box(0.05, 0.16, 0.05), H @ cf(0, -0.22, -0.12, rx=0.25), bevel=0.012)
        p0 = Vector((hx, hy - 0.24, -0.5))
        p1 = Vector((hx, hy - 0.4, -0.34))
        p2 = Vector((hx, hy - 0.38, -0.02))
        p3 = Vector((hx, hy - 0.1, 0.08))
        for a, b in ((p0, p1), (p1, p2), (p2, p3)):
            strut(G, hand, "gunmetal", a, b, 0.05, 0.035, bevel=0.012, up=(1, 0, 0))
        # Long straight blade forward from the housing.
        put(BLD, hand, "blade", bm_blade(3.25, 0.3, 0.035, 0.32, -0.62), H @ cf(0, -0.05, 0), bevel=0.0,
            angle=40)


# ---------------------------------------------------------------------------
# Build
# ---------------------------------------------------------------------------
build_mannequin()
build_belt()
build_central_unit()
build_gas_tanks()
build_launchers()
build_blade_boxes()
build_harness()
build_leg_straps()
build_hands()

# Join every piece's primitives into one object (modifiers applied).
view_layer = bpy.context.view_layer
gear_objects = []
for name, entry in PIECES.items():
    bpy.ops.object.select_all(action="DESELECT")
    for ob in entry["parts"]:
        ob.select_set(True)
    view_layer.objects.active = entry["parts"][0]
    bpy.ops.object.convert(target="MESH")
    if len(entry["parts"]) > 1:
        bpy.ops.object.join()
    ob = view_layer.objects.active
    ob.name = name
    ob.data.name = name
    # The joined object inherits the first primitive's rotation; bake it into
    # the mesh so every piece has an identity rotation, then centre the origin.
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")
    ob.rotation_mode = "XYZ"
    gear_objects.append(ob)
    entry["object"] = ob
for c in list(cutter_col.objects):
    bpy.data.objects.remove(c)
bpy.data.collections.remove(cutter_col)


def tri_count(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


# ---------------------------------------------------------------------------
# Offsets JSON
# ---------------------------------------------------------------------------
os.makedirs(EXPORT_DIR, exist_ok=True)
os.makedirs(REVIEW_DIR, exist_ok=True)
os.makedirs(SOURCE_DIR, exist_ok=True)

records = []
for name, entry in sorted(PIECES.items()):
    ob = entry["object"]
    corners = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
    rb_corners = [(B2R @ c.to_4d()).xyz for c in corners]
    lo = Vector([min(c[i] for c in rb_corners) for i in range(3)])
    hi = Vector([max(c[i] for c in rb_corners) for i in range(3)])
    centre = (B2R @ ob.matrix_world.translation.to_4d()).xyz
    body_c = Vector(R15[entry["body"]][0])
    off = centre - body_c
    _, rb_mat, rgb = MATS[entry["mat"]]
    records.append({
        "piece": name,
        "bodyPart": entry["body"],
        "position": [round(v, 4) for v in off],
        "rotation": [0.0, 0.0, 0.0],
        "size": [round(v, 4) for v in (hi - lo)],
        "material": entry["mat"],
        "robloxMaterial": rb_mat,
        "color": list(rgb),
        "triangles": tri_count(ob),
    })

with open(OFFSETS_PATH, "w") as f:
    json.dump({
        "description": "ODM gear v2 weld offsets. Each piece is welded to its R15 body part with "
                       "C0 = CFrame.new(position) * CFrame.Angles(rotation in radians). Values are in "
                       "studs, in the body part's own space (+X right, +Y up, -Z front, +Z back), measured "
                       "from the body part's centre to the centre of the piece's bounding box.",
        "units": "studs",
        "rotationUnits": "radians",
        "mannequin": {k: {"centre": list(v[0]), "size": list(v[1])} for k, v in sorted(R15.items())},
        "fbx": "AOT_ODMGear_v2.fbx",
        "pieces": records,
    }, f, indent=2)
print("Wrote", OFFSETS_PATH)
for r in records:
    print("  %-44s %-14s tris=%5d  pos=%s" % (r["piece"], r["bodyPart"], r["triangles"], r["position"]))
print("  TOTAL triangles:", sum(r["triangles"] for r in records))

# ---------------------------------------------------------------------------
# Stage, lights and cameras (not exported)
# ---------------------------------------------------------------------------


def build_stage():
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=30)
    me = bpy.data.meshes.new("Floor")
    bm.to_mesh(me)
    bm.free()
    fl = bpy.data.objects.new("Floor", me)
    stage_col.objects.link(fl)
    me.materials.append(FLOOR_MAT)

    world = bpy.data.worlds.new("Studio")
    scene.world = world
    try:
        world.use_nodes = True
    except Exception:
        pass
    nt = world.node_tree
    bg = next(n for n in nt.nodes if n.type == "BACKGROUND")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.4
    ramp.color_ramp.elements[0].color = (0.03, 0.03, 0.035, 1)
    ramp.color_ramp.elements[1].position = 0.75
    ramp.color_ramp.elements[1].color = (0.55, 0.6, 0.68, 1)
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = -1.0
    nt.links.new(tc.outputs["Generated"], sep.inputs["Vector"])
    nt.links.new(sep.outputs["Z"], mr.inputs["Value"])
    nt.links.new(mr.outputs["Result"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 0.6

    def area(name, loc, target, power, size, color=(1, 1, 1)):
        ld = bpy.data.lights.new(name, "AREA")
        ld.energy = power
        ld.size = size
        ld.color = color
        lo = bpy.data.objects.new(name, ld)
        stage_col.objects.link(lo)
        lo.location = loc
        d = Vector(target) - Vector(loc)
        lo.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()

    area("Key", (-6, -7, 8), (0, 0, 2.6), 1800, 5, (1.0, 0.96, 0.9))
    area("Fill", (7, -5, 4), (0, 0, 2.6), 700, 6, (0.85, 0.9, 1.0))
    area("Rim", (2, 8, 7), (0, 0, 3), 1600, 4, (0.9, 0.95, 1.0))
    area("RimL", (-7, 6, 3), (0, 0, 2), 700, 4)


def camera(name, loc, target, lens=50):
    cd = bpy.data.cameras.new(name)
    cd.lens = lens
    co = bpy.data.objects.new(name, cd)
    stage_col.objects.link(co)
    co.location = loc
    co.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    return co


# Blender space: character faces -Y, its right side is -X.
VIEWS = {
    "front": ((0.6, -17.0, 3.6), (0, -0.6, 2.95), (1024, 1280), 72),
    "back": ((-0.6, 17.0, 3.6), (0, 0.0, 2.95), (1024, 1280), 72),
    "side": ((-17.0, -1.3, 3.4), (0, -1.3, 2.9), (1280, 1024), 62),
    "three_quarter": ((-10.0, -10.5, 5.2), (0, -0.7, 2.75), (1280, 1280), 68),
    "closeup": ((-4.9, -2.6, 1.55), (-1.35, 0.05, 2.0), (1280, 800), 45),
}


def render_views():
    build_stage()
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = SAMPLES
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.max_bounces = 6
    scene.cycles.use_denoising = True
    try:
        scene.cycles.denoiser = "OPENIMAGEDENOISE"
    except Exception:
        pass
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "AgX"
    try:
        scene.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass
    scene.render.image_settings.file_format = "PNG"
    for key, (loc, target, res, lens) in VIEWS.items():
        if ONLY and key != ONLY:
            continue
        cam = camera("Cam_" + key, loc, target, lens)
        scene.camera = cam
        scene.render.resolution_x, scene.render.resolution_y = res
        scene.render.resolution_percentage = 100
        scene.render.filepath = os.path.join(REVIEW_DIR, "odm_gear_v2_%s.png" % key)
        bpy.ops.render.render(write_still=True)
        print("Rendered", scene.render.filepath)


# ---------------------------------------------------------------------------
# Export
# ---------------------------------------------------------------------------


def export_fbx():
    bpy.ops.object.select_all(action="DESELECT")
    for ob in gear_objects:
        ob.select_set(True)
    view_layer.objects.active = gear_objects[0]
    # Blender (x, y, z) -> FBX (-x, z, y): with R2B this gives FBX == Roblox axes
    # (Y up, character facing -Z).
    bpy.ops.export_scene.fbx(
        filepath=FBX_PATH,
        use_selection=True,
        object_types={"MESH"},
        use_mesh_modifiers=True,
        use_triangles=True,
        mesh_smooth_type="OFF",
        use_custom_props=False,
        add_leaf_bones=False,
        bake_anim=False,
        axis_forward="Z",
        axis_up="Y",
        bake_space_transform=True,
        # Raw numbers in the file are studs (1 Blender unit = 1 stud); the
        # file's unit is declared as metres. Set "File Dimensions" to Studs in
        # the Roblox 3D Importer.
        apply_unit_scale=True,
        apply_scale_options="FBX_SCALE_UNITS",
        global_scale=1.0,
        path_mode="STRIP",
    )
    print("Exported", FBX_PATH)


export_fbx()
if not SKIP_RENDER:
    render_views()
bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH, compress=True)
print("Saved", BLEND_PATH)
