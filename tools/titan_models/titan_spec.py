"""Shared design data for the three blocky (R6-style) titans.

Everything here is in "body units" (U). One titan is 5.05 U tall from the feet
to the top of the head; build_titans.py scales that to the target height in
metres for the .glb files and in studs for the Roblox build.

Coordinates follow Roblox: +Y up, the titan faces -Z, its right hand is +X.
Surface art is written per face, as seen from outside the face, in face units
with (0, 0) at the face's top-left corner.

The same art list is painted into the 1024x1024 textures *and* exported to
TitanArt.lua, where the game draws it with SurfaceGui frames. So the mesh
version and the in-game version always show the same face, hair and muscles.
"""

import math
import random

# ---------------------------------------------------------------------------
# Body layout (units)
# ---------------------------------------------------------------------------
BODY_HEIGHT_U = 5.05

PARTS = {
    #            size (x, y, z)        centre (x, y, z)      corner radius
    "Head":     ((1.00, 1.05, 1.00), (0.0, 4.525, 0.0), 0.16),
    "Torso":    ((2.00, 2.00, 1.00), (0.0, 3.000, 0.0), 0.12),
    "LeftArm":  ((0.95, 1.95, 1.00), (-1.475, 3.025, 0.0), 0.14),
    "RightArm": ((0.95, 1.95, 1.00), (1.475, 3.025, 0.0), 0.14),
    "LeftLeg":  ((1.00, 2.00, 1.00), (-0.5, 1.000, 0.0), 0.13),
    "RightLeg": ((1.00, 2.00, 1.00), (0.5, 1.000, 0.0), 0.13),
}
PART_ORDER = ["Torso", "Head", "LeftArm", "RightArm", "LeftLeg", "RightLeg"]
FACES = ["Front", "Back", "Right", "Left", "Top", "Bottom"]

STYLES = {
    "Standard": {
        "display": "Titan Standard",
        "tagline": "Warm tan, bald, fierce anime glare and grimace",
        "height_m": 10.2,
        "skin": (205, 136, 90),
        "line": (78, 38, 20),
        "hair": None,
    },
    "Grinning": {
        "display": "Titan Grinning",
        "tagline": "Eerie pale-tan, messy dark hair, manic smile",
        "height_m": 10.6,
        "skin": (234, 196, 166),
        "line": (96, 62, 52),
        "hair": (36, 31, 36),
    },
    "Abnormal": {
        "display": "Titan Abnormal",
        "tagline": "Bronze-red, wild shaggy hair, glowing amber/red eyes",
        "height_m": 11.0,
        "skin": (180, 100, 70),
        "line": (62, 24, 14),
        "hair": (96, 46, 28),
    },
}


def face_dims(part, face):
    sx, sy, sz = PARTS[part][0]
    if face in ("Front", "Back"):
        return sx, sy
    if face in ("Right", "Left"):
        return sz, sy
    return sx, sz  # Top / Bottom


# ---------------------------------------------------------------------------
# Small vector-art vocabulary. Every shape is a dict:
#   stroke : pts [(x,y)...], w (width), taper (start, mid, end multipliers)
#   ellipse: c (x,y), r (rx, ry), a (degrees)
#   rect   : c (x,y), s (w, h), a (degrees), round (0..0.5 of the short side)
# plus "col" (r,g,b) and "alpha" (0..1). "glow" marks shapes that should not
# be darkened by lighting in game (Abnormal eyes).
# ---------------------------------------------------------------------------

def bez(p0, p1, p2, n=24):
    pts = []
    for i in range(n + 1):
        t = i / n
        a = (1 - t) ** 2
        b = 2 * (1 - t) * t
        c = t * t
        pts.append((a * p0[0] + b * p1[0] + c * p2[0], a * p0[1] + b * p1[1] + c * p2[1]))
    return pts


def stroke(p0, p1, p2, w, col, alpha=1.0, taper=(0.35, 1.0, 0.35)):
    return {"kind": "stroke", "pts": bez(p0, p1, p2), "w": w, "taper": taper, "col": col, "alpha": alpha}


def line(p0, p2, w, col, alpha=1.0, taper=(0.35, 1.0, 0.35)):
    mid = ((p0[0] + p2[0]) / 2, (p0[1] + p2[1]) / 2)
    return stroke(p0, mid, p2, w, col, alpha, taper)


