"""
ODM block gear v3: the gear players see without any imported meshes.

Every piece is a plain Roblox Part (Block, Cylinder or Ball), so the game can
build it from code with nothing to import. The layout follows the ODM gear v2
Blender design (docs/odm-gear-v2-blender.md): belt and harness, a central
unit with a fan on the lower back, two gas tanks below it, anchor launchers
on the hips, long blade boxes hanging beside the thighs, and grips with blades.

This one script:
  1. defines the pieces (in Roblox world space on a standard blocky R15 body),
  2. writes roblox/ServerScriptService/AOT_BlockGearLayout.lua for the game,
  3. if run with Blender's Python (bpy), renders review images of exactly
     those parts to assets/odm/review/block_gear_v3_*.png.

Run from the repository root:
    python3 blender/odm/block_gear_v3.py              # layout only
    <bpy python> blender/odm/block_gear_v3.py         # layout + renders
    <bpy python> blender/odm/block_gear_v3.py -- --samples 32

Conventions: 1 unit = 1 stud. Roblox space: Y up, -Z = the character's
front, +X = the character's right. Rotations are Roblox CFrame.Angles(x, y, z)
in radians. A Roblox Cylinder runs along its X axis; its diameter is the
smaller of Size.Y and Size.Z.
"""

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
LAYOUT_PATH = os.path.join(REPO, "roblox", "ServerScriptService", "AOT_BlockGearLayout.lua")
REVIEW_DIR = os.path.join(REPO, "assets", "odm", "review")

ARGS = sys.argv[1:]
if "--" in ARGS:
    ARGS = ARGS[ARGS.index("--") + 1:]
SAMPLES = int(ARGS[ARGS.index("--samples") + 1]) if "--samples" in ARGS else 48

PI = math.pi

# Standard blocky R15 body (scale 1), centres in world space, feet on y = 0.
R15 = {
    "Head": ((0.0, 5.31, 0.0), (1.2, 1.2, 1.2)),
    "UpperTorso": ((0.0, 3.91, 0.0), (2.0, 1.6, 1.0)),
    "LowerTorso": ((0.0, 2.91, 0.0), (2.0, 0.4, 1.0)),
}
for _side, _sx in (("Left", -1), ("Right", 1)):
    R15[_side + "UpperArm"] = ((_sx * 1.5, 4.1255, 0.0), (1.0, 1.169, 1.0))
    R15[_side + "LowerArm"] = ((_sx * 1.5, 3.015, 0.0), (1.0, 1.052, 1.0))
    R15[_side + "Hand"] = ((_sx * 1.5, 2.339, 0.0), (1.0, 0.3, 1.0))
    R15[_side + "UpperLeg"] = ((_sx * 0.5, 2.1015, 0.0), (1.0, 1.217, 1.0))
    R15[_side + "LowerLeg"] = ((_sx * 0.5, 0.8965, 0.0), (1.0, 1.193, 1.0))
    R15[_side + "Foot"] = ((_sx * 0.5, 0.15, 0.0), (1.0, 0.3, 1.0))

# name: (RGB, Roblox material, reflectance)
MATS = {
    "steel": ((178, 183, 189), "Metal", 0.15),
    "darkSteel": ((58, 61, 67), "Metal", 0.05),
    "gunmetal": ((104, 108, 114), "Metal", 0.08),
    "black": ((30, 31, 34), "SmoothPlastic", 0.0),
    "leather": ((104, 66, 40), "Leather", 0.0),
    "darkLeather": ((70, 44, 28), "Leather", 0.0),
    "brass": ((176, 150, 92), "Metal", 0.1),
    "blade": ((222, 228, 234), "Metal", 0.35),
}

PIECES = []  # dicts: name, body, shape, size, pos (world), rot, mat, blade, fit


def add(name, body, shape, size, pos, rot=(0.0, 0.0, 0.0), mat="steel", blade=False, fit=False):
    """fit=True: the size follows the body part's size too (straps and bands)."""
    PIECES.append(dict(name=name, body=body, shape=shape, size=tuple(size), pos=tuple(pos),
                       rot=tuple(rot), mat=mat, blade=blade, fit=fit))


def rot_x(v, a):
    x, y, z = v
    return (x, y * math.cos(a) - z * math.sin(a), y * math.sin(a) + z * math.cos(a))


def rot_z(v, a):
    x, y, z = v
    return (x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a), z)


def offset(origin, local, rx=0.0, rz=0.0):
    """origin + local rotated by Angles(rx, 0, rz) (X first, as Roblox applies them)."""
    v = rot_z(local, rz)
    v = rot_x(v, rx)
    return (origin[0] + v[0], origin[1] + v[1], origin[2] + v[2])


LT, UT = "LowerTorso", "UpperTorso"
CYL_Z = (0.0, PI / 2, 0.0)  # cylinder running front-back
CYL_Y = (0.0, 0.0, PI / 2)  # cylinder running up-down

# Belt ------------------------------------------------------------------------
add("Belt", LT, "Block", (2.1, 0.26, 1.1), (0, 2.92, 0), mat="leather", fit=True)
add("BeltBuckle", LT, "Block", (0.36, 0.3, 0.05), (0, 2.92, -0.57), mat="steel")
add("BeltBuckleBar", LT, "Block", (0.24, 0.06, 0.06), (0, 2.92, -0.6), mat="darkSteel")

# Layout follows the anime gear and the usual Roblox AoT game gear: a compact
# central unit on the lower back with a wire reel and an anchor launcher at
# each hip, and on each side a long blade box (scabbard) that hangs from the
# hip and runs BACKWARD, with its gas tank riding on top of it.

