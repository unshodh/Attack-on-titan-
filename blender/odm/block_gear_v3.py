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

# Central unit on the lower back -------------------------------------------------
add("CentralUnit", LT, "Block", (1.0, 0.72, 0.4), (0, 3.02, 0.74), mat="darkSteel")
add("CentralUnitFace", LT, "Block", (0.86, 0.58, 0.05), (0, 3.02, 0.96), mat="steel")
add("CentralUnitFanRim", LT, "Cylinder", (0.06, 0.5, 0.5), (0, 3.02, 0.99), CYL_Z, mat="darkSteel")
add("CentralUnitFan", LT, "Cylinder", (0.07, 0.38, 0.38), (0, 3.02, 1.0), CYL_Z, mat="steel")
add("CentralUnitHub", LT, "Cylinder", (0.09, 0.12, 0.12), (0, 3.02, 1.02), CYL_Z, mat="darkSteel")
for sx in (-1, 1):
    add("CentralUnitPipe", LT, "Cylinder", (0.26, 0.12, 0.12), (sx * 0.22, 3.48, 0.74), CYL_Y, mat="darkSteel")
    add("CentralUnitPipeTip", LT, "Cylinder", (0.05, 0.16, 0.16), (sx * 0.22, 3.62, 0.74), CYL_Y, mat="black")
    # Wire reels either side of the unit.
    add("WireReel", LT, "Cylinder", (0.22, 0.44, 0.44), (sx * 0.62, 3.0, 0.72), mat="darkSteel")
    add("WireReelCap", LT, "Cylinder", (0.04, 0.3, 0.3), (sx * 0.75, 3.0, 0.72), mat="steel")
    # Mount strap from the belt up to the unit.
    add("UnitMount", LT, "Block", (0.12, 0.5, 0.05), (sx * 0.38, 2.86, 0.57), mat="leather")

# Gas tanks below the unit, tipped down toward the hips ---------------------------
for sx, side in ((-1, "Left"), (1, "Right")):
    tilt = -sx * 0.32  # outer end lower
    centre = (sx * 0.74, 2.62, 0.84)
    length, radius = 1.0, 0.19
    add(side + "GasTank", LT, "Cylinder", (length, radius * 2, radius * 2), centre, (0, 0, tilt), mat="steel")
    for along in (-0.5, 0.5):
        add(side + "GasTankEnd", LT, "Ball", (radius * 2,) * 3, offset(centre, (along * length, 0, 0), rz=tilt), mat="steel")
    for along in (-0.18, 0.22):
        add(side + "GasTankBand", LT, "Cylinder", (0.06, radius * 2 + 0.04, radius * 2 + 0.04),
            offset(centre, (along, 0, 0), rz=tilt), (0, 0, tilt), mat="darkSteel")
    valve = offset(centre, (-sx * (length / 2 + radius + 0.06), 0, 0), rz=tilt)
    add(side + "GasTankValve", LT, "Cylinder", (0.16, 0.1, 0.1), valve, (0, 0, tilt), mat="brass")

# Anchor launchers on the front of the hips, pointing forward (kept inside the
# arms' reach, x < 1, so hanging arms don't pass through them) -----------------
for sx, side in ((-1, "Left"), (1, "Right")):
    x = sx * 0.7
    add(side + "LauncherMount", LT, "Block", (0.36, 0.3, 0.14), (x, 2.92, -0.6), mat="darkSteel")
    add(side + "LauncherHousing", LT, "Block", (0.3, 0.38, 0.36), (x, 2.95, -0.8), mat="darkSteel")
    add(side + "LauncherDrum", LT, "Cylinder", (0.22, 0.44, 0.44), (x + sx * 0.2, 2.95, -0.78), mat="black")
    add(side + "LauncherDrumCap", LT, "Cylinder", (0.04, 0.26, 0.26), (x + sx * 0.32, 2.95, -0.78), mat="steel")
    add(side + "LauncherBarrel", LT, "Cylinder", (0.4, 0.17, 0.17), (x, 2.98, -1.15), CYL_Z, mat="darkSteel")
    add(side + "LauncherMuzzle", LT, "Cylinder", (0.06, 0.23, 0.23), (x, 2.98, -1.34), CYL_Z, mat="steel")
    add(side + "AnchorTip", LT, "Ball", (0.15, 0.15, 0.15), (x, 2.98, -1.42), mat="steel")

