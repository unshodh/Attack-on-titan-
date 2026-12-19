"""Design data for the blocky R6 Survey Corps soldier (player character).

Same conventions as titan_spec.py: body units, Roblox axes (+Y up, the
character faces -Z, its right hand is +X), and surface art per face seen from
outside, in face units from the top-left corner. One unit is one stud here, so
the soldier is about 5.2 studs (1.45 m) tall like a normal Roblox R6 avatar.

The same art is painted into the Blender textures and exported to SoldierArt.lua,
which the game uses to dress every player in the uniform.
"""

import math
import random

from titan_spec import bez, stroke, line, ellipse, rect, mirror, sym, shade, curve_from

HEIGHT_M = 1.45
HEAD = 1.15
PARTS = {
    "Head":     ((HEAD, HEAD, HEAD), (0.0, 4.0 + HEAD / 2, 0.0), 0.2),
    "Torso":    ((2.00, 2.00, 1.00), (0.0, 3.000, 0.0), 0.1),
    "LeftArm":  ((1.00, 2.00, 1.00), (-1.5, 3.000, 0.0), 0.12),
    "RightArm": ((1.00, 2.00, 1.00), (1.5, 3.000, 0.0), 0.12),
    "LeftLeg":  ((1.00, 2.00, 1.00), (-0.5, 1.000, 0.0), 0.1),
    "RightLeg": ((1.00, 2.00, 1.00), (0.5, 1.000, 0.0), 0.1),
}
PART_ORDER = ["Torso", "Head", "LeftArm", "RightArm", "LeftLeg", "RightLeg"]

C = {
    "skin": (250, 222, 196),
    "jacket": (214, 190, 152),
    "jacket_dark": (150, 122, 88),
    "shirt": (78, 78, 80),
    "trousers": (226, 214, 188),
    "leather": (74, 46, 30),
    "leather_dark": (48, 30, 20),
    "metal": (176, 180, 186),
    "metal_dark": (96, 100, 108),
    "red": (196, 28, 40),
    "white": (246, 246, 242),
    "blue": (40, 70, 140),
    "hair": (232, 206, 132),
    "line": (60, 42, 30),
    "eye": (120, 76, 40),
}

BASE = {  # base colour of each part (what the shapes are painted on)
    "Head": C["skin"], "Torso": C["jacket"], "LeftArm": C["jacket"], "RightArm": C["jacket"],
    "LeftLeg": C["trousers"], "RightLeg": C["trousers"],
}


def face_dims(part, face):
    sx, sy, sz = PARTS[part][0]
    if face in ("Front", "Back"):
        return sx, sy
    if face in ("Right", "Left"):
        return sz, sy
    return sx, sz


def wings(cx, cy, s):
    """Simplified Wings of Freedom: a white wing over a blue wing."""
    out = []
    for i in range(4):  # blue wing (left) feathers
        out.append(ellipse((cx - 0.10 * s - i * 0.05 * s, cy - 0.05 * s + i * 0.07 * s), (0.17 * s, 0.05 * s), C["blue"], -30 + i * 8))
    for i in range(4):  # white wing (right) feathers
        out.append(ellipse((cx + 0.10 * s + i * 0.05 * s, cy - 0.05 * s + i * 0.07 * s), (0.17 * s, 0.05 * s), C["white"], 30 - i * 8))
    return out


def shield(cx, cy, s):
    return [
        rect((cx, cy), (0.26 * s, 0.30 * s), C["line"], 0, 0.25),
        rect((cx - 0.055 * s, cy), (0.11 * s, 0.25 * s), C["blue"], 0, 0.2),
        rect((cx + 0.055 * s, cy), (0.11 * s, 0.25 * s), C["white"], 0, 0.2),
    ]