# Central unit on the lower back --------------------------------------------------
# A round hub with a domed lid in the middle, a big open wire-reel drum on
# each side, J-hooks hanging under the drums, small fins on top, and the two
# exhaust arms underneath.
HUB = (0.0, 3.0, 0.72)
add("HubDrum", LT, "Cylinder", (0.34, 0.84, 0.84), HUB, CYL_Z, mat="gunmetal")
add("HubRim", LT, "Cylinder", (0.06, 0.9, 0.9), (0, 3.0, 0.88), CYL_Z, mat="steel")
add("HubDome", LT, "Ball", (0.66, 0.66, 0.66), (0, 3.0, 0.74), mat="gunmetal")
add("HubCap", LT, "Cylinder", (0.05, 0.4, 0.4), (0, 3.0, 1.02), CYL_Z, mat="steel")
add("HubCapBolt", LT, "Cylinder", (0.04, 0.12, 0.12), (0, 3.0, 1.05), CYL_Z, mat="darkSteel")
add("HubLug", LT, "Cylinder", (0.12, 0.14, 0.14), (0, 3.44, 0.78), CYL_Y, mat="steel")
add("HubFin", LT, "Block", (0.05, 0.2, 0.22), (0, 3.5, 0.7), mat="black")
REEL_X, REEL_R, REEL_W = 0.64, 0.44, 0.32
for sx, side in ((-1, "Left"), (1, "Right")):
    cx = sx * REEL_X
    cy, cz = 3.0, 0.7
    # Bridge from the hub to the drum.
    add(side + "ReelBridge", LT, "Block", (0.2, 0.24, 0.3), (sx * 0.44, cy, cz + 0.02), mat="darkSteel")
    # An open reel: a dark core with the wire on it inside a cage. Each end
    # ring is made of eight short blocks so you can see in between the bars.
    add(side + "ReelCore", LT, "Cylinder", (REEL_W - 0.04, 0.5, 0.5), (cx, cy, cz), mat="black")
    seg = 2 * REEL_R * math.tan(PI / 8) + 0.03
    for end_sx in (-1, 1):
        ex = cx + end_sx * (REEL_W / 2)
        for k in range(8):
            a = k * PI / 4
            add(side + "ReelRing", LT, "Block", (0.07, 0.1, seg),
                (ex, cy + REEL_R * math.sin(a), cz + REEL_R * math.cos(a)), (PI / 2 - a, 0, 0), mat="gunmetal")
    for k in range(4):
        a = k * PI / 2 + PI / 4
        add(side + "ReelBar", LT, "Block", (REEL_W, 0.08, 0.1),
            (cx, cy + REEL_R * math.sin(a), cz + REEL_R * math.cos(a)), (PI / 2 - a, 0, 0), mat="gunmetal")
    # Outer face: spokes to an axle cap, with bolts.
    outer = cx + sx * (REEL_W / 2 + 0.02)
    add(side + "ReelAxle", LT, "Cylinder", (0.08, 0.22, 0.22), (outer, cy, cz), mat="steel")
    for k in range(4):
        a = k * PI / 2
        add(side + "ReelSpoke", LT, "Block", (0.05, 0.06, REEL_R),
            (outer, cy + REEL_R / 2 * math.sin(a), cz + REEL_R / 2 * math.cos(a)), (-a, 0, 0), mat="gunmetal")
        b = a + PI / 4
        add(side + "ReelBolt", LT, "Cylinder", (0.04, 0.07, 0.07),
            (outer, cy + REEL_R * math.sin(b), cz + REEL_R * math.cos(b)), mat="steel")
    # Fin on top of the drum.
    add(side + "ReelFin", LT, "Block", (0.05, 0.2, 0.24), (cx - sx * 0.1, cy + REEL_R + 0.1, cz - 0.04), mat="black")
    # J-hook hanging under the outer side of the drum: a stem down, a foot
    # out to the side, a tip up.
    hx = cx + sx * 0.1
    hz = cz + 0.12
    add(side + "ReelHookStem", LT, "Block", (0.12, 0.46, 0.12), (hx, cy - REEL_R - 0.1, hz), mat="gunmetal")
    add(side + "ReelHookFoot", LT, "Block", (0.3, 0.1, 0.12), (hx + sx * 0.09, cy - REEL_R - 0.3, hz), mat="gunmetal")
    add(side + "ReelHookTip", LT, "Block", (0.1, 0.2, 0.12), (hx + sx * 0.2, cy - REEL_R - 0.21, hz), mat="gunmetal")
# Gas exhaust: two nozzles under the back of the unit, angled back and down.
# This is where the gas blasts out (AOT_VFXClient emits from GAS_NOZZLES).
NOZZLE_TILT = 0.45  # radians below straight back
GAS_NOZZLES = []
add("ExhaustManifold", LT, "Block", (0.7, 0.16, 0.3), (0, 2.62, 0.76), mat="darkSteel")
for sx, side in ((-1, "Left"), (1, "Right")):
    base = (sx * 0.2, 2.6, 0.86)
    # A cylinder turned to run front-back (Y = pi/2), then tilted about X so
    # its back end points down.
    length = 0.42
    centre = offset(base, (0, 0, length / 2), rx=NOZZLE_TILT)
    add(side + "ExhaustNozzle", LT, "Block", (0.18, 0.18, length), centre, (NOZZLE_TILT, 0, 0), mat="darkSteel")
    add(side + "ExhaustRidge", LT, "Block", (0.06, 0.05, length * 0.8), offset(centre, (0, 0.1, 0), rx=NOZZLE_TILT),
        (NOZZLE_TILT, 0, 0), mat="steel")
    mouth = offset(base, (0, 0, length), rx=NOZZLE_TILT)
    add(side + "ExhaustMouth", LT, "Cylinder", (0.08, 0.26, 0.26), mouth, (NOZZLE_TILT, PI / 2, 0), mat="steel")
    add(side + "ExhaustBore", LT, "Cylinder", (0.03, 0.17, 0.17), offset(base, (0, 0, length + 0.04), rx=NOZZLE_TILT),
        (NOZZLE_TILT, PI / 2, 0), mat="black")
    direction = offset((0, 0, 0), (0, 0, 1), rx=NOZZLE_TILT)
    GAS_NOZZLES.append((side, offset(base, (0, 0, length + 0.06), rx=NOZZLE_TILT), direction))
