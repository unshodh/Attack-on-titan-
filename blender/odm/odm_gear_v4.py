"""
ODM gear v4: smooth mesh gear modelled in Blender, for import into Studio.

Plain Roblox Parts can't make the rounded, detailed gear other AoT games
have, so this script models the metal gear as real meshes:
  - the central unit on the lower back (a domed hub, a wire reel on each
    side, two exhaust arms underneath where the gas comes out),
  - an anchor launcher at the front of each hip,
  - a blade box (scabbard) beside each thigh, with a gas tank on top of its
    back half and a hose up to the central unit,
  - the grips and blades in the hands.
The leather harness stays as the block pieces from block_gear_v3.py.

Run from the repository root with Blender's Python (bpy):
    <bpy python> blender/odm/odm_gear_v4.py                 # everything
    <bpy python> blender/odm/odm_gear_v4.py -- --samples 32
    <bpy python> blender/odm/odm_gear_v4.py -- --no-render  # export only

It writes:
  assets/odm/export/AOT_ODMGear_v4.fbx        the meshes, to import in Studio
  assets/odm/source/AOT_ODMGear_v4.blend      the Blender file
  roblox/ServerScriptService/AOT_ODMGearMeshLayout.lua   names, colours,
                                              mannequin, cable and gas points
  assets/odm/review/odm_gear_v4_*.png         review renders

How the game places the meshes: the FBX also holds four tiny marker meshes
(AOT_GearMarker_Origin, _X, _Y, _Z), two studs apart along each Roblox axis.
After import, AOT_CharacterBuilder measures them to work out how Studio
turned and scaled the file, so each piece goes back exactly where it was
modelled on the standard blocky R15 body, whatever the importer did.

Conventions: 1 unit = 1 stud. Everything is modelled in Roblox space: Y up,
-Z = the character's front, +X = the character's right, feet on y = 0.
"""

import math
import os
import sys

import bpy  # noqa: I001  (bpy must come first: it makes bmesh importable)
import bmesh
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
FBX_PATH = os.path.join(REPO, "assets", "odm", "export", "AOT_ODMGear_v4.fbx")
BLEND_PATH = os.path.join(REPO, "assets", "odm", "source", "AOT_ODMGear_v4.blend")
LAYOUT_PATH = os.path.join(REPO, "roblox", "ServerScriptService", "AOT_ODMGearMeshLayout.lua")
REVIEW_DIR = os.path.join(REPO, "assets", "odm", "review")

ARGS = sys.argv[1:]
if "--" in ARGS:
    ARGS = ARGS[ARGS.index("--") + 1:]
SAMPLES = int(ARGS[ARGS.index("--samples") + 1]) if "--samples" in ARGS else 48
RENDER = "--no-render" not in ARGS

PI = math.pi
FOLDER_NAME = "ODMGearV4"
MARKER_SPACING = 2.0
MARKERS = {
    "Origin": "AOT_GearMarker_Origin",
    "X": "AOT_GearMarker_X",
    "Y": "AOT_GearMarker_Y",
    "Z": "AOT_GearMarker_Z",
}

# The harness and the mannequin come from the block gear script (everything
# before its "Lua layout" section only defines pieces; nothing is written).
_v3_path = os.path.join(HERE, "block_gear_v3.py")
with open(_v3_path, encoding="utf-8") as _f:
    _v3_src = _f.read()
_cut = _v3_src.index("# Lua layout")
_cut = _v3_src.rindex("# ----", 0, _cut)
V3 = {"__file__": _v3_path, "__name__": "block_gear_v3_pieces"}
_argv = sys.argv
sys.argv = [_v3_path]
exec(compile(_v3_src[:_cut], _v3_path, "exec"), V3)
sys.argv = _argv
R15 = V3["R15"]
HARNESS = [p for p in V3["PIECES"] if V3["is_harness"](p["name"])]

# name: (RGB, Roblox material, reflectance)
MATS = {
    "steel": ((178, 183, 189), "Metal", 0.12),
    "darkSteel": ((80, 84, 92), "Metal", 0.04),
    "black": ((28, 29, 32), "SmoothPlastic", 0.0),
    "brass": ((176, 150, 92), "Metal", 0.1),
    "blade": ((222, 228, 234), "Metal", 0.3),
}

# ---------------------------------------------------------------------------
# Modelling helpers (all in Roblox space)
# ---------------------------------------------------------------------------


def T(x, y, z):
    return Matrix.Translation((x, y, z))