def art():
    L = C["line"]
    a = {}
    W = 2.0
    hem = 1.42
    # ---- Torso ---------------------------------------------------------
    front_half = [
        rect((0.84, 0.30), (0.36, 0.12), C["shirt"], -28, 0.2),              # shirt collar point
        stroke((0.66, 0.05), (0.72, 0.60), (0.80, hem), 0.03, L),            # jacket opening edge
        stroke((0.60, 0.05), (0.50, 0.30), (0.56, 0.62), 0.022, C["jacket_dark"]),  # lapel
        rect((0.34, 0.60), (0.34, 0.26), shade(C["jacket"], 0.93), 0, 0.12),  # pocket
        stroke((0.17, 0.50), (0.34, 0.49), (0.51, 0.50), 0.02, L),
        stroke((0.17, 0.73), (0.34, 0.74), (0.51, 0.73), 0.016, C["jacket_dark"]),
        line((0.17, 0.50), (0.17, 0.73), 0.016, C["jacket_dark"]),
        line((0.51, 0.50), (0.51, 0.73), 0.016, C["jacket_dark"]),
        stroke((0.05, 0.10), (0.06, 0.80), (0.06, hem - 0.02), 0.02, C["jacket_dark"], 0.7),
        line((0.10, hem - 0.08), (0.76, hem - 0.08), 0.016, C["jacket_dark"], 0.8),   # hem stitch
    ]
    front = [
        rect((1.0, hem / 2), (0.40, hem), C["shirt"]),                          # dark shirt
        rect((1.0, 0.05), (0.40, 0.10), shade(C["shirt"], 0.8)),
    ] + sym(front_half, W) + [
        ellipse((1.0, 0.45 + 0.28 * i), (0.022, 0.022), (40, 40, 42)) for i in range(4)
    ] + shield(1.40, 0.42, 0.9) + [
        rect((1.0, hem + 0.06), (2.1, 0.10), C["shirt"]),                       # shirt below hem
        rect((1.0, hem + 0.30), (2.1, 0.38), C["trousers"]),
        rect((1.0, 1.62), (2.1, 0.20), C["leather"]),                           # belt
        line((0.0, 1.53), (2.0, 1.53), 0.012, C["leather_dark"]),
        line((0.0, 1.71), (2.0, 1.71), 0.012, C["leather_dark"]),
        rect((1.0, 1.62), (0.26, 0.20), C["metal"], 0, 0.1),                    # buckle
        rect((1.0, 1.62), (0.16, 0.10), C["leather_dark"], 0, 0.1),
        stroke((0.20, 1.72), (0.45, 1.86), (0.70, 2.00), 0.08, C["leather"]),   # harness straps
        stroke((1.80, 1.72), (1.55, 1.86), (1.30, 2.00), 0.08, C["leather"]),
    ]
    back = [
        stroke((0.10, 0.06), (1.0, 0.16), (1.90, 0.06), 0.03, C["jacket_dark"]),
        line((1.0, 0.2), (1.0, hem), 0.018, C["jacket_dark"], 0.6),
    ] + wings(1.0, 0.66, 2.6) + [
        rect((1.0, hem + 0.06), (2.1, 0.10), C["shirt"]),
        rect((1.0, hem + 0.30), (2.1, 0.38), C["trousers"]),
        rect((1.0, 1.62), (2.1, 0.20), C["leather"]),
        line((0.0, 1.53), (2.0, 1.53), 0.012, C["leather_dark"]),
        line((0.0, 1.71), (2.0, 1.71), 0.012, C["leather_dark"]),
        stroke((0.25, 0.20), (0.55, 0.30), (0.70, hem), 0.02, C["jacket_dark"], 0.5),
        stroke((1.75, 0.20), (1.45, 0.30), (1.30, hem), 0.02, C["jacket_dark"], 0.5),
    ]
    side = [
        line((0.5, 0.05), (0.5, hem), 0.02, C["jacket_dark"], 0.7),
        rect((0.5, hem + 0.06), (1.1, 0.10), C["shirt"]),
        rect((0.5, hem + 0.30), (1.1, 0.38), C["trousers"]),
        rect((0.5, 1.62), (1.1, 0.20), C["leather"]),
    ]
    a["Torso"] = {"Front": front, "Back": back, "Right": side, "Left": mirror(side, 1.0),
                  "Top": [], "Bottom": [rect((1.0, 0.5), (2.2, 1.2), C["trousers"])]}

    # ---- Arms ----------------------------------------------------------
    def sleeve(seam_x):
        return [
            line((0.0, 0.16), (1.0, 0.16), 0.03, C["jacket_dark"]),
            line((seam_x, 0.18), (seam_x, 1.55), 0.016, C["jacket_dark"], 0.6),
            stroke((0.15, 0.95), (0.5, 1.02), (0.85, 0.95), 0.016, C["jacket_dark"], 0.7),  # elbow crease
            rect((0.5, 1.60), (1.1, 0.10), C["jacket_dark"]),                     # cuff
            rect((0.5, 1.83), (1.1, 0.36), C["skin"]),                            # hand
            line((0.0, 1.66), (1.0, 1.66), 0.012, C["line"], 0.6),
        ]
    arm_front = sleeve(0.5)
    arm_outer = sleeve(0.5) + [line((0.0, 0.40), (1.0, 0.40), 0.02, C["jacket_dark"], 0.6)]
    bottom_hand = [rect((0.5, 0.5), (1.2, 1.2), C["skin"])] + [
        line((0.2 + 0.2 * i, 0.3), (0.2 + 0.2 * i, 0.7), 0.014, shade(C["skin"], 0.7)) for i in range(4)]
    a["RightArm"] = {"Front": arm_front, "Back": sleeve(0.5), "Right": arm_outer, "Left": sleeve(0.5),
                     "Top": [], "Bottom": bottom_hand}
    a["LeftArm"] = {"Front": arm_front, "Back": sleeve(0.5), "Left": mirror(arm_outer, 1.0), "Right": sleeve(0.5),
                    "Top": [], "Bottom": bottom_hand}

    # ---- Legs ----------------------------------------------------------
    def leg_face(strap):
        s = [
            rect((0.5, 1.78), (1.1, 0.46), C["leather"]),                         # knee-high boot
            line((0.0, 1.55), (1.0, 1.55), 0.02, C["leather_dark"]),
            rect((0.5, 1.32), (0.62, 0.30), C["leather_dark"], 0, 0.15),         # knee pad
            stroke((0.20, 0.95), (0.5, 1.02), (0.80, 0.95), 0.016, shade(C["trousers"], 0.75), 0.7),
        ]
        if strap:
            s += [stroke((0.0, 0.18), (0.5, 0.36), (1.0, 0.52), 0.07, C["leather"]),
                  stroke((0.0, 0.62), (0.5, 0.50), (1.0, 0.36), 0.07, C["leather"]),
                  ellipse((0.5, 0.44), (0.05, 0.05), C["metal"])]
        return s
    a["RightLeg"] = {"Front": leg_face(True), "Back": leg_face(True), "Right": leg_face(True),
                     "Left": leg_face(False), "Top": [], "Bottom": [rect((0.5, 0.5), (1.2, 1.2), C["leather_dark"])]}
    a["LeftLeg"] = {"Front": leg_face(True), "Back": leg_face(True), "Left": leg_face(True),
                    "Right": leg_face(False), "Top": [], "Bottom": [rect((0.5, 0.5), (1.2, 1.2), C["leather_dark"])]}

    # ---- Head ----------------------------------------------------------
    h = HEAD
    eye_half = [
        stroke((0.20 * h, 0.40 * h), (0.31 * h, 0.35 * h), (0.43 * h, 0.39 * h), 0.04 * h, (120, 86, 46), 1, (0.6, 1, 0.8)),  # brow
        ellipse((0.32 * h, 0.52 * h), (0.075 * h, 0.06 * h), C["white"]),
        ellipse((0.335 * h, 0.525 * h), (0.045 * h, 0.055 * h), C["eye"]),
        ellipse((0.335 * h, 0.535 * h), (0.022 * h, 0.03 * h), (30, 18, 10)),
        ellipse((0.32 * h, 0.505 * h), (0.013 * h, 0.013 * h), (255, 255, 255)),
        stroke((0.235 * h, 0.505 * h), (0.31 * h, 0.445 * h), (0.405 * h, 0.48 * h), 0.022 * h, (30, 20, 14), 1, (0.5, 1, 0.9)),  # lid
        stroke((0.26 * h, 0.58 * h), (0.32 * h, 0.595 * h), (0.38 * h, 0.58 * h), 0.008 * h, (150, 100, 80), 0.7),
        ellipse((0.24 * h, 0.66 * h), (0.05 * h, 0.025 * h), (240, 170, 160), 0, 0.45),  # blush
    ]
    head_front = sym(eye_half, h) + [
        stroke((0.50 * h, 0.58 * h), (0.49 * h, 0.63 * h), (0.47 * h, 0.66 * h), 0.012 * h, (190, 140, 115)),  # nose
        stroke((0.44 * h, 0.76 * h), (0.52 * h, 0.78 * h), (0.58 * h, 0.745 * h), 0.016 * h, (120, 60, 50)),  # smirk
    ]
    head_side = [
        ellipse((0.5 * h, 0.55 * h), (0.09 * h, 0.14 * h), shade(C["skin"], 0.95)),
        stroke((0.55 * h, 0.43 * h), (0.38 * h, 0.55 * h), (0.55 * h, 0.68 * h), 0.022 * h, (200, 150, 125)),
        rect((0.5 * h, 0.16 * h), (1.2 * h, 0.36 * h), C["hair"]),
    ]
    a["Head"] = {"Front": [rect((0.5 * h, 0.06 * h), (1.2 * h, 0.14 * h), C["hair"])] + head_front,
                 "Back": [rect((0.5 * h, 0.35 * h), (1.2 * h, 0.75 * h), C["hair"])],
                 "Right": head_side, "Left": mirror(head_side, h),
                 "Top": [rect((0.5 * h, 0.5 * h), (1.2 * h, 1.2 * h), C["hair"])], "Bottom": []}
    return a