for sx, side in ((-1, "Left"), (1, "Right")):
    # Anchor launcher at the hip, pointing forward, muzzle just past the hip.
    add(side + "Launcher", LT, "Cylinder", (1.0, 0.3, 0.3), (sx * 0.93, 2.86, 0.02), CYL_Z, mat="darkSteel")
    add(side + "LauncherBand", LT, "Cylinder", (0.08, 0.36, 0.36), (sx * 0.93, 2.86, 0.3), CYL_Z, mat="steel")
    add(side + "LauncherMuzzle", LT, "Cylinder", (0.1, 0.36, 0.36), (sx * 0.93, 2.86, -0.5), CYL_Z, mat="steel")
    add(side + "AnchorTip", LT, "Ball", (0.2, 0.2, 0.2), (sx * 0.93, 2.86, -0.58), mat="darkSteel")
    add(side + "LauncherArm", LT, "Block", (0.3, 0.12, 0.5), (sx * 0.8, 2.86, 0.42), mat="darkSteel")

CABLE_ORIGINS = {"Left": (-0.93, 2.86, -0.62), "Right": (0.93, 2.86, -0.62)}

# Blade boxes (scabbards) with gas tanks on top -----------------------------------
for sx, side in ((-1, "Left"), (1, "Right")):
    tilt = 0.28  # positive Angles X lowers the back (+Z) end
    centre = (sx * 1.27, 2.18, 0.78)
    w, h, L = 0.44, 0.74, 2.7
    add(side + "BladeBox", LT, "Block", (w, h, L), centre, (tilt, 0, 0), mat="steel")
    add(side + "BladeBoxFront", LT, "Block", (w + 0.06, h + 0.06, 0.2), offset(centre, (0, 0, -L / 2 + 0.06), rx=tilt),
        (tilt, 0, 0), mat="black")
    add(side + "BladeBoxBack", LT, "Block", (w + 0.06, h + 0.06, 0.26), offset(centre, (0, 0, L / 2 - 0.1), rx=tilt),
        (tilt, 0, 0), mat="black")
    for slot in range(4):
        y = -h / 2 + h * (slot + 0.5) / 4
        add(side + "BladeBoxSlot", LT, "Block", (0.03, 0.05, L - 0.8), offset(centre, (sx * (w / 2 + 0.01), y, 0.05), rx=tilt),
            (tilt, 0, 0), mat="darkSteel")
    # Blade grips' docking sockets on the front face.
    for dy in (-0.16, 0.16):
        add(side + "BladeBoxSocket", LT, "Block", (0.26, 0.16, 0.08), offset(centre, (0, dy, -L / 2 - 0.06), rx=tilt),
            (tilt, 0, 0), mat="darkSteel")
    # Gas tank riding on top of the box, toward the back.
    r = 0.22
    tank = offset(centre, (0, h / 2 + r - 0.02, 0.25), rx=tilt)
    tank_len = 1.9
    add(side + "GasTank", LT, "Cylinder", (tank_len, r * 2, r * 2), tank, (tilt, PI / 2, 0), mat="steel")
    add(side + "GasTankEnd", LT, "Ball", (r * 2,) * 3, offset(tank, (0, 0, tank_len / 2), rx=tilt), mat="steel")
    add(side + "GasTankNeck", LT, "Cylinder", (0.22, 0.2, 0.2), offset(tank, (0, 0, -tank_len / 2 - 0.08), rx=tilt),
        (tilt, PI / 2, 0), mat="darkSteel")
    add(side + "GasTankValve", LT, "Cylinder", (0.08, 0.26, 0.26), offset(tank, (0, 0, -tank_len / 2 - 0.22), rx=tilt),
        (tilt, PI / 2, 0), mat="brass")
    for along in (-0.45, 0.5):
        add(side + "GasTankStrap", LT, "Cylinder", (0.07, r * 2 + 0.05, r * 2 + 0.05), offset(tank, (0, 0, along), rx=tilt),
            (tilt, PI / 2, 0), mat="darkSteel")
    # Hose from the tank valve up to the central unit.
    valve = offset(tank, (0, 0, -tank_len / 2 - 0.22), rx=tilt)
    unit_side = (sx * 0.5, 3.1, 0.62)
    hx, hy, hz = (unit_side[i] - valve[i] for i in range(3))
    hose_len = math.sqrt(hx * hx + hy * hy + hz * hz)
    mid = tuple((unit_side[i] + valve[i]) / 2 for i in range(3))
    # Cylinder runs along X: yaw it toward the hose direction, then pitch it.
    yaw = math.atan2(-hz, hx)
    pitch = math.atan2(hy, math.hypot(hx, hz))
    add(side + "GasHose", LT, "Cylinder", (hose_len, 0.09, 0.09), mid, (0, yaw, pitch), mat="black")
    # Hanger from the belt down to the box.
    add(side + "BoxHanger", LT, "Block", (0.08, 0.5, 0.18), (sx * 1.06, 2.6, 0.2), mat="darkLeather")
    add(side + "BoxBracket", LT, "Block", (0.22, 0.12, 0.34), (sx * 1.14, 2.38, 0.2), mat="darkSteel")

# Harness on the upper torso -----------------------------------------------------
FRONT, BACK = -0.53, 0.53
for sx in (-1, 1):
    add("ChestStrap", UT, "Block", (0.15, 1.6, 0.05), (sx * 0.42, 3.91, FRONT), mat="leather", fit=True)
    add("ShoulderStrap", UT, "Block", (0.15, 0.05, 1.06), (sx * 0.42, 4.735, 0), mat="leather", fit=True)
    add("ChestRing", UT, "Cylinder", (0.04, 0.16, 0.16), (sx * 0.42, 3.55, FRONT - 0.03), CYL_Z, mat="steel")