CABLE_ORIGINS = {"Left": (-0.7, 2.98, -1.42), "Right": (0.7, 2.98, -1.42)}

# Blade boxes beside the thighs, back end tipped down ----------------------------
for sx, side in ((-1, "Left"), (1, "Right")):
    tilt = 0.22  # positive Angles X lowers the back (+Z) end
    centre = (sx * 1.3, 1.74, 0.3)  # below the hanging hands, beside the thigh
    w, h, L = 0.42, 0.8, 2.5
    add(side + "BladeBox", LT, "Block", (w, h, L), centre, (tilt, 0, 0), mat="steel")
    for along, depth in ((-L / 2 + 0.12, 0.24), (L / 2 - 0.14, 0.28)):
        add(side + "BladeBoxCap", LT, "Block", (w + 0.08, h + 0.08, depth), offset(centre, (0, 0, along), rx=tilt),
            (tilt, 0, 0), mat="black")
    for slot in range(4):
        y = -h / 2 + h * (slot + 0.5) / 4
        add(side + "BladeBoxSlot", LT, "Block", (0.03, 0.06, L - 0.7), offset(centre, (sx * (w / 2 + 0.01), y, 0), rx=tilt),
            (tilt, 0, 0), mat="darkSteel")
    for along in (-0.45, 0.35):
        add(side + "BladeBoxBand", LT, "Block", (w + 0.05, h + 0.05, 0.08), offset(centre, (0, 0, along), rx=tilt),
            (tilt, 0, 0), mat="darkSteel")
    # Spare blade edges showing at the back end.
    add(side + "BladeBoxBlades", LT, "Block", (w - 0.12, h - 0.2, 0.06), offset(centre, (0, 0, L / 2 + 0.02), rx=tilt),
        (tilt, 0, 0), mat="blade")
    # Small gas canister under each box.
    add(side + "BoxCanister", LT, "Cylinder", (1.3, 0.3, 0.3), offset(centre, (0, -h / 2 - 0.16, 0.25), rx=tilt),
        (tilt, PI / 2, 0), mat="steel")
    # Hanger: bracket at the belt and a strap down to the box.
    add(side + "BoxHanger", LT, "Block", (0.06, 0.62, 0.16), (sx * 1.03, 2.42, 0.32), mat="darkLeather")
    add(side + "BoxBracket", LT, "Block", (0.2, 0.12, 0.4), (sx * 1.12, 2.12, 0.3), mat="darkSteel")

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
    lines += [
        "",
        "-- Each piece: name, R15 body part, Part shape, size, offset from the body",
        "-- part's centre (part space), rotation (CFrame.Angles, radians), colour,",
        "-- material, reflectance, Blade (a hand blade: hidden while reloading or",
        "-- dull) and Fit (size follows the body part's size, for straps).",
        "Layout.Pieces = {",
    ]
    for p in PIECES:
        centre = R15[p["body"]][0]
        local = [p["pos"][i] - centre[i] for i in range(3)]
        rgb, material, refl = MATS[p["mat"]]
        lines.append(
            "\t{ Name = %s, BodyPart = %s, Shape = %s, Size = %s, Offset = %s, Rotation = %s, "
            "Color = Color3.fromRGB(%d, %d, %d), Material = %s, Reflectance = %.2f, Blade = %s, Fit = %s },"
            % ('"%s"' % p["name"], '"%s"' % p["body"], '"%s"' % p["shape"], lua_vec(p["size"]), lua_vec(local),
               lua_vec(p["rot"]), rgb[0], rgb[1], rgb[2], '"%s"' % material, refl,
               "true" if p["blade"] else "false", "true" if p["fit"] else "false"))
    lines += ["}", "", "return Layout", ""]
    with open(LAYOUT_PATH, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    print("Wrote %s with %d pieces." % (LAYOUT_PATH, len(PIECES)))


write_layout()


# ---------------------------------------------------------------------------
# Studio preview model: build/AOT_ODMGear_Preview.rbxmx
# A blocky R15 stand-in wearing the gear, all anchored Parts, so it can be
# dropped into Studio (right-click Workspace > Insert from File) and looked
# at without pressing Play. Leather is shown as SmoothPlastic here (the game
# itself uses the Leather material).
# ---------------------------------------------------------------------------
PREVIEW_PATH = os.path.join(REPO, "build", "AOT_ODMGear_Preview.rbxmx")
SHAPE_TOKENS = {"Ball": 0, "Block": 1, "Cylinder": 2}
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