def R(rx=0.0, ry=0.0, rz=0.0):
    """Roblox CFrame.Angles(rx, ry, rz) as a 4x4 matrix."""
    return Matrix.Rotation(rx, 4, "X") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rz, 4, "Z")


ALONG_X = Matrix.Rotation(PI / 2, 4, "Y")   # turns a Z-axis primitive to run along X
ALONG_Y = Matrix.Rotation(-PI / 2, 4, "X")  # ... to run along Y
# For a blade(): its length points down (-Y), its flat sides face along Z.
POINT_DOWN = Matrix(((0, 1, 0, 0), (0, 0, 1, 0), (1, 0, 0, 0), (0, 0, 0, 1)))


def bevel_sharp(bm, offset, segments=3, angle=0.5):
    if offset <= 0:
        return
    bm.normal_update()
    edges = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > angle]
    if edges:
        bmesh.ops.bevel(bm, geom=edges, offset=offset, segments=segments, affect="EDGES",
                        profile=0.5, clamp_overlap=True)


class Piece:
    def __init__(self, name, body, mat, hand_blade=False):
        self.name = name
        self.body = body
        self.mat = mat
        self.hand_blade = hand_blade
        self.bm = bmesh.new()
        PIECES.append(self)

    def merge(self, src, matrix):
        bmesh.ops.transform(src, matrix=matrix, verts=src.verts)
        vmap = {v: self.bm.verts.new(v.co) for v in src.verts}
        for f in src.faces:
            try:
                self.bm.faces.new([vmap[v] for v in f.verts])
            except ValueError:
                pass
        src.free()
        return self

    def box(self, size, matrix, bevel=0.03, shape=None, segments=3):
        """A rounded box. `shape(v)` may move the corner verts before bevelling."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=size, verts=bm.verts)
        if shape:
            for v in bm.verts:
                shape(v)
        bevel_sharp(bm, bevel, segments)
        return self.merge(bm, matrix)

    def cyl(self, radius, depth, matrix, bevel=0.015, segments=32, radius2=None):
        """A cylinder (or cone with radius2) along the local Z axis."""
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segments, radius1=radius,
                              radius2=radius if radius2 is None else radius2, depth=depth)
        bevel_sharp(bm, bevel, 2)
        return self.merge(bm, matrix)

    def sphere(self, radius, matrix, scale=(1, 1, 1), segments=32, rings=16):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=segments, v_segments=rings, radius=radius)
        bmesh.ops.scale(bm, vec=scale, verts=bm.verts)
        return self.merge(bm, matrix)

    def capsule(self, radius, length, matrix, segments=32, rings=16, end=1.0):
        """A tank: a cylinder `length` long (overall) with round ends, along Z.
        `end` < 1 flattens the round ends."""
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=segments, v_segments=rings, radius=radius)
        half = max(0.0, length / 2 - radius * end)
        for v in bm.verts:
            v.co.z *= end
            if v.co.z > 1e-6:
                v.co.z += half
            elif v.co.z < -1e-6:
                v.co.z -= half
        return self.merge(bm, matrix)

    def ring(self, radius, tube, matrix, segments=32, sides=8):
        """A torus in the local XY plane (round the Z axis)."""
        bm = bmesh.new()
        rows = []
        for i in range(segments):
            a = 2 * PI * i / segments
            row = []
            for j in range(sides):
                b = 2 * PI * j / sides
                r = radius + tube * math.cos(b)
                row.append(bm.verts.new((r * math.cos(a), r * math.sin(a), tube * math.sin(b))))
            rows.append(row)
        for i in range(segments):
            for j in range(sides):
                a, b = rows[i], rows[(i + 1) % segments]
                bm.faces.new((a[j], b[j], b[(j + 1) % sides], a[(j + 1) % sides]))
        return self.merge(bm, matrix)

    def tube(self, points, radius, sides=12, steps=10):
        """A round tube along a smooth curve through `points` (world space)."""
        pts = [Vector(p) for p in points]
        path = []
        for i in range(len(pts) - 1):
            p0 = pts[max(i - 1, 0)]
            p1, p2 = pts[i], pts[i + 1]
            p3 = pts[min(i + 2, len(pts) - 1)]
            for s in range(steps):
                t = s / steps
                t2, t3 = t * t, t * t * t
                path.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
                                   + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
        path.append(pts[-1])
        bm = bmesh.new()
        rings = []
        normal = None
        for i, p in enumerate(path):
            tangent = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            if normal is None:
                normal = tangent.orthogonal().normalized()
            normal = (normal - tangent * normal.dot(tangent)).normalized()
            binormal = tangent.cross(normal)
            rings.append([bm.verts.new(p + radius * (math.cos(2 * PI * j / sides) * normal
                                                     + math.sin(2 * PI * j / sides) * binormal))
                          for j in range(sides)])
        for a, b in zip(rings, rings[1:]):
            for j in range(sides):
                bm.faces.new((a[j], b[j], b[(j + 1) % sides], a[(j + 1) % sides]))
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
        return self.merge(bm, Matrix.Identity(4))

    def blade(self, length, height, thickness, matrix, tip=0.45):
        """A flat blade along -Z from z = 0: a thick spine on top, a thin edge
        below, and a chisel tip cut from the edge up to the spine."""
        profile = [  # (z, y, is_spine)
            (0.0, height / 2, True), (-length, height / 2, True),
            (-length + tip, -height / 2, False), (0.0, -height / 2, False),
        ]
        bm = bmesh.new()
        side = []
        for sgn in (-1, 1):
            side.append([bm.verts.new((sgn * thickness / 2 * (1.0 if spine else 0.12), y, z))
                         for z, y, spine in profile])
        left, right = side
        n = len(profile)
        bm.faces.new(list(reversed(left)))
        bm.faces.new(right)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((left[i], left[j], right[j], right[i]))
        bevel_sharp(bm, 0.008, 1, angle=1.2)
        return self.merge(bm, matrix)


PIECES = []

# ---------------------------------------------------------------------------
# The gear
# ---------------------------------------------------------------------------
LT = "LowerTorso"
GAS_NOZZLES = []
CABLE_ORIGINS = {}

# Central unit on the lower back ---------------------------------------------
# In the in-game footage the back unit reads as one wide silver housing across
# the belt, with grooves across it, the wire reels capped at both ends and the
# gas exhausts underneath. (The covers show a fancier hub; the game models
# don't.)
unit = Piece("LowerTorso_CentralUnit", LT, "steel")
trim = Piece("LowerTorso_CentralUnitTrim", LT, "darkSteel")
dark = Piece("LowerTorso_CentralUnitWire", LT, "black")

HUB = Vector((0.0, 2.95, 0.74))
unit.box((1.1, 0.42, 0.1), T(0, 2.95, 0.56), bevel=0.035)                    # mounting plate on the belt
unit.box((1.36, 0.54, 0.34), T(*HUB), bevel=0.09, segments=4)                 # the housing
unit.box((0.5, 0.2, 0.1), T(0, 3.27, 0.72), bevel=0.04)                       # raised top ridge
for y in (-0.15, -0.05, 0.05, 0.15):                                          # grooves across the back
    dark.box((1.02, 0.025, 0.02), T(HUB.x, HUB.y + y, HUB.z + 0.17), bevel=0.0, segments=1)
trim.box((0.3, 0.42, 0.04), T(HUB.x, HUB.y, HUB.z + 0.185), bevel=0.015)      # centre plate
trim.cyl(0.08, 0.04, T(HUB.x, HUB.y, HUB.z + 0.21), bevel=0.01, segments=24)
for sx in (-1, 1):
    for y in (0.16, -0.16):
        trim.sphere(0.025, T(sx * 0.1, HUB.y + y, HUB.z + 0.21), segments=12, rings=6)

for sx, side in ((-1, "L"), (1, "R")):
    # Wire reel capped at each end of the housing.
    cx, cy, cz = sx * 0.74, HUB.y, HUB.z
    unit.cyl(0.25, 0.14, T(cx, cy, cz) @ ALONG_X, bevel=0.03, segments=40)
    dark.cyl(0.19, 0.16, T(cx, cy, cz) @ ALONG_X, bevel=0.0, segments=32)     # wound wire showing
    trim.cyl(0.26, 0.03, T(sx * 0.83, cy, cz) @ ALONG_X, bevel=0.01, segments=40)  # outer flange
    trim.cyl(0.09, 0.06, T(sx * 0.86, cy, cz) @ ALONG_X, bevel=0.015, segments=24)  # axle cap
    for k in range(6):
        a = k * PI / 3
        unit.sphere(0.022, T(sx * 0.85, cy + 0.18 * math.sin(a), cz + 0.18 * math.cos(a)), segments=10, rings=5)
    # Exhaust under the housing, angled back and down: the gas comes out here.
    tilt = 0.5
    start = Vector((sx * 0.3, 2.72, 0.8))
    direction = Vector((0.0, -math.sin(tilt), math.cos(tilt)))
    length = 0.36
    frame = T(*(start + direction * (length / 2))) @ R(tilt, 0, 0)
    trim.box((0.16, 0.16, length), frame, bevel=0.03)
    mouth = start + direction * length
    unit.cyl(0.095, 0.07, T(*mouth) @ R(tilt, 0, 0), bevel=0.015, segments=24)
    dark.cyl(0.065, 0.02, T(*(mouth + direction * 0.03)) @ R(tilt, 0, 0), bevel=0.0, segments=20)
    GAS_NOZZLES.append((side, tuple(mouth + direction * 0.06), tuple(direction)))

# Anchor launchers at the front of the hips ------------------------------------
for sx, side in ((-1, "L"), (1, "R")):
    body = Piece("LowerTorso_Launcher_" + side, LT, "darkSteel")
    btrim = Piece("LowerTorso_LauncherTrim_" + side, LT, "steel")
    x, y = sx * 0.8, 2.86
    body.box((0.3, 0.34, 0.14), T(x, y, -0.54), bevel=0.035)                # mount on the hip
    body.cyl(0.11, 0.4, T(x, y, -0.7), bevel=0.02, segments=32)              # barrel
    body.cyl(0.11, 0.08, T(x, y, -0.94), bevel=0.01, segments=32, radius2=0.14)  # flared muzzle
    body.box((0.16, 0.1, 0.3), T(x, y + 0.18, -0.68), bevel=0.025)           # sight rib on top
    for z in (-0.62, -0.82):
        btrim.cyl(0.125, 0.04, T(x, y, z), bevel=0.01, segments=32)
    btrim.cyl(0.05, 0.1, T(x, y, -1.02), bevel=0.0, segments=20, radius2=0.0)  # the loaded anchor's point
    btrim.cyl(0.07, 0.04, T(x, y, -0.96), bevel=0.01, segments=20)
    CABLE_ORIGINS[side] = (x, y, -1.06)
    # Link from the launcher round the hip to the reel at the back.
    body.box((0.16, 0.2, 0.36), T(sx * 0.82, 2.9, 0.64), bevel=0.03)

# Blade boxes with gas tanks ---------------------------------------------------
# Studied from gameplay, not covers: AOT Venture's gear showcase (the gear laid
# out on a table) and AOT: Revolution's menu and flying shots. The blade boxes
# lie LENGTHWAYS along each hip, front to back, sticking out behind like the
# anime scabbards. Seen straight from behind or in front you only see their
# square ends, which is why they looked upright in back-view frames. The blade
# grips show at the front end, the blade tips at the back end, and a gas tank
# rides along the outside of each box in two clamps, with a hose from its back
# valve to the reel on the back unit.
for sx, side in ((-1, "L"), (1, "R")):
    shell = Piece("LowerTorso_BladeBox_" + side, LT, "steel")
    btrim = Piece("LowerTorso_BladeBoxTrim_" + side, LT, "darkSteel")
    slots = Piece("LowerTorso_BladeBoxSlots_" + side, LT, "black")
    tips = Piece("LowerTorso_BladeBoxBlades_" + side, LT, "blade")
    tank = Piece("LowerTorso_GasTank_" + side, LT, "steel")
    ttrim = Piece("LowerTorso_GasTankTrim_" + side, LT, "darkSteel")
    valve = Piece("LowerTorso_GasValve_" + side, LT, "brass")

    # Box frame: local Z runs along the box (front at -Z), Y is its height,
    # X its thickness. The back end dips a little.
    w, h, L = 0.46, 0.7, 1.8
    box = T(sx * 1.24, 1.95, 0.6) @ R(0.08, 0, 0)
    shell.box((w, h, L), box, bevel=0.06, segments=4)
    btrim.box((w + 0.05, h + 0.05, 0.12), box @ T(0, 0, -L / 2 + 0.05), bevel=0.035)   # front cap
    btrim.box((w + 0.05, h + 0.05, 0.1), box @ T(0, 0, L / 2 - 0.04), bevel=0.035)     # back cap
    for z in (-0.35, 0.4):                                                              # bands
        btrim.box((w + 0.035, h + 0.035, 0.07), box @ T(0, 0, z), bevel=0.02)
    for x in (-0.12, 0.0, 0.12):                                                        # ribs on the top
        btrim.box((0.035, 0.025, 1.3), box @ T(x, h / 2 + 0.012, 0.03), bevel=0.01)
    btrim.box((0.025, 0.05, 1.3), box @ T(-sx * (w / 2 + 0.012), -0.12, 0.03), bevel=0.01)  # rib on the inner side
    # Four blade grips showing at the front, the blade tips at the back.
    for k in range(4):
        y = (k - 1.5) * 0.14
        slots.box((w - 0.14, 0.06, 0.03), box @ T(0, y, -L / 2 - 0.025), bevel=0.01, segments=1)
        tips.blade(0.2, 0.06, 0.03, box @ T(0, y, L / 2 + 0.01) @ R(-PI / 2, 0, 0), tip=0.1)

    # Gas tank along the outside of the box (capsule axis = local Z).
    r, tl = 0.14, 1.5
    tframe = box @ T(sx * (w / 2 + r - 0.03), 0.04, 0.02)
    tank.capsule(r, tl, tframe, segments=36, rings=18, end=0.6)
    ttrim.cyl(r * 0.5, 0.1, tframe @ T(0, 0, tl / 2 + 0.03), bevel=0.01, segments=20)   # neck at the back
    valve.cyl(0.075, 0.05, tframe @ T(0, 0, tl / 2 + 0.1), bevel=0.01, segments=24)
    valve.cyl(0.026, 0.1, tframe @ T(0, 0.07, tl / 2 + 0.1) @ ALONG_Y, bevel=0.005, segments=12)
    ttrim.cyl(0.045, 0.06, tframe @ T(0, 0, -tl / 2 - 0.02), bevel=0.008, segments=16)  # front plug

    # Clamps round box and tank together, with a slot window on the outside.
    lo, hi = w / 2 + 0.035, w / 2 + 2 * r + 0.02     # inner and outer reach from the box centre
    span, xmid = lo + hi, sx * (hi - lo) / 2
    bar = 0.045
    for z in (-0.5, 0.55):
        frame = box @ T(0, 0, z)
        for ys in (-1, 1):
            btrim.box((span, bar, 0.09), frame @ T(xmid, ys * (h / 2 + 0.04 - bar / 2), 0), bevel=0.015)
        btrim.box((bar, h + 0.08, 0.09), frame @ T(-sx * (lo - bar / 2), 0, 0), bevel=0.015)
        btrim.box((bar, h + 0.08, 0.09), frame @ T(sx * (hi - bar / 2), 0, 0), bevel=0.015)
        slots.box((0.012, (h + 0.08) * 0.5, 0.04), frame @ T(sx * (hi + 0.006), 0, 0), bevel=0.004, segments=1)

    # Hanger from the belt down to the top of the box.
    btrim.box((0.2, 0.14, 0.26), T(sx * 1.05, 2.74, 0.3), bevel=0.03)                 # clip on the belt
    btrim.box((0.12, 0.42, 0.18), T(sx * 1.12, 2.5, 0.3), bevel=0.03)                 # strap down

    # Hose from the tank's back valve forward to the reel on the back unit.
    start = tframe @ Vector((0, 0, tl / 2 + 0.14))
    dark.tube([start, start + Vector((0.0, 0.08, 0.08)), Vector((sx * 1.05, 2.75, 1.1)),
               Vector((sx * 0.92, 2.92, 0.9)), Vector((sx * 0.8, 2.95, 0.76))], 0.04)

# Grips and blades. With the arm hanging, the hand's -Z faces forward. ----------
for sx, side in ((-1, "Left"), (1, "Right")):
    hand = side + "Hand"
    hx, hy, _ = R15[hand][0]
    grip = Piece(hand + "_Grip", hand, "darkSteel")
    gtrim = Piece(hand + "_GripTrim", hand, "steel")
    trigger = Piece(hand + "_Trigger", hand, "black")
    blade = Piece(hand + "_Blade", hand, "blade", hand_blade=True)
    grip.box((0.24, 0.3, 1.1), T(hx, hy - 0.04, -0.02), bevel=0.06)                 # handle
    grip.box((0.3, 0.44, 0.24), T(hx, hy - 0.02, -0.62), bevel=0.05)                # head the blade locks into
    gtrim.cyl(0.13, 0.12, T(hx, hy - 0.04, 0.58), bevel=0.025, segments=28)         # back cap (wire port)
    gtrim.cyl(0.05, 0.06, T(hx, hy - 0.04, 0.66), bevel=0.01, segments=16)
    gtrim.box((0.06, 0.05, 0.6), T(hx, hy + 0.18, -0.2), bevel=0.02)                # thumb lever
    gtrim.box((0.32, 0.46, 0.05), T(hx, hy - 0.02, -0.76), bevel=0.015)             # blade collar
    gtrim.tube([(hx, hy - 0.2, -0.6), (hx, hy - 0.4, -0.45), (hx, hy - 0.44, -0.05), (hx, hy - 0.3, 0.4)],
               0.025, sides=8)                                                       # guard bow
    for z in (-0.42, -0.24):                                                         # two trigger levers
        trigger.box((0.08, 0.22, 0.07), T(hx, hy - 0.26, z) @ R(-0.3, 0, 0), bevel=0.02)
    blade.blade(3.3, 0.32, 0.05, T(hx, hy - 0.02, -0.78))
    # Break-off lines across the blade, parallel to the slanted tip, as on
    # the anime blades and in other games.
    lines = Piece(hand + "_BladeLines", hand, "darkSteel", hand_blade=True)
    tip, bh = 0.45, 0.32
    cut = -math.atan2(tip, bh)
    for k in range(7):
        z = -0.78 - 0.42 * (k + 1)
        lines.box((0.056, bh / math.cos(cut) * 0.96, 0.014), T(hx, hy - 0.02, z) @ R(cut, 0, 0),
                  bevel=0.0, segments=1)

# Import markers: tiny cubes two studs apart along each Roblox axis.
MARKER_POINTS = {"Origin": (0, 0, 0), "X": (MARKER_SPACING, 0, 0), "Y": (0, MARKER_SPACING, 0),
                 "Z": (0, 0, MARKER_SPACING)}

# ---------------------------------------------------------------------------
# Lua layout
# ---------------------------------------------------------------------------


def lua_vec(v):
    return "Vector3.new(" + ", ".join("%.4f" % (0.0 if abs(c) < 5e-5 else c) for c in v) + ")"


def write_layout():
    lt = R15[LT][0]
    lines = [
        "-- AOT ODM gear v4 (mesh) layout: what the imported gear meshes are and",
        "-- where they go.",
        "-- ModuleScript: ServerScriptService/AOT_ODMGearMeshLayout",
        "-- GENERATED by blender/odm/odm_gear_v4.py. Don't edit by hand: change the",
        "-- script and run it with Blender's Python.",
        "-- Used by AOT_CharacterBuilder when ServerStorage/AOT_ServerAssets holds the",
        "-- imported AOT_ODMGear_v4.fbx model (see docs/odm-gear-v4-mesh.md).",
        "",
        "local Layout = {}",
        "",
        "-- The model's name in ServerStorage/AOT_ServerAssets (any name works as long",
        "-- as the markers are inside it).",
        'Layout.FolderName = "%s"' % FOLDER_NAME,
        "",
        "-- Tiny marker meshes in the FBX, MarkerSpacing studs apart along each axis.",
        "-- The builder measures them to undo whatever turn or scale the importer used.",
        "Layout.MarkerSpacing = %.1f" % MARKER_SPACING,
        "Layout.Markers = {",
    ]
    for key in ("Origin", "X", "Y", "Z"):
        lines.append('\t%s = "%s",' % (key, MARKERS[key]))
    lines += ["}", "", "-- The blocky R15 body the gear was modelled on (centres in model space).",
              "Layout.MannequinCentres = {"]
    for name in sorted(R15):
        lines.append("\t%s = %s," % (name, lua_vec(R15[name][0])))
    lines += ["}", "", "Layout.MannequinSizes = {"]
    for name in sorted(R15):
        lines.append("\t%s = %s," % (name, lua_vec(R15[name][1])))
    lines += ["}", "", "-- Cable muzzles on the anchor launchers, in LowerTorso space."]
    for side, full in (("L", "Left"), ("R", "Right")):
        o = CABLE_ORIGINS[side]
        lines.append("Layout.%sCableOrigin = %s" % (full, lua_vec([o[i] - lt[i] for i in range(3)])))
    lines += ["", "-- Exhaust arm mouths, in LowerTorso space, and the way the gas blows.",
              "Layout.GasNozzles = {"]
    for side, pos, direction in GAS_NOZZLES:
        full = "Left" if side == "L" else "Right"
        local = [pos[i] - lt[i] for i in range(3)]
        lines.append('\t{ Name = "AOT_GasNozzle%s", Position = %s, Direction = %s },'
                     % (full, lua_vec(local), lua_vec(direction)))
    lines += ["}", "",
              "-- Each piece: mesh name in the imported model, the body part it's welded to,",
              "-- colour, material, reflectance, and HandBlade (hidden while reloading or dull).",
              "Layout.Pieces = {"]
    for p in PIECES:
        rgb, material, refl = MATS[p.mat]
        lines.append('\t{ Name = "%s", BodyPart = "%s", Color = Color3.fromRGB(%d, %d, %d), Material = "%s", '
                     "Reflectance = %.2f, HandBlade = %s },"
                     % (p.name, p.body, rgb[0], rgb[1], rgb[2], material, refl,
                        "true" if p.hand_blade else "false"))
    lines += ["}", "", "return Layout", ""]
    with open(LAYOUT_PATH, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    print("Wrote %s with %d pieces." % (LAYOUT_PATH, len(PIECES)))


write_layout()

# ---------------------------------------------------------------------------
# Blender scene: gear objects, export, renders
# ---------------------------------------------------------------------------
R2B = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox -> Blender

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
_mat_cache = {}


def srgb_to_linear(rgb):
    out = []
    for c in rgb:
        c = c / 255.0
        out.append(((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92)
    return out


def material(key, rgb, metallic, roughness):
    if key in _mat_cache:
        return _mat_cache[key]
    m = bpy.data.materials.new(key)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*srgb_to_linear(rgb), 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    _mat_cache[key] = m
    return m


def gear_material(key):
    rgb, mat, refl = MATS[key]
    if mat == "Metal":
        return material("gear_" + key, rgb, 0.85, 0.32 - refl * 0.4)
    return material("gear_" + key, rgb, 0.0, 0.6)


def finish_mesh(name, bm, mat, collection):
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    me.transform(R2B)
    # Put the object's origin at the centre of its bounds, with no rotation,
    # so each MeshPart's CFrame matches what the game expects.
    xs = [v.co for v in me.vertices]
    lo = Vector((min(c.x for c in xs), min(c.y for c in xs), min(c.z for c in xs)))
    hi = Vector((max(c.x for c in xs), max(c.y for c in xs), max(c.z for c in xs)))
    centre = (lo + hi) / 2
    me.transform(Matrix.Translation(-centre))
    me.shade_smooth()
    try:
        me.set_sharp_from_angle(angle=math.radians(35))
    except Exception:
        pass
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    ob.location = centre
    collection.objects.link(ob)
    return ob


gear_col = bpy.data.collections.new("ODMGearV4")
scene.collection.children.link(gear_col)
gear_objects = []
tris_total = 0
for p in PIECES:
    ob = finish_mesh(p.name, p.bm, gear_material(p.mat), gear_col)
    tris = sum(len(poly.vertices) - 2 for poly in ob.data.polygons)
    tris_total += tris
    if tris > 20000:
        raise SystemExit("%s has %d triangles; Roblox allows 20,000 per mesh." % (p.name, tris))
    gear_objects.append(ob)
    print("  %-34s %6d tris" % (p.name, tris))
print("Gear: %d meshes, %d triangles." % (len(gear_objects), tris_total))

marker_objects = []
for key, point in MARKER_POINTS.items():
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=0.08)
    bmesh.ops.translate(bm, vec=point, verts=bm.verts)
    marker_objects.append(finish_mesh(MARKERS[key], bm, material("marker", (255, 0, 255), 0.0, 0.5), gear_col))

# FBX for Studio: only the gear meshes and the markers.
os.makedirs(os.path.dirname(FBX_PATH), exist_ok=True)
bpy.ops.object.select_all(action="DESELECT")
for ob in gear_objects + marker_objects:
    ob.select_set(True)
bpy.context.view_layer.objects.active = gear_objects[0]
bpy.ops.export_scene.fbx(
    filepath=FBX_PATH,
    use_selection=True,
    object_types={"MESH"},
    apply_unit_scale=True,
    apply_scale_options="FBX_SCALE_ALL",
    bake_space_transform=True,
    mesh_smooth_type="OFF",
    use_mesh_modifiers=True,
    add_leaf_bones=False,
    bake_anim=False,
    path_mode="AUTO",
)
print("Wrote", FBX_PATH)

if not RENDER:
    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    sys.exit(0)

# Markers are hidden in the renders.
for ob in marker_objects:
    ob.hide_render = True

# Mannequin and harness, as plain blocks like in game.
UNIFORM = {  # in-game uniform colours (AOT_CharacterBuilder)
    "Head": (234, 184, 146), "UpperTorso": (176, 150, 104), "LowerTorso": (222, 218, 206),
    "LeftUpperArm": (176, 150, 104), "RightUpperArm": (176, 150, 104),
    "LeftLowerArm": (176, 150, 104), "RightLowerArm": (176, 150, 104),
    "LeftHand": (234, 184, 146), "RightHand": (234, 184, 146),
    "LeftUpperLeg": (222, 218, 206), "RightUpperLeg": (222, 218, 206),
    "LeftLowerLeg": (58, 40, 30), "RightLowerLeg": (58, 40, 30),
    "LeftFoot": (58, 40, 30), "RightFoot": (58, 40, 30),
}
V3_MATS = V3["MATS"]


def block(name, size, matrix, mat, round_edges=0.0, cylinder=False):
    bm = bmesh.new()
    if cylinder:
        d = min(size[1], size[2])
        bmesh.ops.create_cone(bm, cap_ends=True, segments=32, radius1=d / 2, radius2=d / 2, depth=size[0])
        bmesh.ops.transform(bm, matrix=ALONG_X, verts=bm.verts)
    else:
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=size, verts=bm.verts)
        bevel_sharp(bm, round_edges, 3)
    bmesh.ops.transform(bm, matrix=matrix, verts=bm.verts)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.transform(R2B)
    if round_edges or cylinder:
        me.shade_smooth()
        try:
            me.set_sharp_from_angle(angle=math.radians(35))
        except Exception:
            pass
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    scene.collection.objects.link(ob)
    return ob


for name, (centre, size) in R15.items():
    block("Body_" + name, size, T(*centre), material("body_" + name, UNIFORM[name], 0.0, 0.8),
          round_edges=0.25 if name == "Head" else 0.06)
for p in HARNESS:
    rgb, mat, refl = V3_MATS[p["mat"]]
    metal = mat == "Metal"
    block("Harness_" + p["name"], p["size"], T(*p["pos"]) @ R(*p["rot"]),
          material("harness_" + p["mat"], rgb, 0.85 if metal else 0.0, 0.3 if metal else 0.75),
          cylinder=p["shape"] == "Cylinder")

# Stage, lights, camera.
bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, 0))
bpy.context.active_object.data.materials.append(material("floor", (150, 152, 156), 0.0, 0.9))
world = bpy.data.worlds.new("World")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.32, 0.34, 0.38, 1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.6


def area(name, loc, power, size):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = power
    data.size = size
    ob = bpy.data.objects.new(name, data)
    scene.collection.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = (Vector((0, 0, 3.0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()


area("Key", (-6, -8, 9), 1400, 6)
area("Fill", (8, -4, 5), 500, 6)
area("Rim", (2, 9, 7), 900, 5)
area("Back", (-4, 9, 4), 500, 5)

scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = SAMPLES
try:
    scene.cycles.use_denoising = True
except Exception:
    pass
scene.render.resolution_x = 1024
scene.render.resolution_y = 1024
transforms = [i.identifier for i in scene.view_settings.bl_rna.properties["view_transform"].enum_items]
scene.view_settings.view_transform = "AgX" if "AgX" in transforms else "Filmic"

VIEWS = {  # Roblox-space camera position and target
    "front": ((0, 3.3, -11.5), (0, 2.9, 0), 55),
    "back": ((0, 3.6, 11.5), (0, 2.9, 0.3), 55),
    "three_quarter_back": ((-7.5, 4.6, 8.5), (0, 2.6, 0.3), 55),
    "three_quarter_front": ((7.5, 4.6, -8.5), (0, 2.6, 0), 55),
    "side": ((11.5, 3.0, 0.4), (0, 2.6, 0.4), 55),
    "closeup_back": ((-2.6, 3.9, 4.4), (0, 2.75, 0.7), 55),
    "closeup_box": ((4.2, 3.2, 2.6), (1.2, 2.1, 0.6), 50),
}
cam_data = bpy.data.cameras.new("Camera")
cam = bpy.data.objects.new("Camera", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam
os.makedirs(REVIEW_DIR, exist_ok=True)
for view, (loc_r, target_r, lens) in VIEWS.items():
    cam_data.lens = lens
    loc = R2B @ Vector(loc_r)
    target = R2B @ Vector(target_r)
    cam.location = loc
    cam.rotation_euler = (target - loc).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(REVIEW_DIR, "odm_gear_v4_%s.png" % view)
    bpy.ops.render.render(write_still=True)
    print("Rendered", scene.render.filepath)

os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
print("Saved", BLEND_PATH)