add("ChestBand", UT, "Block", (1.2, 0.13, 0.05), (0, 4.36, FRONT - 0.01), mat="leather", fit=True)
for x in (-0.42, 0, 0.42):
    add("ChestBuckle", UT, "Block", (0.18, 0.18, 0.04), (x, 4.36, FRONT - 0.04), mat="steel")
# Back: an X of straps with a round plate where they cross, and a top band.
diag = math.hypot(1.2, 1.25)
ang = math.atan2(1.25, 1.2)
for sx in (-1, 1):
    add("BackStrap", UT, "Block", (diag, 0.15, 0.05), (0, 3.85, BACK), (0, 0, sx * ang), mat="leather", fit=True)
add("BackBand", UT, "Block", (1.5, 0.13, 0.05), (0, 4.4, BACK + 0.005), mat="leather", fit=True)
add("BackPlate", UT, "Cylinder", (0.05, 0.3, 0.3), (0, 3.85, BACK + 0.03), CYL_Z, mat="steel")

# Leg straps: two bands round each thigh, one under each knee, a strap down the
# front of the thigh, and buckles -----------------------------------------------
for sx, side in ((-1, "Left"), (1, "Right")):
    thigh = side + "UpperLeg"
    cx, cy, _ = R15[thigh][0]
    for dy in (0.3, -0.25):
        add(side + "ThighBand", thigh, "Block", (1.06, 0.11, 1.06), (cx, cy + dy, 0), mat="leather", fit=True)
        add(side + "ThighBuckle", thigh, "Block", (0.16, 0.15, 0.04), (cx + sx * 0.2, cy + dy, -0.55), mat="steel")
    add(side + "ThighStrap", thigh, "Block", (0.12, 1.0, 0.04), (cx + sx * 0.2, cy + 0.1, -0.53), mat="leather", fit=True)
    add(side + "ThighStrapBack", thigh, "Block", (0.12, 0.9, 0.04), (cx + sx * 0.2, cy + 0.15, 0.53), mat="leather", fit=True)
    calf = side + "LowerLeg"
    ccx, ccy, _ = R15[calf][0]
    add(side + "CalfBand", calf, "Block", (1.06, 0.11, 1.06), (ccx, ccy + 0.3, 0), mat="leather", fit=True)
    add(side + "CalfBuckle", calf, "Block", (0.16, 0.15, 0.04), (ccx + sx * 0.2, ccy + 0.3, -0.55), mat="steel")

# Grips and blades. With the arm hanging, a hand's -Z faces forward. -----------
for sx, side in ((-1, "Left"), (1, "Right")):
    hand = side + "Hand"
    hx, hy, _ = R15[hand][0]
    add(side + "Grip", hand, "Block", (0.3, 0.34, 0.95), (hx, hy - 0.05, -0.05), mat="darkSteel")
    add(side + "GripGuard", hand, "Block", (0.06, 0.34, 0.6), (hx + sx * 0.17, hy - 0.08, -0.05), mat="steel")
    add(side + "Trigger", hand, "Block", (0.1, 0.3, 0.12), (hx, hy - 0.3, -0.3), mat="black")
    add(side + "GripLever", hand, "Block", (0.08, 0.08, 0.5), (hx, hy + 0.16, -0.15), mat="steel")
    add(side + "BladeMount", hand, "Block", (0.26, 0.38, 0.16), (hx, hy - 0.04, -0.58), mat="steel")
    add(side + "Blade", hand, "Block", (0.04, 0.3, 3.5), (hx, hy - 0.04, -0.66 - 1.75), mat="blade", blade=True)
    add(side + "BladeEdge", hand, "Block", (0.05, 0.06, 3.5), (hx, hy - 0.2, -0.66 - 1.75), mat="steel", blade=True)


# ---------------------------------------------------------------------------
# Hook head (harpoon anchor). Local space: the origin is the eye at the back
# where the wire ties on, and the point faces -Z (CFrame.lookAt's forward).
# The game draws it at the end of each cable (AOT_HookVisualsClient).
# ---------------------------------------------------------------------------
HOOK_PIECES = []


def hook_add(name, shape, size, pos, rot=(0.0, 0.0, 0.0), mat="darkSteel"):
    HOOK_PIECES.append(dict(name=name, shape=shape, size=tuple(size), pos=tuple(pos), rot=tuple(rot), mat=mat))


hook_add("Eye", "Cylinder", (0.14, 0.3, 0.3), (0, 0, -0.05), CYL_Z, mat="steel")
hook_add("Shaft", "Cylinder", (0.7, 0.16, 0.16), (0, 0, -0.45), CYL_Z)
hook_add("Collar", "Cylinder", (0.1, 0.26, 0.26), (0, 0, -0.78), CYL_Z, mat="steel")
# Point: a four-blade broadhead. Each blade is a Roblox wedge lying with its
# flat bottom on the hook's axis, so its sharp edge runs to the tip at -Z and
# its tall end faces back toward the eye.
TIP_LEN, TIP_H, TIP_T = 0.62, 0.24, 0.07
tip_centre_z = -0.8 - TIP_LEN / 2
for k in range(4):
    a = k * PI / 2
    # Rz(a) applied to (0, TIP_H / 2, z)
    hook_add("Blade%d" % k, "Wedge", (TIP_T, TIP_H, TIP_LEN),
             (-math.sin(a) * TIP_H / 2, math.cos(a) * TIP_H / 2, tip_centre_z), (0, 0, a), mat="steel")