# ---------------------------------------------------------------------------
# Hair: short, chunky, swept-up blond clumps (head-local units, front = -Z)
# ---------------------------------------------------------------------------
HX = HY = HZ = HEAD / 2


def hair_clumps():
    rnd = random.Random(3)
    out = []

    def add(root, ctrl, tip, w):
        out.append({"root": root, "ctrl": ctrl, "tip": tip, "w": w})

    # fringe: chunky spikes over the forehead, swept to one side
    for i in range(6):
        x = -0.42 + i * 0.17
        add((x, HY + 0.04, -HZ + 0.12), (x + 0.04, HY + 0.02, -HZ - 0.1),
            (x + 0.12 + rnd.uniform(-0.03, 0.03), HY - 0.24 + rnd.uniform(-0.04, 0.03), -HZ - 0.07), 0.30)
    # sides above the ears
    for s in (-1, 1):
        for j in range(3):
            z = -0.30 + j * 0.28
            add((s * (HX - 0.05), HY + 0.04, z), (s * (HX + 0.10), HY - 0.05, z),
                (s * (HX + 0.06), HY - 0.34 + rnd.uniform(-0.03, 0.03), z + 0.05), 0.30)
    # back
    for i in range(4):
        x = -0.36 + i * 0.24
        add((x, HY + 0.04, HZ - 0.06), (x, HY - 0.05, HZ + 0.12), (x * 1.1, HY - 0.45, HZ + 0.07), 0.30)
    # messy swept-up crown
    for i in range(8):
        a = i / 8 * math.tau + 0.2
        x, z = math.cos(a) * 0.3, math.sin(a) * 0.3
        add((x * 0.4, HY + 0.12, z * 0.4), (x * 0.9, HY + 0.26, z * 0.9),
            (x * 1.5, HY + 0.18 + rnd.uniform(0.0, 0.1), z * 1.5 - 0.04), 0.30)
    return out