def ellipse(c, r, col, a=0.0, alpha=1.0, glow=False):
    return {"kind": "ellipse", "c": c, "r": r, "a": a, "col": col, "alpha": alpha, "glow": glow}


def rect(c, s, col, a=0.0, rnd=0.0, alpha=1.0):
    return {"kind": "rect", "c": c, "s": s, "a": a, "round": rnd, "col": col, "alpha": alpha}


def mirror(shapes, width):
    out = []
    for s in shapes:
        m = dict(s)
        if s["kind"] == "stroke":
            m["pts"] = [(width - x, y) for x, y in s["pts"]]
        else:
            m["c"] = (width - s["c"][0], s["c"][1])
            m["a"] = -s["a"]
        out.append(m)
    return out


def sym(shapes, width):
    return shapes + mirror(shapes, width)


def shade(col, k):
    return tuple(max(0, min(255, int(round(c * k)))) for c in col)


def lerp_col(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def teeth_band(top, bot, n_teeth, white, gap_col, line_col, lw, upper_only=False):
    """Teeth that follow two curves (lists of points with the same length)."""
    shapes = []
    m = len(top) - 1
    # band of individual teeth
    for i in range(n_teeth):
        t0 = i / n_teeth
        t1 = (i + 1) / n_teeth
        i0 = int(round(t0 * m))
        i1 = int(round(t1 * m))
        a = ((top[i0][0] + bot[i0][0]) / 2, (top[i0][1] + bot[i0][1]) / 2)
        b = ((top[i1][0] + bot[i1][0]) / 2, (top[i1][1] + bot[i1][1]) / 2)
        c = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        ang = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        hh = (math.dist(top[i0], bot[i0]) + math.dist(top[i1], bot[i1])) / 2
        ww = math.dist(a, b)
        shapes.append(rect(c, (ww * 1.04, hh), white, ang, 0.18))
    # bite line through the middle
    mid = [((top[i][0] + bot[i][0]) / 2, (top[i][1] + bot[i][1]) / 2) for i in range(m + 1)]
    if not upper_only:
        shapes.append({"kind": "stroke", "pts": mid, "w": lw * 0.55, "taper": (0.5, 1, 0.5), "col": gap_col, "alpha": 1.0})
    # separators
    for i in range(1, n_teeth):
        k = int(round(i / n_teeth * m))
        shapes.append(line(top[k], bot[k], lw * 0.45, gap_col, 1.0, (0.8, 1, 0.8)))
    return shapes


def curve_from(p0, p1, p2):
    return bez(p0, p1, p2, 24)


# ---------------------------------------------------------------------------
# Muscle / body art (shared by all three styles, coloured per style)
# ---------------------------------------------------------------------------

def body_art(style):
    L = STYLES[style]["line"]
    skin = STYLES[style]["skin"]
    dark = shade(skin, 0.72)
    art = {}

    # ---- Torso -----------------------------------------------------------
    W = 2.0
    half = [
        stroke((0.22, 0.14), (0.62, 0.22), (0.93, 0.15), 0.022, L),             # clavicle
        stroke((0.97, 0.56), (0.55, 0.66), (0.20, 0.36), 0.075, dark, 0.45),   # pec shadow
        stroke((0.98, 0.52), (0.58, 0.64), (0.22, 0.36), 0.036, L, 1, (0.4, 1, 0.25)),  # pec lower
        stroke((0.93, 0.24), (0.62, 0.20), (0.36, 0.30), 0.016, L, 0.8),        # pec upper
        stroke((0.12, 0.26), (0.17, 0.42), (0.13, 0.58), 0.02, L, 0.9),         # armpit
        line((0.18, 0.62), (0.31, 0.66), 0.018, L),                              # serratus
        line((0.19, 0.71), (0.32, 0.75), 0.018, L),
        line((0.21, 0.80), (0.33, 0.84), 0.016, L),
        stroke((0.99, 0.80), (0.80, 0.83), (0.63, 0.76), 0.026, L),             # ab rows
        stroke((0.99, 1.03), (0.80, 1.06), (0.64, 0.99), 0.026, L),
        stroke((0.99, 1.27), (0.81, 1.30), (0.66, 1.23), 0.024, L),
        stroke((0.98, 0.84), (0.80, 0.88), (0.64, 0.82), 0.06, dark, 0.35),     # ab shadows
        stroke((0.98, 1.07), (0.80, 1.11), (0.65, 1.05), 0.06, dark, 0.35),
        stroke((0.60, 0.62), (0.54, 1.00), (0.66, 1.48), 0.028, L),             # ab outer border
        stroke((0.36, 0.78), (0.38, 1.10), (0.46, 1.42), 0.022, L, 0.9),        # oblique
        stroke((0.36, 1.34), (0.60, 1.66), (0.86, 1.97), 0.034, L, 1, (0.3, 1, 0.6)),  # V line
        stroke((0.40, 1.40), (0.62, 1.72), (0.86, 2.00), 0.07, dark, 0.3),
    ]
    front = sym(half, W) + [
        stroke((1.0, 0.20), (1.0, 0.36), (1.0, 0.52), 0.024, L),               # sternum
        stroke((1.0, 0.60), (1.0, 0.95), (1.0, 1.52), 0.03, L, 1, (0.6, 1, 0.3)),  # linea alba
    ]
    back_half = [
        stroke((0.42, 0.06), (0.70, 0.30), (0.96, 0.22), 0.024, L),             # trapezius
        stroke((0.94, 0.30), (0.58, 0.34), (0.50, 0.82), 0.026, L),             # scapula
        stroke((0.22, 0.58), (0.48, 1.12), (0.86, 1.48), 0.026, L),             # lat
        stroke((0.62, 1.55), (0.80, 1.76), (0.96, 1.86), 0.022, L),             # lower back
        line((0.20, 0.30), (0.34, 0.52), 0.018, L, 0.8),
    ]
    back = sym(back_half, W) + [stroke((1.0, 0.10), (1.0, 1.0), (1.0, 1.90), 0.028, L)]
    side = [
        stroke((0.20, 0.30), (0.50, 0.50), (0.80, 0.40), 0.02, L, 0.8),
        line((0.30, 0.70), (0.62, 0.78), 0.018, L),
        line((0.32, 0.86), (0.64, 0.94), 0.018, L),
        line((0.34, 1.02), (0.64, 1.10), 0.016, L),
        stroke((0.30, 1.30), (0.45, 1.60), (0.70, 1.90), 0.022, L),
    ]
    art["Torso"] = {"Front": front, "Back": back, "Right": side, "Left": mirror(side, 1.0), "Top": [], "Bottom": []}

    # ---- Arms (drawn for the right arm, mirrored for the left) ----------
    aw = 0.95
    arm_front = [
        stroke((0.08, 0.50), (0.48, 0.64), (0.88, 0.40), 0.03, L),              # deltoid
        stroke((0.30, 0.66), (0.33, 0.84), (0.44, 0.98), 0.022, L),             # biceps
        stroke((0.24, 1.02), (0.48, 1.10), (0.74, 1.00), 0.024, L),             # elbow crease
        stroke((0.18, 1.10), (0.40, 1.40), (0.34, 1.76), 0.024, L),             # forearm
        stroke((0.76, 1.10), (0.60, 1.36), (0.56, 1.62), 0.022, L),
        stroke((0.14, 1.84), (0.48, 1.88), (0.82, 1.84), 0.016, L, 0.8),        # wrist
    ]
    arm_outer = [
        stroke((0.10, 0.14), (0.50, 0.78), (0.90, 0.14), 0.032, L),             # big deltoid U
        stroke((0.12, 0.16), (0.50, 0.68), (0.88, 0.16), 0.07, dark, 0.3),
        stroke((0.30, 0.82), (0.45, 1.00), (0.66, 1.06), 0.022, L),
        stroke((0.20, 1.12), (0.42, 1.46), (0.46, 1.80), 0.022, L),
        stroke((0.80, 1.14), (0.66, 1.44), (0.62, 1.70), 0.02, L, 0.9),
    ]
    arm_back = [
        stroke((0.20, 0.40), (0.30, 0.80), (0.50, 0.98), 0.024, L),             # triceps
        stroke((0.80, 0.40), (0.70, 0.80), (0.50, 0.98), 0.024, L),
        stroke((0.40, 1.10), (0.50, 1.40), (0.48, 1.76), 0.02, L, 0.9),
    ]
    arm_inner = [
        stroke((0.30, 0.50), (0.45, 0.80), (0.40, 1.00), 0.02, L, 0.8),
        stroke((0.55, 1.10), (0.50, 1.40), (0.56, 1.70), 0.018, L, 0.8),
    ]
    knuckles = [line((0.18 + 0.2 * i, 0.30), (0.18 + 0.2 * i, 0.70), 0.016, L, 0.7) for i in range(4)]
    art["RightArm"] = {"Front": arm_front, "Back": mirror(arm_back, aw), "Right": arm_outer,
                       "Left": arm_inner, "Top": [], "Bottom": knuckles}
    art["LeftArm"] = {"Front": mirror(arm_front, aw), "Back": arm_back, "Left": mirror(arm_outer, 1.0),
                      "Right": mirror(arm_inner, 1.0), "Top": [], "Bottom": knuckles}

    # ---- Legs (right leg, mirrored for left) ---------------------------
    leg_front = [
        stroke((0.14, 0.12), (0.30, 0.60), (0.50, 0.96), 0.03, L),              # quad V
        stroke((0.86, 0.18), (0.72, 0.60), (0.52, 0.96), 0.03, L),
        stroke((0.22, 0.52), (0.36, 0.84), (0.46, 0.98), 0.02, L, 0.8),         # teardrop
        stroke((0.34, 1.06), (0.50, 1.16), (0.66, 1.06), 0.024, L),             # kneecap
        stroke((0.36, 1.00), (0.50, 0.94), (0.64, 1.00), 0.016, L, 0.8),
        stroke((0.24, 1.22), (0.40, 1.62), (0.48, 1.96), 0.026, L),             # shin V
        stroke((0.76, 1.22), (0.60, 1.62), (0.52, 1.96), 0.026, L),
        stroke((0.26, 0.20), (0.36, 0.62), (0.50, 0.96), 0.07, dark, 0.28),
    ]
    leg_back = [
        stroke((0.50, 0.12), (0.48, 0.50), (0.50, 0.86), 0.022, L),             # hamstring split
        stroke((0.20, 0.96), (0.50, 1.04), (0.80, 0.96), 0.02, L, 0.8),         # knee pit
        stroke((0.22, 1.10), (0.28, 1.46), (0.50, 1.70), 0.026, L),             # calf diamond
        stroke((0.78, 1.10), (0.72, 1.46), (0.50, 1.70), 0.026, L),
        stroke((0.50, 1.70), (0.50, 1.84), (0.50, 1.96), 0.02, L, 0.8),
    ]
    leg_outer = [
        stroke((0.40, 0.10), (0.30, 0.50), (0.46, 0.94), 0.022, L),
        stroke((0.40, 1.10), (0.55, 1.50), (0.46, 1.90), 0.022, L),
    ]
    leg_inner = [
        stroke((0.62, 0.10), (0.50, 0.50), (0.56, 0.90), 0.02, L, 0.8),
        stroke((0.56, 1.10), (0.46, 1.50), (0.54, 1.90), 0.02, L, 0.8),
    ]
    art["RightLeg"] = {"Front": leg_front, "Back": mirror(leg_back, 1.0), "Right": leg_outer,
                       "Left": leg_inner, "Top": [], "Bottom": []}
    art["LeftLeg"] = {"Front": mirror(leg_front, 1.0), "Back": leg_back, "Left": mirror(leg_outer, 1.0),
                      "Right": mirror(leg_inner, 1.0), "Top": [], "Bottom": []}
    return art


# ---------------------------------------------------------------------------
# Faces
# ---------------------------------------------------------------------------
W_HEAD = 1.0


def ear(L, skin):
    dark = shade(skin, 0.75)
    return [
        ellipse((0.52, 0.52), (0.09, 0.15), shade(skin, 0.92)),
        stroke((0.56, 0.38), (0.36, 0.50), (0.56, 0.68), 0.026, L),
        stroke((0.53, 0.45), (0.45, 0.52), (0.54, 0.60), 0.014, L, 0.8),
        stroke((0.62, 0.40), (0.66, 0.52), (0.60, 0.66), 0.05, dark, 0.35),
    ]


def face_standard():
    st = STYLES["Standard"]
    L, skin = st["line"], st["skin"]
    dark = shade(skin, 0.68)
    half = [
        stroke((0.23, 0.36), (0.33, 0.37), (0.44, 0.43), 0.05, dark, 0.45),                  # brow shadow
        stroke((0.19, 0.32), (0.31, 0.33), (0.45, 0.40), 0.042, (40, 22, 14), 1, (0.5, 1, 0.9)),  # angry brow
        ellipse((0.32, 0.45), (0.082, 0.034), (250, 246, 236)),                              # eye white
        ellipse((0.335, 0.452), (0.03, 0.03), (120, 72, 38)),                                # iris
        ellipse((0.335, 0.452), (0.014, 0.014), (14, 10, 8)),                                # pupil
        ellipse((0.326, 0.442), (0.007, 0.007), (255, 255, 255)),                            # catch-light
        stroke((0.22, 0.45), (0.30, 0.40), (0.42, 0.44), 0.02, (20, 12, 8), 1, (0.4, 1, 0.8)),  # upper lid
        stroke((0.25, 0.48), (0.32, 0.50), (0.40, 0.475), 0.01, L, 0.8),                     # lower lid
        stroke((0.38, 0.56), (0.31, 0.64), (0.29, 0.75), 0.02, L),                           # nasolabial
        stroke((0.22, 0.56), (0.24, 0.62), (0.22, 0.68), 0.012, L, 0.7),                     # cheek
        line((0.20, 0.71), (0.23, 0.74), 0.01, L, 0.7),                                      # stubble ticks
        line((0.23, 0.66), (0.26, 0.69), 0.01, L, 0.7),
        stroke((0.17, 0.80), (0.26, 0.92), (0.40, 0.97), 0.05, dark, 0.35),                  # jaw shade
    ]
    shapes = sym(half, W_HEAD)
    shapes += [
        stroke((0.49, 0.18), (0.505, 0.30), (0.49, 0.47), 0.03, L, 1, (0.2, 1, 0.6)),       # frown crease
        stroke((0.455, 0.25), (0.465, 0.33), (0.46, 0.40), 0.014, L, 0.8),
        stroke((0.545, 0.25), (0.535, 0.33), (0.54, 0.40), 0.014, L, 0.8),
        stroke((0.47, 0.49), (0.455, 0.57), (0.44, 0.61), 0.014, L, 0.9),                    # nose
        stroke((0.435, 0.615), (0.50, 0.635), (0.565, 0.615), 0.016, L),
        ellipse((0.465, 0.615), (0.012, 0.007), L), ellipse((0.535, 0.615), (0.012, 0.007), L),
    ]
    top = curve_from((0.26, 0.735), (0.50, 0.705), (0.74, 0.735))
    bot = curve_from((0.26, 0.775), (0.50, 0.815), (0.74, 0.775))
    shapes.append(stroke((0.24, 0.755), (0.50, 0.76), (0.76, 0.755), 0.11, (110, 30, 26), 1, (0.6, 1, 0.6)))
    shapes += teeth_band(top, bot, 9, (248, 244, 232), (120, 90, 80), L, 0.02)
    shapes += [
        stroke((0.23, 0.745), (0.50, 0.69), (0.77, 0.745), 0.018, (96, 26, 22)),            # lips
        stroke((0.23, 0.765), (0.50, 0.83), (0.77, 0.765), 0.02, (96, 26, 22)),
        stroke((0.21, 0.72), (0.22, 0.755), (0.215, 0.79), 0.014, L),                        # mouth corners
        stroke((0.79, 0.72), (0.78, 0.755), (0.785, 0.79), 0.014, L),
        stroke((0.40, 0.88), (0.50, 0.90), (0.60, 0.88), 0.014, L, 0.7),                     # chin
    ]
    return shapes


def face_grinning():
    st = STYLES["Grinning"]
    L, skin = st["line"], st["skin"]
    dark = shade(skin, 0.75)
    half = [
        stroke((0.20, 0.27), (0.30, 0.23), (0.42, 0.27), 0.018, (50, 40, 40)),             # raised brow
        ellipse((0.31, 0.44), (0.094, 0.074), (30, 24, 26)),                                 # eye outline
        ellipse((0.31, 0.44), (0.082, 0.064), (252, 252, 250)),                              # eye white
        ellipse((0.31, 0.44), (0.038, 0.038), (110, 128, 140)),                              # grey-blue iris
        ellipse((0.31, 0.44), (0.016, 0.016), (12, 12, 14)),                                 # pupil
        ellipse((0.298, 0.43), (0.008, 0.008), (255, 255, 255)),
        stroke((0.22, 0.53), (0.31, 0.56), (0.40, 0.52), 0.012, L, 0.8),                     # eye bag
        stroke((0.20, 0.36), (0.31, 0.33), (0.42, 0.36), 0.012, L, 0.6),                     # lid crease
        stroke((0.18, 0.56), (0.17, 0.66), (0.15, 0.72), 0.02, L, 0.9),                      # cheek line
        stroke((0.20, 0.64), (0.26, 0.60), (0.34, 0.60), 0.012, L, 0.6),
        stroke((0.12, 0.62), (0.12, 0.66), (0.13, 0.70), 0.014, L, 0.9),                     # grin crease
        stroke((0.20, 0.86), (0.30, 0.95), (0.42, 0.98), 0.05, dark, 0.3),
    ]
    shapes = sym(half, W_HEAD)
    shapes += [
        stroke((0.48, 0.45), (0.47, 0.54), (0.45, 0.58), 0.012, L, 0.8),
        stroke((0.45, 0.585), (0.50, 0.60), (0.55, 0.585), 0.014, L),
        ellipse((0.47, 0.585), (0.01, 0.006), L), ellipse((0.53, 0.585), (0.01, 0.006), L),
    ]
    top = curve_from((0.15, 0.665), (0.50, 0.775), (0.85, 0.665))
    bot = curve_from((0.17, 0.685), (0.50, 0.885), (0.83, 0.685))
    shapes.append(stroke((0.14, 0.672), (0.50, 0.83), (0.86, 0.672), 0.10, (120, 36, 36), 1, (0.3, 1, 0.3)))
    shapes += teeth_band(top, bot, 14, (250, 248, 240), (130, 100, 96), L, 0.018)
    shapes += [
        stroke((0.13, 0.66), (0.50, 0.76), (0.87, 0.66), 0.016, (120, 30, 30)),
        stroke((0.15, 0.69), (0.50, 0.91), (0.85, 0.69), 0.02, (120, 30, 30)),
        stroke((0.43, 0.94), (0.50, 0.955), (0.57, 0.94), 0.012, L, 0.6),
    ]
    return shapes


def face_abnormal():
    st = STYLES["Abnormal"]
    L, skin = st["line"], st["skin"]
    dark = shade(skin, 0.62)
    half = [
        stroke((0.20, 0.36), (0.33, 0.37), (0.45, 0.44), 0.06, dark, 0.5),
        stroke((0.17, 0.33), (0.31, 0.34), (0.46, 0.41), 0.048, (30, 14, 10), 1, (0.5, 1, 0.9)),
        ellipse((0.32, 0.46), (0.085, 0.040), (40, 10, 6), -10),                             # socket
        ellipse((0.32, 0.46), (0.068, 0.030), (255, 120, 24), -10, 1, True),                  # glow
        ellipse((0.325, 0.46), (0.032, 0.026), (255, 214, 60), 0, 1, True),                   # amber iris
        ellipse((0.325, 0.46), (0.032, 0.026), (220, 30, 20), 0, 0.35, True),
        ellipse((0.325, 0.46), (0.006, 0.022), (20, 6, 4)),                                  # slit pupil
        stroke((0.22, 0.46), (0.30, 0.41), (0.42, 0.45), 0.02, (20, 8, 6), 1, (0.4, 1, 0.8)),
        stroke((0.37, 0.57), (0.30, 0.66), (0.28, 0.78), 0.022, L),
        stroke((0.21, 0.58), (0.23, 0.64), (0.20, 0.70), 0.014, L, 0.8),
        line((0.22, 0.22), (0.34, 0.24), 0.012, L, 0.7),                                     # forehead lines
        line((0.25, 0.16), (0.40, 0.18), 0.012, L, 0.6),
        stroke((0.16, 0.82), (0.26, 0.94), (0.40, 0.98), 0.06, dark, 0.35),
    ]
    shapes = sym(half, W_HEAD)
    shapes += [
        stroke((0.49, 0.20), (0.505, 0.32), (0.49, 0.48), 0.032, L, 1, (0.2, 1, 0.6)),
        stroke((0.47, 0.50), (0.455, 0.58), (0.44, 0.62), 0.016, L),
        stroke((0.435, 0.625), (0.50, 0.645), (0.565, 0.625), 0.018, L),
        ellipse((0.465, 0.625), (0.013, 0.008), L), ellipse((0.535, 0.625), (0.013, 0.008), L),
    ]
    # open snarl: dark red mouth, upper and lower teeth rows, fangs
    shapes.append(rect((0.50, 0.785), (0.58, 0.13), (70, 12, 12), 0, 0.45))
    top_u = curve_from((0.24, 0.735), (0.50, 0.71), (0.76, 0.735))
    bot_u = curve_from((0.25, 0.765), (0.50, 0.745), (0.75, 0.765))
    shapes += teeth_band(top_u, bot_u, 10, (246, 236, 214), (110, 70, 60), L, 0.016, True)
    top_l = curve_from((0.25, 0.81), (0.50, 0.83), (0.75, 0.81))
    bot_l = curve_from((0.24, 0.84), (0.50, 0.865), (0.76, 0.84))
    shapes += teeth_band(top_l, bot_l, 10, (240, 228, 206), (110, 70, 60), L, 0.016, True)
    for x, s in ((0.30, 1), (0.70, -1)):
        shapes.append(rect((x, 0.772), (0.024, 0.06), (250, 242, 222), 4 * s, 0.4))       # upper fangs
        shapes.append(rect((x + 0.03 * s, 0.805), (0.02, 0.05), (244, 234, 214), -4 * s, 0.4))
    shapes += [
        stroke((0.21, 0.74), (0.50, 0.69), (0.79, 0.74), 0.02, (90, 20, 16)),
        stroke((0.21, 0.83), (0.50, 0.885), (0.79, 0.83), 0.022, (90, 20, 16)),
        stroke((0.20, 0.72), (0.21, 0.78), (0.21, 0.84), 0.016, L),
        stroke((0.80, 0.72), (0.79, 0.78), (0.79, 0.84), 0.016, L),
    ]
    return shapes


def head_art(style):
    st = STYLES[style]
    L, skin = st["line"], st["skin"]
    front = {"Standard": face_standard, "Grinning": face_grinning, "Abnormal": face_abnormal}[style]()
    art = {"Front": front, "Right": ear(L, skin), "Left": mirror(ear(L, skin), 1.0),
           "Back": [], "Top": [], "Bottom": []}
    if style == "Standard":
        art["Back"] = [stroke((0.25, 0.80), (0.50, 0.86), (0.75, 0.80), 0.016, L, 0.7)]
    else:
        # scalp under the hair, so gaps between strands never show bare skin
        hc = st["hair"]
        art["Top"] = [rect((0.5, 0.5), (1.2, 1.2), hc)]
        art["Back"] = [rect((0.5, 0.36), (1.2, 0.80), hc)]
        art["Right"] = [rect((0.5, 0.12), (1.2, 0.30), hc)] + art["Right"]
        art["Left"] = [rect((0.5, 0.12), (1.2, 0.30), hc)] + art["Left"]
        art["Front"] = [rect((0.5, 0.04), (1.2, 0.10), hc)] + front
    return art


def all_art(style):
    art = body_art(style)
    art["Head"] = head_art(style)
    return art


# ---------------------------------------------------------------------------
# Hair: clumps in head-local units (head centre = origin, front = -Z).
# Each clump is a quadratic curve root -> ctrl -> tip with a root width.
# The .glb splits each clump into several thin tapered strands; the game
# builds each clump from two parts.
# ---------------------------------------------------------------------------
HX, HY, HZ = 0.5, 0.525, 0.5


def hair_clumps(style, chunky=True):
    """Hair clumps. chunky=True keeps every other clump and makes it about twice
    as wide: fewer, bigger, sculpted-looking locks (the Meshy-style look)."""
    clumps = _hair_clumps_fine(style)
    if not chunky:
        return clumps
    out = []
    for c in clumps[::2]:
        c = dict(c)
        c["w"] = c["w"] * 1.9
        out.append(c)
    return out


def _hair_clumps_fine(style):
    rnd = random.Random({"Grinning": 7, "Abnormal": 11}.get(style, 0))
    clumps = []

    def add(root, ctrl, tip, w):
        clumps.append({"root": root, "ctrl": ctrl, "tip": tip, "w": w})

    if style == "Grinning":
        # bangs: spiky fringe over the forehead, eyes left visible
        for i in range(9):
            x = -0.42 + i * 0.105 + rnd.uniform(-0.02, 0.02)
            tip_y = rnd.uniform(0.12, 0.26) if abs(x) < 0.3 else rnd.uniform(0.0, 0.14)
            add((x, HY + 0.02, -HZ + 0.06), (x * 1.05, HY - 0.05, -HZ - 0.08),
                (x * 1.1 + rnd.uniform(-0.04, 0.04), tip_y, -HZ - 0.06), 0.13)
        # sides, hanging to the jaw
        for s in (-1, 1):
            for j in range(6):
                z = -0.42 + j * 0.17
                add((s * (HX - 0.04), HY + 0.02, z), (s * (HX + 0.09), HY - 0.1, z),
                    (s * (HX + 0.08 + rnd.uniform(0, 0.05)), rnd.uniform(-0.40, -0.22), z + rnd.uniform(-0.04, 0.06)), 0.18)
        # curtains at the front corners that frame the face
        for s in (-1, 1):
            for k in range(2):
                x = s * (0.40 + 0.08 * k)
                add((x, HY + 0.02, -HZ + 0.04), (x * 1.08, HY - 0.15, -HZ - 0.09),
                    (x * 1.12, rnd.uniform(-0.32, -0.18), -HZ - 0.05), 0.15)
        # back
        for i in range(7):
            x = -0.42 + i * 0.14
            add((x, HY + 0.02, HZ - 0.05), (x * 1.05, HY - 0.1, HZ + 0.1),
                (x * 1.1, rnd.uniform(-0.45, -0.30), HZ + 0.08 + rnd.uniform(0, 0.04)), 0.18)
        # messy crown
        for i in range(10):
            a = i / 10 * math.tau
            r = 0.3
            x, z = math.cos(a) * r, math.sin(a) * r
            add((x * 0.6, HY + 0.1, z * 0.6), (x, HY + 0.18, z),
                (x * 1.45, HY + 0.12 + rnd.uniform(0, 0.08), z * 1.45), 0.16)
    elif style == "Abnormal":
        for i in range(9):
            x = -0.42 + i * 0.105 + rnd.uniform(-0.02, 0.02)
            add((x, HY + 0.02, -HZ + 0.06), (x * 1.1, HY - 0.02, -HZ - 0.1),
                (x * 1.2 + rnd.uniform(-0.05, 0.05), rnd.uniform(0.02, 0.2), -HZ - 0.08), 0.14)
        for s in (-1, 1):
            for j in range(6):
                z = -0.42 + j * 0.17
                add((s * (HX - 0.04), HY + 0.04, z), (s * (HX + 0.16), HY - 0.05, z),
                    (s * (HX + 0.20 + rnd.uniform(0, 0.08)), rnd.uniform(-0.62, -0.40), z + rnd.uniform(-0.04, 0.08)), 0.2)
        for i in range(7):
            x = -0.42 + i * 0.14
            add((x, HY + 0.04, HZ - 0.05), (x * 1.1, HY - 0.05, HZ + 0.18),
                (x * 1.25, rnd.uniform(-0.70, -0.50), HZ + 0.16 + rnd.uniform(0, 0.06)), 0.2)
        # wild spikes thrown up and out (the "horns" in the reference)
        for s in (-1, 1):
            for k in range(3):
                z = -0.25 + k * 0.22
                add((s * 0.22, HY + 0.08, z), (s * 0.45, HY + 0.25, z),
                    (s * (0.78 + k * 0.05), HY + 0.42 - k * 0.08, z + 0.05), 0.17)
        for i in range(8):
            a = i / 8 * math.tau + 0.3
            x, z = math.cos(a) * 0.28, math.sin(a) * 0.28
            add((x * 0.5, HY + 0.12, z * 0.5), (x, HY + 0.24, z),
                (x * 1.5, HY + 0.22 + rnd.uniform(0, 0.12), z * 1.5), 0.17)
    return clumps


def hair_cap(style):
    """Hair cap (rounded box) that covers the scalp: (size, centre, radius)."""
    if style == "Grinning":
        return (1.10, 0.30, 1.10), (0.0, HY - 0.06, 0.02), 0.12
    if style == "Abnormal":
        return (1.14, 0.34, 1.14), (0.0, HY - 0.05, 0.03), 0.13
    return None