hook_add("TipCore", "Block", (0.09, 0.09, TIP_LEN * 0.7), (0, 0, -0.8 - TIP_LEN * 0.35), mat="steel")
z = -0.8 - TIP_LEN
HOOK_TIP_DEPTH = -z  # how far the point reaches in front of the eye

# Harness pieces (belt, upper-body straps, leg straps). The mesh gear
# (blender/odm/odm_gear_v4.py) has no straps of its own and keeps these.
HARNESS_PREFIXES = ("Belt", "Chest", "Shoulder", "BackStrap", "BackBand", "BackPlate")


def is_harness(name):
    return name.startswith(HARNESS_PREFIXES) or "Thigh" in name or "Calf" in name


# ---------------------------------------------------------------------------
# Lua layout
# ---------------------------------------------------------------------------

def lua_vec(v):
    return "Vector3.new(" + ", ".join("%.4f" % (0.0 if abs(c) < 5e-5 else c) for c in v) + ")"


def write_layout():
    lines = [
        "-- AOT ODM block gear v3 layout: the gear built from plain Parts.",
        "-- ModuleScript: ServerScriptService/AOT_BlockGearLayout",
        "-- GENERATED by blender/odm/block_gear_v3.py. Don't edit by hand: change the",
        "-- script and run `python3 blender/odm/block_gear_v3.py` from the repo root.",
        "-- Used by AOT_CharacterBuilder when no imported gear meshes are present.",
        "-- Review renders: assets/odm/review/block_gear_v3_*.png",
        "",
        "local Layout = {}",
        "",
        "-- Body part sizes of the blocky R15 body the gear was fitted to.",
        "Layout.MannequinSizes = {",
    ]
    for name in sorted(R15):
        lines.append("\t%s = %s," % (name, lua_vec(R15[name][1])))
    lines += ["}", "", "-- Cable muzzles on the anchor launchers, in LowerTorso space."]
    lt_centre = R15[LT][0]
    for side in ("Left", "Right"):
        o = CABLE_ORIGINS[side]
        lines.append("Layout.%sCableOrigin = %s" % (side, lua_vec([o[i] - lt_centre[i] for i in range(3)])))
    lines += ["", "-- Gas exhaust nozzle mouths, in LowerTorso space, and the way the gas blows."]
    lines.append("Layout.GasNozzles = {")
    for side, pos, direction in GAS_NOZZLES:
        local = [pos[i] - lt_centre[i] for i in range(3)]
        lines.append("\t{ Name = \"AOT_GasNozzle%s\", Position = %s, Direction = %s }," % (side, lua_vec(local), lua_vec(direction)))
    lines.append("}")
    lines += [
        "",
        "-- Each piece: name, R15 body part, Part shape, size, offset from the body",
        "-- part's centre (part space), rotation (CFrame.Angles, radians), colour,",
        "-- material, reflectance, Blade (a hand blade: hidden while reloading or",
        "-- dull), Fit (size follows the body part's size, for straps) and Harness",
        "-- (a strap or buckle: also used with the imported mesh gear).",
        "Layout.Pieces = {",
    ]
    for p in PIECES:
        centre = R15[p["body"]][0]
        local = [p["pos"][i] - centre[i] for i in range(3)]
        rgb, material, refl = MATS[p["mat"]]
        lines.append(
            "\t{ Name = %s, BodyPart = %s, Shape = %s, Size = %s, Offset = %s, Rotation = %s, "
            "Color = Color3.fromRGB(%d, %d, %d), Material = %s, Reflectance = %.2f, Blade = %s, Fit = %s, Harness = %s },"
            % ('"%s"' % p["name"], '"%s"' % p["body"], '"%s"' % p["shape"], lua_vec(p["size"]), lua_vec(local),
               lua_vec(p["rot"]), rgb[0], rgb[1], rgb[2], '"%s"' % material, refl,
               "true" if p["blade"] else "false", "true" if p["fit"] else "false",
               "true" if is_harness(p["name"]) else "false"))
    lines += ["}", "", "return Layout", ""]
    with open(LAYOUT_PATH, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    print("Wrote %s with %d pieces." % (LAYOUT_PATH, len(PIECES)))


HOOK_LAYOUT_PATH = os.path.join(REPO, "roblox", "ReplicatedStorage", "AOT_Shared", "AOT_HookHeadLayout.lua")


def write_hook_layout():
    lines = [
        "-- AOT hook head layout: the harpoon drawn at the end of every ODM cable.",
        "-- ModuleScript: ReplicatedStorage/AOT_Shared/AOT_HookHeadLayout",
        "-- GENERATED by blender/odm/block_gear_v3.py. Don't edit by hand.",
        "-- Used by AOT_HookVisualsClient. Review render: assets/odm/review/block_gear_v3_hook_closeup.png",
        "--",
        "-- Pieces are in the hook's own space: origin at the eye where the wire",
        "-- ties on, point toward -Z (CFrame.lookAt's forward). Shapes: Block,",
        "-- Cylinder (runs along X), Ball, Wedge (a WedgePart).",
        "",
        "local Layout = {}",
        "",
        "Layout.TipDepth = %.4f -- how far the point reaches in front of the eye" % HOOK_TIP_DEPTH,
        "",
        "Layout.Pieces = {",
    ]
    for p in HOOK_PIECES:
        rgb, material, refl = MATS[p["mat"]]
        lines.append(
            "\t{ Name = %s, Shape = %s, Size = %s, Offset = %s, Rotation = %s, "
            "Color = Color3.fromRGB(%d, %d, %d), Material = %s, Reflectance = %.2f },"
            % ('"%s"' % p["name"], '"%s"' % p["shape"], lua_vec(p["size"]), lua_vec(p["pos"]), lua_vec(p["rot"]),
               rgb[0], rgb[1], rgb[2], '"%s"' % material, refl))
    lines += ["}", "", "return Layout", ""]
    with open(HOOK_LAYOUT_PATH, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    print("Wrote %s with %d pieces." % (HOOK_LAYOUT_PATH, len(HOOK_PIECES)))


write_layout()
write_hook_layout()


# ---------------------------------------------------------------------------
# Studio preview model: build/AOT_ODMGear_Preview.rbxmx
# A blocky R15 stand-in wearing the gear, all anchored Parts, so it can be
# dropped into Studio (right-click Workspace > Insert from File) and looked
# at without pressing Play. Leather is shown as SmoothPlastic here (the game
# itself uses the Leather material).
# ---------------------------------------------------------------------------
PREVIEW_PATH = os.path.join(REPO, "build", "AOT_ODMGear_Preview.rbxmx")
SHAPE_TOKENS = {"Ball": 0, "Block": 1, "Cylinder": 2, "Wedge": 3}
MATERIAL_TOKENS = {"SmoothPlastic": 272, "Metal": 1088, "Leather": 272}


def angles_matrix(rx, ry, rz):
    """Rows of CFrame.Angles(rx, ry, rz) = Rx * Ry * Rz."""
    cx, sx_, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
    rxm = ((1, 0, 0), (0, cx, -sx_), (0, sx_, cx))
    rym = ((cy, 0, sy), (0, 1, 0), (-sy, 0, cy))
    rzm = ((cz, -sz, 0), (sz, cz, 0), (0, 0, 1))

    def mul(a, b):
        return tuple(tuple(sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)) for i in range(3))

    return mul(mul(rxm, rym), rzm)


def write_preview():
    from xml.sax.saxutils import escape
    ref = [0]

    def next_ref():
        ref[0] += 1
        return "RBXPREVIEW%06d" % ref[0]

    def part_xml(name, shape, size, pos, rot, rgb, material, refl, indent):
        m = angles_matrix(*rot)
        cf = "".join("<%s>%.6f</%s>" % (k, v, k) for k, v in (
            ("X", pos[0]), ("Y", pos[1]), ("Z", pos[2]),
            ("R00", m[0][0]), ("R01", m[0][1]), ("R02", m[0][2]),
            ("R10", m[1][0]), ("R11", m[1][1]), ("R12", m[1][2]),
            ("R20", m[2][0]), ("R21", m[2][1]), ("R22", m[2][2])))
        color = (255 << 24) | (rgb[0] << 16) | (rgb[1] << 8) | rgb[2]
        t = "\t" * indent
        return "\n".join([
            t + '<Item class="Part" referent="%s">' % next_ref(),
            t + "\t<Properties>",
            t + '\t\t<string name="Name">%s</string>' % escape(name),
            t + '\t\t<bool name="Anchored">true</bool>',
            t + '\t\t<bool name="CanCollide">false</bool>',
            t + '\t\t<bool name="CanQuery">false</bool>',
            t + '\t\t<bool name="CanTouch">false</bool>',
            t + '\t\t<CoordinateFrame name="CFrame">%s</CoordinateFrame>' % cf,
            t + '\t\t<Vector3 name="size"><X>%.4f</X><Y>%.4f</Y><Z>%.4f</Z></Vector3>' % tuple(size),
            t + '\t\t<Color3uint8 name="Color3uint8">%d</Color3uint8>' % color,
            t + '\t\t<token name="Material">%d</token>' % MATERIAL_TOKENS.get(material, 272),
            t + '\t\t<token name="shape">%d</token>' % SHAPE_TOKENS[shape],
            t + '\t\t<float name="Reflectance">%.2f</float>' % refl,
            t + '\t\t<token name="TopSurface">0</token>',
            t + '\t\t<token name="BottomSurface">0</token>',
            t + "\t</Properties>",
            t + "</Item>",
        ])

    def folder_xml(name, children, indent):
        t = "\t" * indent
        return "\n".join([
            t + '<Item class="Folder" referent="%s">' % next_ref(),
            t + '\t<Properties><string name="Name">%s</string></Properties>' % name,
            *children,
            t + "</Item>",
        ])

    body = [part_xml(name, "Block", size, centre, (0, 0, 0), UNIFORM_RGB[name], "SmoothPlastic", 0, 3)
            for name, (centre, size) in sorted(R15.items())]
    gear = []
    for p in PIECES:
        rgb, material, refl = MATS[p["mat"]]
        gear.append(part_xml(p["name"], p["shape"], p["size"], p["pos"], p["rot"], rgb, material, refl, 3))
    lines = [
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" version="4">',
        '\t<Item class="Model" referent="%s">' % next_ref(),
        '\t\t<Properties><string name="Name">AOT_ODMGear_Preview</string></Properties>',
        folder_xml("Body", body, 2),
        folder_xml("Gear", gear, 2),
        "\t</Item>",
        "</roblox>",
        "",
    ]
    os.makedirs(os.path.dirname(PREVIEW_PATH), exist_ok=True)
    with open(PREVIEW_PATH, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    print("Wrote %s (%d body parts, %d gear parts)." % (PREVIEW_PATH, len(body), len(gear)))


# In-game uniform colours (AOT_CharacterBuilder), used by the preview and renders.
UNIFORM_RGB = {
    "Head": (234, 184, 146), "UpperTorso": (176, 150, 104), "LowerTorso": (222, 218, 206),
    "LeftUpperArm": (176, 150, 104), "RightUpperArm": (176, 150, 104),
    "LeftLowerArm": (176, 150, 104), "RightLowerArm": (176, 150, 104),
    "LeftHand": (234, 184, 146), "RightHand": (234, 184, 146),
    "LeftUpperLeg": (222, 218, 206), "RightUpperLeg": (222, 218, 206),
    "LeftLowerLeg": (58, 40, 30), "RightLowerLeg": (58, 40, 30),
    "LeftFoot": (58, 40, 30), "RightFoot": (58, 40, 30),
}
write_preview()

# ---------------------------------------------------------------------------
# Review renders (only with Blender's Python)
# ---------------------------------------------------------------------------
try:
    import bpy  # noqa: E402
    from mathutils import Matrix, Vector  # noqa: E402
except ImportError:
    print("bpy not available: layout written, renders skipped.")
    sys.exit(0)

R2B = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def roblox_matrix(pos, rot):
    rx, ry, rz = rot
    m = Matrix.Rotation(rx, 4, "X") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rz, 4, "Z")
    return Matrix.Translation(pos) @ m


bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
_mat_cache = {}


def material(key, rgb, metallic, roughness):
    if key in _mat_cache:
        return _mat_cache[key]
    m = bpy.data.materials.new(key)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    lin = [((c / 255.0 + 0.055) / 1.055) ** 2.4 if c / 255.0 > 0.04045 else c / 255.0 / 12.92 for c in rgb]
    bsdf.inputs["Base Color"].default_value = (*lin, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    _mat_cache[key] = m
    return m


def gear_material(key):
    rgb, mat, refl = MATS[key]
    metal = mat == "Metal"
    return material("gear_" + key, rgb, 0.85 if metal else 0.0, 0.3 - refl * 0.4 if metal else 0.75)


def bevel(ob, width):
    mod = ob.modifiers.new("Bevel", "BEVEL")
    mod.width = width
    mod.segments = 2
    mod.limit_method = "ANGLE"


def make_shape(name, shape, size, matrix, mat):
    sx, sy, sz = size
    if shape == "Block":
        bpy.ops.mesh.primitive_cube_add(size=1.0)
        ob = bpy.context.active_object
        ob.scale = (sx, sy, sz)
        bpy.ops.object.transform_apply(scale=True)
        if name.startswith("Body_"):
            bevel(ob, 0.06)  # Roblox's blocky R15 body parts have rounded edges
    elif shape == "Cylinder":
        d = min(sy, sz)
        bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=d / 2, depth=sx, rotation=(0, PI / 2, 0))
        ob = bpy.context.active_object
        bpy.ops.object.transform_apply(rotation=True)
    elif shape == "Wedge":
        # Roblox WedgePart: slope from the top-back edge down to the bottom-front edge.
        hx, hy, hz = sx / 2, sy / 2, sz / 2
        verts = [(-hx, -hy, -hz), (-hx, -hy, hz), (-hx, hy, hz), (hx, -hy, -hz), (hx, -hy, hz), (hx, hy, hz)]
        faces = [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (0, 2, 5, 3)]
        me = bpy.data.meshes.new(name)
        me.from_pydata(verts, [], faces)
        me.update()
        ob = bpy.data.objects.new(name, me)
        scene.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
    else:
        d = min(size)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=d / 2)
        ob = bpy.context.active_object
    ob.name = name
    ob.matrix_world = R2B @ matrix
    if shape != "Block" or name.startswith("Body_"):
        bpy.ops.object.shade_smooth()  # gear blocks stay flat-shaded, like Roblox Parts
    ob.data.materials.append(mat)
    return ob