def hair_cap():
    return (HEAD * 1.06, 0.36, HEAD * 1.06), (0.0, HY - 0.04, 0.02), 0.17


# ---------------------------------------------------------------------------
# 3D gear (rounded boxes / cylinders) in Roblox body units, attached to a part
# ---------------------------------------------------------------------------

def gear():
    g = []
    for s in (-1, 1):
        # blade boxes hanging from the belt on each hip
        g.append({"name": f"BladeBox{'R' if s > 0 else 'L'}", "attach": "Torso", "kind": "box",
                  "size": (0.30, 1.05, 0.70), "centre": (s * 1.18, 1.85, 0.05), "radius": 0.06, "col": C["metal"]})
        g.append({"name": f"BladeGrip{'R' if s > 0 else 'L'}", "attach": "Torso", "kind": "box",
                  "size": (0.34, 0.20, 0.74), "centre": (s * 1.18, 2.25, 0.05), "radius": 0.05, "col": C["metal_dark"]})
        # gas cylinder behind each blade box
        g.append({"name": f"GasTank{'R' if s > 0 else 'L'}", "attach": "Torso", "kind": "cyl",
                  "radius_c": 0.15, "length": 1.05, "centre": (s * 1.15, 1.85, 0.52), "col": C["metal"]})
        # thigh strap ring
        g.append({"name": f"ThighStrap{'R' if s > 0 else 'L'}", "attach": ("RightLeg" if s > 0 else "LeftLeg"),
                  "kind": "box", "size": (1.06, 0.14, 1.06), "centre": (s * 0.5, 1.55, 0.0), "radius": 0.04,
                  "col": C["leather"]})
    # ODM engine at the back of the belt
    g.append({"name": "ODMEngine", "attach": "Torso", "kind": "box", "size": (0.80, 0.42, 0.30),
              "centre": (0.0, 2.38, 0.62), "radius": 0.08, "col": C["metal_dark"]})
    # belt ring around the waist (sits just outside the torso)
    g.append({"name": "Belt", "attach": "Torso", "kind": "box", "size": (2.06, 0.20, 1.06),
              "centre": (0.0, 2.38, 0.0), "radius": 0.04, "col": C["leather"]})
    # red armband on the left arm, white edges
    g.append({"name": "Armband", "attach": "LeftArm", "kind": "box", "size": (1.05, 0.30, 1.05),
              "centre": (-1.5, 3.42, 0.0), "radius": 0.05, "col": C["red"]})
    return g


PALETTE = ["metal", "metal_dark", "leather", "red", "leather_dark", "white"]