# Mannequin in the in-game uniform colours (AOT_CharacterBuilder).
UNIFORM = {
    "Head": (234, 184, 146), "UpperTorso": (176, 150, 104), "LowerTorso": (222, 218, 206),
    "LeftUpperArm": (176, 150, 104), "RightUpperArm": (176, 150, 104),
    "LeftLowerArm": (176, 150, 104), "RightLowerArm": (176, 150, 104),
    "LeftHand": (234, 184, 146), "RightHand": (234, 184, 146),
    "LeftUpperLeg": (222, 218, 206), "RightUpperLeg": (222, 218, 206),
    "LeftLowerLeg": (58, 40, 30), "RightLowerLeg": (58, 40, 30),
    "LeftFoot": (58, 40, 30), "RightFoot": (58, 40, 30),
}
for name, (centre, size) in R15.items():
    ob = make_shape("Body_" + name, "Block", size, roblox_matrix(centre, (0, 0, 0)),
                    material("body_" + name, UNIFORM[name], 0.0, 0.8))
    ob.modifiers["Bevel"].width = 0.06 if name != "Head" else 0.25
# Gear parts get no bevel: Roblox Parts have sharp edges, so the renders show
# them as they will look in game.

for i, p in enumerate(PIECES):
    make_shape("%03d_%s" % (i, p["name"]), p["shape"], p["size"], roblox_matrix(p["pos"], p["rot"]),
               gear_material(p["mat"]))

# Stage: floor, lights, world.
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
    direction = Vector((0, 0, 3.2)) - Vector(loc)
    ob.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


area("Key", (-6, -8, 9), 1400, 6)
area("Fill", (8, -4, 5), 500, 6)
area("Rim", (2, 9, 7), 900, 5)

scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = SAMPLES
try:
    scene.cycles.use_denoising = True
except Exception:
    pass
scene.render.resolution_x = 1024
scene.render.resolution_y = 1024
scene.view_settings.view_transform = "AgX" if "AgX" in [i.identifier for i in scene.view_settings.bl_rna.properties["view_transform"].enum_items] else "Filmic"

# Camera positions in Roblox space (front is -Z), converted to Blender.
VIEWS = {
    "front": ((0, 3.3, -11.5), (0, 3.0, 0)),
    "back": ((0, 3.6, 11.5), (0, 3.0, 0)),
    "three_quarter": ((7.5, 5.0, -8.5), (0, 2.9, 0)),
    "side": ((11.5, 3.3, 1.0), (0, 2.9, 0)),
}
cam_data = bpy.data.cameras.new("Camera")
cam_data.lens = 55
cam = bpy.data.objects.new("Camera", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam
os.makedirs(REVIEW_DIR, exist_ok=True)
for view, (loc_r, target_r) in VIEWS.items():
    loc = R2B @ Vector(loc_r)
    target = R2B @ Vector(target_r)
    cam.location = loc
    cam.rotation_euler = (target - loc).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(REVIEW_DIR, "block_gear_v3_%s.png" % view)
    bpy.ops.render.render(write_still=True)
    print("Rendered", scene.render.filepath)

# ---------------------------------------------------------------------------
# Hooks render: two hooks bitten into a wall ahead, wires from the launchers.
# Uses the same hook head pieces and cable width/colour as the game.
# ---------------------------------------------------------------------------
CABLE_WIDTH = 0.1  # keep in step with AOT_ODMConfig.CableWidth
CABLE_RGB = (52, 54, 58)  # AOT_ODMConfig.CableColor


def look_at(eye, target):
    """Roblox-style CFrame.lookAt as a 4x4 matrix (looks down -Z)."""
    eye, target = Vector(eye), Vector(target)
    forward = (target - eye).normalized()
    up = Vector((0, 1, 0))
    if abs(forward.dot(up)) > 0.99:
        up = Vector((0, 0, 1))
    right = forward.cross(up).normalized()
    up2 = right.cross(forward).normalized()
    m = Matrix((right, up2, -forward)).transposed().to_4x4()
    m.translation = eye
    return m


hook_objects = []
wall_z = -16.0
for side, aim in (("Left", (-5.0, 11.0, wall_z)), ("Right", (5.5, 12.5, wall_z))):
    origin = Vector(CABLE_ORIGINS[side])
    tip = Vector(aim)
    direction = (tip - origin).normalized()
    eye = tip - direction * (HOOK_TIP_DEPTH * 0.55)  # the point is bitten into the wall
    root = look_at(eye, tip)
    for p in HOOK_PIECES:
        part = root @ roblox_matrix(p["pos"], p["rot"])
        hook_objects.append(make_shape("Hook_%s_%s" % (side, p["name"]), p["shape"], p["size"], part,
                                       gear_material(p["mat"])))
    length = (eye - origin).length
    mid = (eye + origin) / 2
    cable = look_at(mid, eye) @ roblox_matrix((0, 0, 0), (0, PI / 2, 0))
    hook_objects.append(make_shape("Cable_" + side, "Cylinder", (length, CABLE_WIDTH, CABLE_WIDTH), cable,
                                   material("cable", CABLE_RGB, 0.6, 0.4)))
wall = make_shape("Wall", "Block", (40, 30, 1), roblox_matrix((0, 15, wall_z - 0.5), (0, 0, 0)),
                  material("wall", (196, 186, 166), 0.0, 0.9))
hook_objects.append(wall)

cam_data.lens = 40
loc = R2B @ Vector((6.0, 6.5, 8.0))
target = R2B @ Vector((-0.5, 6.5, -10.0))
cam.location = loc
cam.rotation_euler = (target - loc).to_track_quat("-Z", "Y").to_euler()
scene.render.filepath = os.path.join(REVIEW_DIR, "block_gear_v3_hooks.png")
bpy.ops.render.render(write_still=True)
print("Rendered", scene.render.filepath)

# Close-up of one hook head, flying free (wall hidden).
wall.hide_render = True
close_tip = Vector((5.5, 12.5, wall_z))
close_dir = (close_tip - Vector(CABLE_ORIGINS["Right"])).normalized()
side_vec = close_dir.cross(Vector((0, 1, 0))).normalized()
focus = close_tip - close_dir * 1.3
cam_pos = focus + side_vec * 4.6 + Vector((0, 1.0, 0)) - close_dir * 1.2
cam_data.lens = 60
cam.location = R2B @ cam_pos
cam.rotation_euler = ((R2B @ focus) - (R2B @ cam_pos)).to_track_quat("-Z", "Y").to_euler()
scene.render.filepath = os.path.join(REVIEW_DIR, "block_gear_v3_hook_closeup.png")
bpy.ops.render.render(write_still=True)
print("Rendered", scene.render.filepath)

# Gas render: the exhaust plume the game emits from the nozzles while boosting
# (an illustration: soft spheres where the particles travel).
for ob in hook_objects:
    ob.hide_render = True
gas_mat = bpy.data.materials.new("gas")
gas_mat.use_nodes = True
nodes = gas_mat.node_tree.nodes
nodes.clear()
out = nodes.new("ShaderNodeOutputMaterial")
mix = nodes.new("ShaderNodeMixShader")
trans = nodes.new("ShaderNodeBsdfTransparent")
diff = nodes.new("ShaderNodeBsdfDiffuse")
diff.inputs["Color"].default_value = (0.85, 0.87, 0.9, 1)
mix.inputs["Fac"].default_value = 0.45
gas_mat.node_tree.links.new(trans.outputs[0], mix.inputs[1])
gas_mat.node_tree.links.new(diff.outputs[0], mix.inputs[2])
gas_mat.node_tree.links.new(mix.outputs[0], out.inputs["Surface"])
try:
    gas_mat.blend_method = "BLEND"
except Exception:
    pass
for side, mouth, direction in GAS_NOZZLES:
    for i in range(12):
        t = i / 11.0
        dist = 0.25 + t * 4.5
        centre = [mouth[k] + direction[k] * dist for k in range(3)]
        centre[1] -= t * t * 0.6  # the plume sags as it slows
        size = 0.25 + t * 1.6
        make_shape("Gas_%s_%d" % (side, i), "Ball", (size, size, size), roblox_matrix(centre, (0, 0, 0)), gas_mat)
cam_data.lens = 45
loc = R2B @ Vector((7.5, 4.6, 9.5))
target = R2B @ Vector((0, 2.4, 1.8))
cam.location = loc
cam.rotation_euler = (target - loc).to_track_quat("-Z", "Y").to_euler()
scene.render.filepath = os.path.join(REVIEW_DIR, "block_gear_v3_gas.png")
bpy.ops.render.render(write_still=True)
print("Rendered", scene.render.filepath)
