"""
Pure Titan v2 - procedural, R15-segmented Titan model for the AOT Roblox game.

What it builds
  A ~30 stud tall naked, deformed giant (no genitals) with a smooth organic body,
  an oversized head, a huge wide grin full of teeth, staring eyes, messy dark
  shoulder-length hair and a separate "Nape" object at the back of the neck.

How it works
  The body is described as a signed distance field (SDF): tapered capsules and
  ellipsoids blended together with smooth unions, plus smooth subtractions for
  the mouth and eye sockets. The field is sampled on a voxel grid and turned
  into a mesh with a "surface nets" mesher (numpy only, no add-ons). That one
  seamless skin is then split into Roblox R15 parts (Head, UpperTorso, ...),
  each part is capped, decimated to under 10k triangles and given smooth
  normals sampled from the field so the seams between parts don't show.

Run it
  Headless:   <blender-or-bpy-python> blender/titans/titan_pure_v2.py
              (with the Blender app: blender -b -P blender/titans/titan_pure_v2.py)
  In Blender: Scripting tab > Open > this file > Run Script.
  Options (after "--"):  --no-render   skip review renders
                         --no-export   skip FBX/.blend output
                         --samples N   Cycles samples (default 48)
                         --res R       voxel size in studs (default 0.07)
                         --debug-parts colour each R15 part differently
                         --root DIR    write outputs under DIR instead of the repo

Outputs (relative to the repository root)
  assets/titans/review/titan_pure_v2_front.png, _three_quarter.png, _back.png
  assets/titans/export/AOT_Titan_Pure_v2.fbx
  assets/titans/source/AOT_Titan_Pure_v2.blend

Units and axes: 1 Blender unit = 1 stud. Modelled Z-up facing -Y (Blender
convention); the FBX is written Y-up, -Z forward for Roblox's 3D Importer.
"""

import math
import os
import sys

import bpy  # must come before bmesh when bpy runs as a Python module
import bmesh
import numpy as np
from mathutils import Matrix, Vector

# ---------------------------------------------------------------------------
# Options and paths
# ---------------------------------------------------------------------------

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def _opt(name, default, cast=str):
    if name in ARGS:
        i = ARGS.index(name)
        if i + 1 < len(ARGS):
            return cast(ARGS[i + 1])
    return default


DO_RENDER = "--no-render" not in ARGS
DO_EXPORT = "--no-export" not in ARGS
DEBUG_PARTS = "--debug-parts" in ARGS
SAMPLES = _opt("--samples", 48, int)
VOXEL = _opt("--res", 0.07, float)
MAX_TRIS = 9500


def _repo_root():
    here = None
    try:
        here = os.path.dirname(os.path.abspath(__file__))
    except NameError:
        pass
    if not here or not os.path.isdir(here):
        # Running from Blender's text editor: use the saved text file path.
        for t in bpy.data.texts:
            if t.filepath and t.filepath.endswith("titan_pure_v2.py"):
                here = os.path.dirname(bpy.path.abspath(t.filepath))
                break
    if not here:
        return os.getcwd()
    return os.path.normpath(os.path.join(here, "..", ".."))


ROOT = _opt("--root", _repo_root())
REVIEW_DIR = os.path.join(ROOT, "assets", "titans", "review")
EXPORT_DIR = os.path.join(ROOT, "assets", "titans", "export")
SOURCE_DIR = os.path.join(ROOT, "assets", "titans", "source")

# ---------------------------------------------------------------------------
# Signed distance field primitives (vectorised, numpy)
# ---------------------------------------------------------------------------


def _dot(a, b):
    return np.sum(a * b, axis=-1)


def sd_round_cone(p, a, b, r1, r2):
    """Exact SDF of a capsule whose radius tapers from r1 (at a) to r2 (at b)."""
    a = np.asarray(a, float)
    b = np.asarray(b, float)
    ba = b - a
    l2 = float(ba @ ba)
    rr = r1 - r2
    a2 = l2 - rr * rr
    il2 = 1.0 / l2
    pa = p - a
    y = _dot(pa, ba)
    z = y - l2
    w = pa * l2 - y[..., None] * ba
    x2 = _dot(w, w)
    y2 = y * y * l2
    z2 = z * z * l2
    k = math.copysign(1.0, rr) * rr * rr * x2
    d_end = np.sqrt(x2 + z2) * il2 - r2
    d_start = np.sqrt(x2 + y2) * il2 - r1
    d_mid = (np.sqrt(np.maximum(x2 * a2 * il2, 0.0)) + y * rr) * il2 - r1
    return np.where(np.sign(z) * a2 * z2 > k, d_end, np.where(np.sign(y) * a2 * y2 < k, d_start, d_mid))


def sd_ellipsoid(p, c, r, rot=None):
    """Approximate ellipsoid SDF. rot is a 3x3 matrix (world->local) or None."""
    q = p - np.asarray(c, float)
    if rot is not None:
        q = q @ np.asarray(rot, float).T
    r = np.asarray(r, float)
    k0 = np.sqrt(_dot(q / r, q / r))
    k1 = np.sqrt(_dot(q / (r * r), q / (r * r)))
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)


def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1.0 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def rot_from_euler(rx=0.0, ry=0.0, rz=0.0):
    """World->local rotation for an ellipsoid rotated by the given euler (rad)."""
    m = Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(ry, 3, "Y") @ Matrix.Rotation(rx, 3, "X")
    return np.array(m.transposed())


class Field:
    """Ordered list of SDF primitives combined with smooth union / subtraction."""

    def __init__(self):
        self.prims = []  # (op, k, fn, lo, hi, tag)

    def _add(self, op, k, fn, lo, hi, tag):
        self.prims.append((op, k, fn, np.asarray(lo, float), np.asarray(hi, float), tag))

    def cone(self, a, b, r1, r2, k=0.3, op="add", tag=None):
        a = np.asarray(a, float)
        b = np.asarray(b, float)
        rm = max(r1, r2)
        lo = np.minimum(a, b) - rm
        hi = np.maximum(a, b) + rm
        self._add(op, k, lambda p, a=a, b=b: sd_round_cone(p, a, b, r1, r2), lo, hi, tag)

    def ball(self, c, r, k=0.3, op="add", tag=None):
        self.ellipsoid(c, (r, r, r), k=k, op=op, tag=tag)

    def ellipsoid(self, c, r, k=0.3, rot=None, op="add", tag=None):
        c = np.asarray(c, float)
        rm = max(r)
        self._add(op, k, lambda p, c=c, r=r, rot=rot: sd_ellipsoid(p, c, r, rot), c - rm, c + rm, tag)

    def chain(self, pts, radii, k=0.3, op="add", tag=None):
        for i in range(len(pts) - 1):
            self.cone(pts[i], pts[i + 1], radii[i], radii[i + 1], k=k, op=op, tag=tag)

    # -- evaluation ---------------------------------------------------------
    def eval_points(self, p, upto=None, skip_sub=False):
        p = np.asarray(p, float)
        d = np.full(p.shape[0], 1e3)
        prims = self.prims if upto is None else self.prims[:upto]
        for op, k, fn, lo, hi, _tag in prims:
            if skip_sub and op == "sub":
                continue
            pad = k + 0.05
            m = np.all((p >= lo - pad) & (p <= hi + pad), axis=1)
            if op == "sub":
                # subtraction only matters near the cutter
                if not m.any():
                    continue
                d[m] = smax(d[m], -fn(p[m]), k)
            else:
                if not m.any():
                    continue
                d[m] = smin(d[m], fn(p[m]), k)
        return d

    def tag_distance(self, p, tag):
        """Unblended distance to all primitives that carry `tag`."""
        d = np.full(p.shape[0], 1e3)
        for _op, _k, fn, lo, hi, t in self.prims:
            if t == tag:
                m = np.all((p >= lo - 0.5) & (p <= hi + 0.5), axis=1)
                if m.any():
                    d[m] = np.minimum(d[m], fn(p[m]))
        return d

    def gradient(self, p, eps=0.01):
        g = np.zeros_like(p)
        for i in range(3):
            e = np.zeros(3)
            e[i] = eps
            g[:, i] = self.eval_points(p + e) - self.eval_points(p - e)
        n = np.linalg.norm(g, axis=1, keepdims=True)
        return g / np.maximum(n, 1e-9)

    def eval_grid(self, origin, shape, h):
        """Sample the field on a regular grid; each primitive only touches its box."""
        F = np.full(shape, 1e3, dtype=np.float32)
        origin = np.asarray(origin, float)
        for op, k, fn, lo, hi, _tag in self.prims:
            pad = k + 2 * h
            i0 = np.maximum(np.floor((lo - pad - origin) / h).astype(int), 0)
            i1 = np.minimum(np.ceil((hi + pad - origin) / h).astype(int) + 1, np.array(shape))
            if np.any(i1 <= i0):
                continue
            xs = origin[0] + h * np.arange(i0[0], i1[0])
            ys = origin[1] + h * np.arange(i0[1], i1[1])
            zs = origin[2] + h * np.arange(i0[2], i1[2])
            P = np.stack(np.meshgrid(xs, ys, zs, indexing="ij"), axis=-1)
            sub = F[i0[0]:i1[0], i0[1]:i1[1], i0[2]:i1[2]].astype(float)
            d = fn(P.reshape(-1, 3)).reshape(sub.shape)
            if op == "sub":
                sub = smax(sub, -d, k)
            else:
                sub = smin(sub, d, k)
            F[i0[0]:i1[0], i0[1]:i1[1], i0[2]:i1[2]] = sub
        return F

    def probe(self, start, direction, max_dist=10.0, step=0.02):
        """March from `start` along `direction` until the surface; returns the hit point."""
        start = np.asarray(start, float)
        direction = np.asarray(direction, float)
        direction = direction / np.linalg.norm(direction)
        ts = np.arange(0.0, max_dist, step)
        pts = start + ts[:, None] * direction
        d = self.eval_points(pts)
        inside = np.nonzero(d < 0)[0]
        if len(inside) == 0:
            return start + max_dist * direction
        i = inside[0]
        if i == 0:
            return start
        t = ts[i - 1] + step * d[i - 1] / (d[i - 1] - d[i])
        return start + t * direction


# ---------------------------------------------------------------------------
# Surface nets mesher
# ---------------------------------------------------------------------------


def surface_nets(F, origin, h):
    nx, ny, nz = F.shape
    inside = F < 0
    cell_sum = np.zeros((nx - 1, ny - 1, nz - 1, 3))
    cell_cnt = np.zeros((nx - 1, ny - 1, nz - 1))
    faces = []

    def edge_points(axis):
        sl0 = [slice(None)] * 3
        sl1 = [slice(None)] * 3
        sl0[axis] = slice(0, -1)
        sl1[axis] = slice(1, None)
        f0 = F[tuple(sl0)].astype(float)
        f1 = F[tuple(sl1)].astype(float)
        cross = (f0 < 0) != (f1 < 0)
        t = np.where(cross, f0 / np.where(cross, f0 - f1, 1.0), 0.0)
        return cross, t, f0 < 0

    for axis in range(3):
        cross, t, in0 = edge_points(axis)
        idx = np.nonzero(cross)
        pos = np.stack(idx, axis=1).astype(float)
        pos[:, axis] += t[idx]
        # Each edge touches up to 4 cells (vary the two other axes by -1/0).
        others = [a for a in range(3) if a != axis]
        for da in (0, 1):
            for db in (0, 1):
                ci = [idx[0].copy(), idx[1].copy(), idx[2].copy()]
                ci[others[0]] = ci[others[0]] - da
                ci[others[1]] = ci[others[1]] - db
                ok = (ci[others[0]] >= 0) & (ci[others[0]] < F.shape[others[0]] - 1) & \
                     (ci[others[1]] >= 0) & (ci[others[1]] < F.shape[others[1]] - 1) & \
                     (ci[axis] < F.shape[axis] - 1)
                cc = tuple(c[ok] for c in ci)
                np.add.at(cell_sum, cc, pos[ok])
                np.add.at(cell_cnt, cc, 1)
        # quads for interior edges
        ok = (idx[others[0]] >= 1) & (idx[others[0]] < F.shape[others[0]] - 1) & \
             (idx[others[1]] >= 1) & (idx[others[1]] < F.shape[others[1]] - 1)
        e = [i[ok] for i in idx]
        flip = in0[idx][ok]
        quads = []
        for da, db in ((1, 1), (0, 1), (0, 0), (1, 0)):
            ci = [e[0].copy(), e[1].copy(), e[2].copy()]
            ci[others[0]] -= da
            ci[others[1]] -= db
            quads.append(ci)
        faces.append((quads, flip, axis))

    active = cell_cnt > 0
    vid = -np.ones(cell_cnt.shape, dtype=np.int64)
    vid[active] = np.arange(active.sum())
    verts = cell_sum[active] / cell_cnt[active][:, None]
    verts = np.asarray(origin) + verts * h
    polys = []
    for quads, flip, axis in faces:
        q = np.stack([vid[tuple(c)] for c in quads], axis=1)
        # orientation: outward normal points from inside to outside
        q = np.where(flip[:, None], q, q[:, ::-1])
        if axis == 1:
            q = q[:, ::-1]
        polys.append(q)
    polys = np.concatenate(polys, axis=0)
    polys = polys[np.all(polys >= 0, axis=1)]
    return verts, polys


def orient_polys(verts, polys, field):
    """Flip quads whose winding disagrees with the field gradient (outward)."""
    q = verts[polys]
    n = np.cross(q[:, 2] - q[:, 0], q[:, 3] - q[:, 1])
    g = field.gradient(q.mean(axis=1))
    flip = np.sum(n * g, axis=1) < 0
    polys = polys.copy()
    polys[flip] = polys[flip][:, ::-1]
    return polys


# ---------------------------------------------------------------------------
# Anatomy (Z-up, facing -Y, titan's left = +X). Height ~30 studs.
# ---------------------------------------------------------------------------

V = np.array

# Joint landmarks shared by the body field, the R15 split and the pivots.
J = {
    "root": V((0.0, 0.0, 13.6)),
    "waist": V((0.0, 0.0, 17.2)),
    "neck": V((0.0, 0.35, 23.9)),
    "head_top": V((0.0, 0.0, 30.0)),
}
for s, side in ((1, "Left"), (-1, "Right")):
    J[side + "Shoulder"] = V((s * 4.75, 0.25, 22.15))
    J[side + "Elbow"] = V((s * 6.25, 0.45, 15.7))
    J[side + "Wrist"] = V((s * 7.15, -0.35, 10.15))
    J[side + "Fingertip"] = V((s * 7.45, -0.65, 6.6))
    J[side + "Hip"] = V((s * 1.85, 0.1, 12.9))
    J[side + "Knee"] = V((s * 2.15, -0.35, 7.2))
    J[side + "Ankle"] = V((s * 2.25, 0.35, 1.35))
    J[side + "Toe"] = V((s * 2.55, -2.75, 0.45))


def build_body(f):
    """Adds every additive body primitive to field f."""
    # --- torso core ------------------------------------------------------
    f.ellipsoid((0, 0.15, 20.5), (3.35, 2.05, 2.9), k=0.6)          # ribcage
    f.ellipsoid((0, 0.35, 22.4), (3.6, 1.7, 1.15), k=0.8)           # upper chest / shoulders line
    f.ellipsoid((0, -0.35, 17.2), (2.95, 2.05, 2.45), k=1.2)       # belly (slight pot)
    f.ellipsoid((0, -0.95, 16.6), (2.0, 1.45, 1.6), k=0.8)         # lower belly bulge
    f.ellipsoid((0, 0.25, 14.4), (2.75, 1.95, 1.75), k=1.0)        # pelvis
    f.cone((0, 0.9, 18.5), (0, 1.0, 22.0), 1.0, 1.1, k=0.8)        # back / spine mass
    for s in (1, -1):
        f.ellipsoid((s * 1.65, -1.45, 21.0), (1.65, 0.75, 1.15), k=0.6, rot=rot_from_euler(0, s * 0.25, 0))  # pecs
        f.ellipsoid((s * 2.0, 1.35, 20.9), (1.5, 0.7, 1.7), k=0.7)                                     # shoulder blades
        f.ellipsoid((s * 2.6, 0.2, 18.9), (0.9, 1.5, 2.2), k=0.7)                                      # lats / flank
        f.ellipsoid((s * 1.3, 1.2, 13.6), (1.4, 1.1, 1.4), k=0.6)                                      # glutes
        f.ellipsoid((s * 2.3, 0.0, 15.2), (0.75, 1.25, 1.1), k=0.9)                                    # hip flank
        # collarbones
        f.cone((s * 0.55, -0.85, 23.0), (s * 3.9, -0.15, 22.95), 0.3, 0.3, k=0.35)
        # trapezius: neck to shoulder
        f.cone((s * 0.6, 0.65, 24.0), (s * 3.7, 0.35, 22.75), 0.8, 0.85, k=0.6)
        # deltoid
        f.ellipsoid(J[("Left" if s > 0 else "Right") + "Shoulder"] + V((s * 0.15, -0.1, 0.05)), (1.45, 1.45, 1.5), k=0.6)

    # --- ribs: probe the flank surface, then lay thin ridges just under it -----
    for s in (1, -1):
        for i in range(4):
            pts = []
            for u in np.linspace(0.0, 1.0, 6):
                ang = math.radians(15 + 70 * u)                 # from the side round to the front
                z = 20.0 - i * 0.8 - u * (0.9 + 0.15 * i)
                d = V((s * math.cos(ang), -math.sin(ang), 0.0))
                hit = f.probe(V((0, 0.1, z)) + d * 7.0, -d, max_dist=7.0)
                pts.append(hit - d * 0.08)
            f.chain(pts, [0.13, 0.15, 0.15, 0.14, 0.12, 0.09], k=0.3, tag="rib")
    f.ball((0, -2.25, 16.9), 0.14, k=0.12, op="sub")    # navel

    # --- neck --------------------------------------------------------------
    f.cone((0, 0.35, 22.6), (0, 0.25, 25.2), 1.45, 1.3, k=0.6)
    for s in (1, -1):  # sternocleidomastoid
        f.cone((s * 0.4, -0.6, 23.1), (s * 1.0, 0.1, 25.2), 0.35, 0.4, k=0.35)

    # --- arms ----------------------------------------------------------------
    for s, side in ((1, "Left"), (-1, "Right")):
        sh, el, wr = J[side + "Shoulder"], J[side + "Elbow"], J[side + "Wrist"]
        f.chain([sh, (sh + el) / 2, el], [1.3, 1.2, 0.95], k=0.4)
        f.ellipsoid(sh + (el - sh) * 0.45 + V((0, -0.45, 0)), (0.75, 0.75, 1.6), k=0.5,
                    rot=rot_from_euler(0, s * 0.22, 0))   # biceps
        f.ellipsoid(sh + (el - sh) * 0.4 + V((0, 0.5, 0)), (0.8, 0.75, 1.8), k=0.5,
                    rot=rot_from_euler(0, s * 0.22, 0))   # triceps
        f.chain([el, el + (wr - el) * 0.3, wr], [0.98, 1.0, 0.68], k=0.4)
        f.ellipsoid(el + (wr - el) * 0.25 + V((s * 0.2, -0.1, 0)), (0.85, 0.8, 1.55), k=0.5,
                    rot=rot_from_euler(0, s * 0.15, 0))   # forearm mass
        build_hand(f, s, side)

    # --- legs ----------------------------------------------------------------
    for s, side in ((1, "Left"), (-1, "Right")):
        hp, kn, an = J[side + "Hip"], J[side + "Knee"], J[side + "Ankle"]
        f.chain([hp + V((s * 0.1, 0, 0.4)), (hp + kn) / 2, kn], [1.9, 1.62, 1.18], k=0.6)
        f.ellipsoid(hp + (kn - hp) * 0.42 + V((s * 0.15, -0.55, 0)), (1.35, 1.2, 2.5), k=0.7)  # quads
        f.ellipsoid(hp + (kn - hp) * 0.35 + V((-s * 0.45, 0.1, 0)), (0.8, 1.0, 2.1), k=0.6)  # inner thigh
        f.ball(kn + V((0, -0.85, 0.15)), 0.6, k=0.4)                                         # kneecap
        f.chain([kn, kn + (an - kn) * 0.45, an], [1.15, 1.0, 0.7], k=0.5)
        f.ellipsoid(kn + (an - kn) * 0.28 + V((0, 0.55, 0)), (0.95, 0.85, 1.9), k=0.6)       # calf
        # foot: heel, arch, ball, toes
        f.ellipsoid(an + V((0, 0.25, -0.75)), (0.75, 0.85, 0.65), k=0.4)
        f.chain([an + V((0, 0.0, -0.4)), an + V((s * 0.15, -1.9, -0.85))], [0.75, 0.7], k=0.4)
        f.ellipsoid(an + V((s * 0.2, -2.15, -0.95)), (0.95, 0.75, 0.42), k=0.35)
        for i, dx in enumerate((-0.6, -0.25, 0.08, 0.38, 0.62)):
            base = an + V((s * (0.2 + dx), -2.4, -0.95))
            tip = base + V((s * dx * 0.12, -0.75 + abs(dx) * 0.35 + (0.12 if i == 0 else 0), -0.05))
            r = 0.3 if i == 0 else 0.2
            f.cone(base, tip, r + 0.05, r, k=0.12)


def build_hand(f, s, side):
    wr = J[side + "Wrist"]
    down = V((s * 0.06, -0.06, -1.0))
    palm = wr + down * 1.05 + V((s * 0.05, 0, 0))
    f.ellipsoid(palm, (0.58, 1.02, 1.1), k=0.35, rot=rot_from_euler(0.08, -s * 0.06, 0))
    f.cone(wr + V((0, 0, 0.3)), palm, 0.65, 0.55, k=0.35)
    # four fingers (front to back along -Y), slightly curled
    for i, dy in enumerate((-0.7, -0.23, 0.24, 0.7)):
        length = (1.5, 1.65, 1.55, 1.25)[i]
        knuckle = palm + V((s * 0.02, dy * 1.05, -0.95 + abs(dy) * 0.12))
        mid = knuckle + V((-s * 0.05, dy * 0.08 - 0.12, -length * 0.55))
        tip = mid + V((-s * 0.12, -0.28, -length * 0.42))
        f.chain([knuckle, mid, tip], [0.37, 0.33, 0.27], k=0.12)
    # thumb: on the front side, pointing down/forward
    tb = palm + V((-s * 0.18, -0.8, 0.25))
    t1 = tb + V((-s * 0.12, -0.5, -0.75))
    t2 = t1 + V((-s * 0.05, -0.15, -0.65))
    f.chain([tb, t1, t2], [0.46, 0.37, 0.3], k=0.2)


# Head landmarks (filled in by build_head, used by teeth/eyes/hair builders).
HEAD = {}


def build_head(f):
    """Additive head shapes, then mouth and eye-socket cuts (needs probing)."""
    HEAD["n_body"] = len(f.prims)
    f.ellipsoid((0, 0.35, 27.55), (2.35, 2.55, 2.45), k=0.5)            # cranium
    f.ellipsoid((0, -0.55, 25.85), (2.25, 1.95, 1.45), k=0.9)           # wide jaw / cheeks
    f.ellipsoid((0, -1.55, 24.95), (1.05, 0.85, 0.7), k=0.6)            # chin
    f.ellipsoid((0, -1.2, 27.1), (1.95, 1.2, 1.4), k=0.7)               # mid-face
    for s in (1, -1):
        f.ellipsoid((s * 1.45, -1.6, 26.6), (0.75, 0.55, 0.55), k=0.5)  # cheekbones
        f.ellipsoid((s * 1.95, -0.85, 25.75), (0.55, 0.8, 0.85), k=0.6) # grin cheeks (pushed up)
        f.ellipsoid((s * 2.35, 0.25, 27.0), (0.3, 0.6, 0.95), k=0.25,
                    rot=rot_from_euler(0, 0, s * 0.25))                # ears
    f.cone((-1.45, -2.0, 28.05), (1.45, -2.0, 28.05), 0.42, 0.42, k=0.45)   # brow ridge
    f.ellipsoid((0, -2.05, 28.9), (1.6, 0.5, 0.8), k=0.5)               # forehead
    # nose
    f.cone((0, -2.25, 27.75), (0, -2.85, 26.75), 0.26, 0.38, k=0.3)
    for s in (1, -1):
        f.ball((s * 0.36, -2.55, 26.7), 0.27, k=0.2)

    # --- mouth: probe the face surface along the grin curve --------------------
    n_add = len(f.prims)
    curve = []
    for t in np.linspace(-1.0, 1.0, 25):
        x = 2.2 * math.sin(t * 1.25) / math.sin(1.25)
        z = 25.6 + 0.7 * t * t
        hit = f.probe((x, -6.0, z), (0, 1, 0), max_dist=8.0)
        curve.append(hit)
    curve = np.array(curve)
    HEAD["mouth_curve"] = curve
    # opening half-height: widest at centre, closing at the corners
    radii = [0.08 + 0.5 * math.sqrt(max(0.0, 1.0 - t * t)) for t in np.linspace(-1.0, 1.0, 25)]
    HEAD["mouth_radii"] = radii
    # sink the cutter a bit behind the surface so the cavity has depth
    normals = []
    for i, p in enumerate(curve):
        nrm = f.gradient(p[None, :])[0]
        nrm[2] = 0.0
        nrm /= np.linalg.norm(nrm)
        normals.append(nrm)
    normals = np.array(normals)
    HEAD["mouth_normals"] = normals
    cut_pts = curve - normals * 0.12
    for i in range(len(cut_pts) - 1):
        f.cone(cut_pts[i], cut_pts[i + 1], radii[i], radii[i + 1], k=0.08, op="sub", tag="mouth")
    # thin stretched lips around the grin
    for off, r in ((0.56, 0.16), (-0.56, 0.17)):
        lip = []
        for i, p in enumerate(curve):
            t = np.linspace(-1.0, 1.0, 25)[i]
            lip.append(p + V((0, 0, off * math.sqrt(max(0.0, 1 - t * t)) + math.copysign(0.06, off))) - normals[i] * 0.05)
        for i in range(len(lip) - 1):
            f.cone(lip[i], lip[i + 1], r, r, k=0.12, tag="lip")

    # --- eyes: sockets cut where the eyeballs sit -----------------------------
    for s, side in ((1, "Left"), (-1, "Right")):
        hit = f.probe((s * 0.88, -6.0, 27.35), (0, 1, 0), max_dist=8.0)
        c = hit + V((0, 0.36, 0))
        HEAD[side + "Eye"] = c
        f.ball(c + V((0, -0.05, 0.02)), 0.54, k=0.1, op="sub", tag="socket")
    # eyelid rims (added after the cuts so they stay)
    for side in ("Left", "Right"):
        c = HEAD[side + "Eye"]
        ring = []
        for a in np.linspace(0, 2 * math.pi, 19):
            ring.append(c + V((0.45 * math.cos(a), -0.3, 0.31 * math.sin(a) - 0.02)))
        for i in range(18):
            a = (i + 0.5) / 18 * 2 * math.pi
            r = 0.1 + 0.09 * max(0.0, math.sin(a))  # heavier upper lid
            f.cone(ring[i], ring[i + 1], r, r, k=0.1, tag="lid")
    HEAD["n_add"] = n_add


def build_field():
    f = Field()
    build_body(f)
    build_head(f)
    return f


def mesh_from_field(f, h):
    lo = V((-10.5, -5.5, -0.6))
    hi = V((10.5, 5.0, 30.6))
    shape = tuple(int(x) for x in np.ceil((hi - lo) / h) + 1)
    F = f.eval_grid(lo, shape, h)
    # flat soles: clip everything under the ground plane z=0
    zs = lo[2] + h * np.arange(shape[2])
    F = np.maximum(F, (-zs)[None, None, :].astype(np.float32))
    verts, polys = surface_nets(F, lo, h)
    return verts, orient_polys(verts, polys, f)


# ---------------------------------------------------------------------------
# R15 segmentation
# ---------------------------------------------------------------------------

# name -> (segment start, segment end, radius). A skin point belongs to the
# part whose bone it is closest to (distance minus radius).
def r15_bones():
    b = {
        "Head": (V((0, 0.1, 24.45)), V((0, 0.2, 29.0)), 2.3),
        "UpperTorso": (V((0, 0.3, 17.35)), V((0, 0.35, 23.75)), 3.1),
        "LowerTorso": (V((0, 0.2, 13.4)), V((0, 0.2, 17.35)), 3.1),
    }
    for side in ("Left", "Right"):
        b[side + "UpperArm"] = (J[side + "Shoulder"], J[side + "Elbow"], 1.45)
        b[side + "LowerArm"] = (J[side + "Elbow"], J[side + "Wrist"], 1.0)
        b[side + "Hand"] = (J[side + "Wrist"], J[side + "Fingertip"], 1.0)
        b[side + "UpperLeg"] = (J[side + "Hip"], J[side + "Knee"], 2.0)
        b[side + "LowerLeg"] = (J[side + "Knee"], J[side + "Ankle"], 1.2)
        b[side + "Foot"] = (J[side + "Ankle"] + V((0, 0, -0.3)), J[side + "Toe"], 1.0)
    return b


def seg_dist(p, a, b):
    ab = b - a
    t = np.clip(((p - a) @ ab) / (ab @ ab), 0.0, 1.0)
    return np.linalg.norm(p - (a + t[:, None] * ab), axis=1)


def classify(points):
    bones = r15_bones()
    names = list(bones.keys())
    score = np.stack([seg_dist(points, a, b) - r for (a, b, r) in bones.values()], axis=1)
    lab = np.argmin(score, axis=1)
    # Hard rules that keep the cut lines clean.
    z = points[:, 2]
    x = points[:, 0]
    up, lo, hd = names.index("UpperTorso"), names.index("LowerTorso"), names.index("Head")
    torso = (lab == up) | (lab == lo)
    lab[torso & (z >= 17.35)] = up
    lab[torso & (z < 17.35)] = lo
    for side, s in (("Left", 1), ("Right", -1)):
        ul = names.index(side + "UpperLeg")
        # the leg starts at the groin crease: a plane tilted up towards the hip
        crease = 12.35 + 0.55 * np.clip(s * x - 0.4, 0, None)
        is_leg = (z < crease) & (s * x > 0) & (lab == lo)
        lab[is_leg] = ul
        back = (lab == ul) & (z >= crease) & (s * x > 0)
        lab[back] = lo
    return names, lab


# ---------------------------------------------------------------------------
# Blender helpers
# ---------------------------------------------------------------------------


def material(name, color, rough=0.6, sss=0.0, spec=0.5, bump=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1.0)
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = spec
    if sss > 0:
        bsdf.inputs["Subsurface Weight"].default_value = sss
        bsdf.inputs["Subsurface Radius"].default_value = (1.0, 0.35, 0.2)
        bsdf.inputs["Subsurface Scale"].default_value = 0.25
    if bump > 0:
        # Render-only skin pores/blotches (Roblox ignores node trees).
        tex = nt.nodes.new("ShaderNodeTexNoise")
        tex.inputs["Scale"].default_value = 9.0
        tex.inputs["Detail"].default_value = 8.0
        bp = nt.nodes.new("ShaderNodeBump")
        bp.inputs["Strength"].default_value = bump
        bp.inputs["Distance"].default_value = 0.05
        nt.links.new(tex.outputs["Fac"], bp.inputs["Height"])
        nt.links.new(bp.outputs["Normal"], bsdf.inputs["Normal"])
        # blotchy colour variation
        ramp = nt.nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].color = (color[0] * 0.86, color[1] * 0.78, color[2] * 0.76, 1)
        ramp.color_ramp.elements[1].color = (*color, 1)
        tex2 = nt.nodes.new("ShaderNodeTexNoise")
        tex2.inputs["Scale"].default_value = 1.2
        nt.links.new(tex2.outputs["Fac"], ramp.inputs["Fac"])
        nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    return m


def new_object(name, verts, faces, mat, col):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], [tuple(f) for f in faces])
    me.validate()
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    col.objects.link(ob)
    return ob


def finish_mesh(ob, max_tris=MAX_TRIS, field=None, smooth=True, recalc=True):
    """Triangulate, decimate under the budget, smooth normals (from the field)."""
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    if recalc:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    tris = len(me.polygons)
    if tris > max_tris:
        mod = ob.modifiers.new("Decimate", "DECIMATE")
        mod.ratio = max_tris / tris * 0.98
        mod.use_collapse_triangulate = True
        if "Decimate" in ob.vertex_groups:
            mod.vertex_group = "Decimate"
        dg = bpy.context.evaluated_depsgraph_get()
        new = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
        ob.modifiers.remove(mod)
        old = ob.data
        ob.data = new
        bpy.data.meshes.remove(old)
        new.name = ob.name
        me = new
    for p in me.polygons:
        p.use_smooth = smooth
    if field is not None:
        co = np.array([v.co[:] for v in me.vertices])
        n = field.gradient(co)
        me.normals_split_custom_set_from_vertices([tuple(x) for x in n])
    return len(me.polygons)


def set_origin(ob, point):
    """Move the object origin to `point` (world) without moving the geometry."""
    off = Vector(point) - ob.location
    ob.data.transform(Matrix.Translation(-off))
    ob.location = Vector(point)


def bbox_center(ob):
    co = np.array([v.co[:] for v in ob.data.vertices])
    return (co.min(0) + co.max(0)) / 2 + np.array(ob.location)


def split_skin(f, verts, polys, mats, col):
    """Cut the seamless skin into R15 parts (+ the mouth cavity) and cap the cuts."""
    cent = verts[polys].mean(axis=1)
    names, lab = classify(cent)
    # smooth the jagged label borders: majority vote over vertex-sharing faces
    nv = len(verts)
    for _ in range(3):
        votes = np.zeros((nv, len(names)), dtype=np.int32)
        for c in range(4):
            np.add.at(votes, (polys[:, c], lab), 1)
        face_votes = votes[polys].sum(axis=1)
        lab = np.argmax(face_votes, axis=1)
    # mouth cavity faces: those lying on the mouth cutter surface
    mouth = np.abs(f.tag_distance(cent, "mouth")) < 0.06
    mouth &= f.eval_points(cent, skip_sub=True) < -0.16
    mouth &= lab == names.index("Head")
    mouth_verts = np.unique(polys[mouth])
    parts = {}
    groups = [(n, (lab == i) & ~mouth) for i, n in enumerate(names)] + [("Mouth", mouth)]
    for name, sel in groups:
        fp = polys[sel]
        if len(fp) == 0:
            continue
        used, inv = np.unique(fp, return_inverse=True)
        fl = inv.reshape(fp.shape)
        mat = mats["Mouth"] if name == "Mouth" else mats["Skin"]
        ob = new_object(name, verts[used], fl, mat, col)
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        if name != "Mouth":
            edges = [e for e in bm.edges if e.is_boundary]
            # Seam vertices are excluded from decimation so neighbouring parts
            # keep exactly matching borders (no cracks between parts).
            seam = {v.index for e in edges for v in e.verts}
            keep = [i for i in range(len(bm.verts)) if i not in seam]
            # don't cap the Head's mouth hole: the separate Mouth object fills it
            mouth_v = np.isin(used, mouth_verts)
            edges = [e for e in edges if not all(mouth_v[v.index] for v in e.verts)]
            res = bmesh.ops.holes_fill(bm, edges=edges, sides=100000)
            # fan each cap from its centre so it stays inside the jagged rim
            bmesh.ops.poke(bm, faces=res["faces"])
        bm.to_mesh(ob.data)
        bm.free()
        if name != "Mouth":
            vg = ob.vertex_groups.new(name="Decimate")
            vg.add(keep, 1.0, "REPLACE")
        parts[name] = ob
    return parts


def build_eyes(mats, col):
    objs = []
    for side in ("Left", "Right"):
        c = HEAD[side + "Eye"]
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=20, radius=0.5)
        bmesh.ops.translate(bm, verts=bm.verts, vec=Vector(c))
        me = bpy.data.meshes.new(side + "Eye")
        bm.to_mesh(me)
        bm.free()
        me.materials.append(mats["Eyes"])
        ob = bpy.data.objects.new(side + "Eye", me)
        col.objects.link(ob)
        for p in me.polygons:
            p.use_smooth = True
        # small staring iris/pupil, looking straight ahead and a touch outward
        s = 1 if side == "Left" else -1
        look = Vector((s * 0.12, -1.0, -0.02)).normalized()
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=0.21)
        bmesh.ops.scale(bm, verts=bm.verts, vec=(1.0, 1.0, 0.3))
        rot = look.to_track_quat("Z", "Y").to_matrix().to_4x4()
        bmesh.ops.transform(bm, verts=bm.verts, matrix=Matrix.Translation(Vector(c) + look * 0.47) @ rot)
        me = bpy.data.meshes.new(side + "Iris")
        bm.to_mesh(me)
        bm.free()
        me.materials.append(mats["Iris"])
        ir = bpy.data.objects.new(side + "Iris", me)
        col.objects.link(ir)
        for p in me.polygons:
            p.use_smooth = True
        objs += [ob, ir]
    return objs


def build_teeth(mats, col):
    """Two clenched rows of big square human teeth following the grin."""
    curve = HEAD["mouth_curve"]
    normals = HEAD["mouth_normals"]
    radii = np.array(HEAD["mouth_radii"])
    seg = np.linalg.norm(np.diff(curve, axis=0), axis=1)
    arc = np.concatenate([[0], np.cumsum(seg)])
    total = arc[-1]

    def at(a):
        i = int(np.clip(np.searchsorted(arc, a) - 1, 0, len(seg) - 1))
        t = (a - arc[i]) / seg[i]
        p = curve[i] * (1 - t) + curve[i + 1] * t
        n = normals[i] * (1 - t) + normals[i + 1] * t
        r = radii[i] * (1 - t) + radii[i + 1] * t
        tan = curve[i + 1] - curve[i]
        return p, n / np.linalg.norm(n), r, tan / np.linalg.norm(tan)

    rng = np.random.default_rng(11)
    bm = bmesh.new()
    count = 18
    margin = total * 0.06
    width = (total - 2 * margin) / count
    for row in (1, -1):
        for i in range(count):
            a = margin + (i + 0.5) * width
            p, n, r, tan = at(a)
            # centre teeth are biggest; incisors a bit taller
            hgt = max(r * 0.98 - 0.02, 0.06) * rng.uniform(0.86, 1.04)
            w = width * rng.uniform(0.84, 0.94)
            depth = 0.34
            res = bmesh.ops.create_cube(bm, size=1.0)
            vs = res["verts"]
            bmesh.ops.scale(bm, verts=vs, vec=(w, depth, hgt))
            # rounded tooth: pull the front-bottom corners in a little
            for v in vs:
                if v.co.y < 0 and v.co.z * row < 0:
                    v.co.x *= 0.85
            xa = Vector((tan[0], tan[1], 0.0)).normalized()
            za = Vector((0, 0, 1))
            # columns: along the grin, backwards into the head, up
            basis = Matrix((xa, za.cross(xa).normalized(), za)).transposed()
            basis = basis @ Matrix.Rotation(rng.normal(0, 0.06), 3, "Y") @ Matrix.Rotation(rng.normal(0, 0.08), 3, "Z")
            centre = Vector(p) - Vector(n) * (0.2 + depth / 2) + Vector((0, 0, row * (hgt / 2 + 0.015)))
            bmesh.ops.transform(bm, verts=vs, matrix=Matrix.Translation(centre) @ basis.to_4x4())
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.035, segments=2, affect="EDGES")
    me = bpy.data.meshes.new("Teeth")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mats["Teeth"])
    ob = bpy.data.objects.new("Teeth", me)
    col.objects.link(ob)
    for p in me.polygons:
        p.use_smooth = True
    ob.data.validate()
    return ob


def build_hair(f, mats, col, h=0.038, seed=7):
    """Messy dark hair: a scalp cap plus ~100 tapered clumps, meshed as one SDF."""
    rng = np.random.default_rng(seed)
    head_prims = f.prims[HEAD["n_body"]:HEAD["n_add"]]
    hf = Field()
    hf.prims = list(head_prims)  # head-only field for clearance tests

    centre = V((0.0, 0.35, 27.6))

    def hairline(p):
        # z above which the scalp has hair: high at the forehead, low at the back
        y = p[:, 1]
        x = p[:, 0]
        front = 28.2 + 0.25 * np.clip(np.abs(x) - 1.2, 0, None)
        back = 25.7
        t = np.clip((y + 2.0) / 4.2, 0.0, 1.0)
        line = front + (back - front) * t
        # temples dip a little lower above the ears
        line -= 0.5 * np.exp(-((np.abs(x) - 2.2) ** 2) / 0.4) * np.exp(-((y + 0.3) ** 2) / 1.5)
        return line

    hair = Field()
    lo = centre - V((3.0, 3.2, 3.2))
    hi = centre + V((3.0, 3.2, 3.0))

    def cap(p):
        d_head = hf.eval_points(p, skip_sub=True)
        return np.maximum(d_head - 0.32, hairline(p) - p[:, 2])

    hair._add("add", 0.0, cap, lo, hi, None)

    # clump roots: fibonacci sphere over the scalp
    n = 340
    roots = []
    for i in range(n):
        zz = 1 - 2 * (i + 0.5) / n
        r = math.sqrt(1 - zz * zz)
        phi = i * math.pi * (3 - math.sqrt(5))
        d = V((r * math.cos(phi), r * math.sin(phi), zz))
        if d[2] < -0.35:
            continue
        hit = hf.probe(centre + d * 6.0, -d, max_dist=6.0)
        if hit[2] < hairline(hit[None, :])[0] + 0.1:
            continue
        roots.append(hit)
    # extra roots along the front hairline so the bangs read as a full fringe
    for x in np.linspace(-1.9, 1.9, 14):
        roots.append(hf.probe((x, -6.0, 28.95 + 0.12 * abs(x)), (0, 1, 0), max_dist=8.0))
    roots = np.array(roots)

    for root in roots:
        azim = math.atan2(root[0], -(root[1] - 0.35))  # 0 = front, +-pi = back
        a = abs(azim) / math.pi                          # 0 front .. 1 back
        side = math.exp(-((a - 0.5) ** 2) / 0.05)        # 1 at the sides
        # length: short bangs, long at the sides, shorter at the back (nape stays clear)
        if a < 0.22:
            end_z = max(28.0 + 0.25 * rng.random(), root[2] - 1.6 - rng.random() * 0.6)
        else:
            end_z = 25.0 * (1 - side) + 23.35 * side + rng.normal(0, 0.35)
            if a > 0.8:
                end_z = max(end_z, 25.15 + rng.random() * 0.3)
        nrm = hf.gradient(root[None, :])[0]
        p = root + nrm * 0.15
        pts = [p.copy()]
        wob = rng.normal(0, 1, 3)
        step = 0.42
        for k in range(40):
            nrm = hf.gradient(p[None, :])[0]
            down = V((0, 0, -1.0))
            # follow the head then hang down; messy lateral wander
            dirv = down * 0.85 + nrm * 0.35 + rng.normal(0, 0.22, 3) + wob * 0.08
            if a < 0.22:
                dirv = dirv + V((0, -0.3, 0.05))
            dirv /= np.linalg.norm(dirv)
            p = p + dirv * step
            d = hf.eval_points(p[None, :], skip_sub=True)[0]
            clear = 0.18 + 0.1 * rng.random()
            if d < clear:
                p = p + hf.gradient(p[None, :])[0] * (clear - d)
            pts.append(p.copy())
            if p[2] <= end_z:
                break
        if len(pts) < 2:
            continue
        m = len(pts)
        r0 = 0.3 + rng.random() * 0.14
        radii = [r0 * (1 - 0.9 * (j / (m - 1)) ** 1.15) for j in range(m)]
        hair.chain(pts, radii, k=0.12)

    grid_lo = centre - V((4.6, 4.6, 5.4))
    shape = tuple(int(x) for x in np.ceil(V((9.2, 9.2, 8.8)) / h) + 1)
    F = hair.eval_grid(grid_lo, shape, h)
    verts, polys = surface_nets(F, grid_lo, h)
    polys = orient_polys(verts, polys, hair)
    ob = new_object("Hair", verts, polys, mats["Hair"], col)
    tris = finish_mesh(ob, field=hair, recalc=False)
    return ob, tris


def build_nape(f, mats, col):
    hit = f.probe((0, 6.0, 23.55), (0, -1, 0), max_dist=8.0)
    c = Vector(hit) + Vector((0, -0.22, 0.0))
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=16, radius=1.0)
    bmesh.ops.scale(bm, verts=bm.verts, vec=(1.25, 0.42, 0.9))
    bmesh.ops.translate(bm, verts=bm.verts, vec=c)
    me = bpy.data.meshes.new("Nape")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mats["Nape"])
    ob = bpy.data.objects.new("Nape", me)
    col.objects.link(ob)
    for p in me.polygons:
        p.use_smooth = True
    return ob


# ---------------------------------------------------------------------------
# Scene: materials, review cameras, lights
# ---------------------------------------------------------------------------

SKIN_RGB = (0.70, 0.40, 0.31)


def make_materials():
    return {
        "Skin": material("Skin", SKIN_RGB, rough=0.55, sss=0.12, bump=0.25),
        "Nape": material("Skin_Nape", (0.66, 0.35, 0.27), rough=0.5, sss=0.12, bump=0.25),
        "Teeth": material("Teeth", (0.70, 0.64, 0.48), rough=0.4),
        "Eyes": material("Eyes", (0.74, 0.69, 0.60), rough=0.2, spec=0.6),
        "Iris": material("Eyes_Iris", (0.05, 0.035, 0.03), rough=0.1, spec=0.8),
        "Hair": material("Hair", (0.018, 0.012, 0.01), rough=0.7, spec=0.25, bump=0.6),
        "Mouth": material("Mouth", (0.16, 0.025, 0.025), rough=0.4),
    }


def setup_review(col):
    scn = bpy.context.scene
    scn.render.engine = "CYCLES"
    scn.cycles.device = "CPU"
    scn.cycles.samples = SAMPLES
    scn.cycles.use_denoising = True
    scn.render.resolution_x = 1024
    scn.render.resolution_y = 1280
    scn.render.film_transparent = False
    try:
        scn.view_settings.view_transform = "AgX"
    except TypeError:
        pass
    world = bpy.data.worlds.new("Studio_Grey")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.32, 0.32, 0.33, 1)
    bg.inputs["Strength"].default_value = 0.6
    scn.world = world

    floor_mat = material("Studio_Floor", (0.30, 0.30, 0.31), rough=0.9)
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=200)
    me = bpy.data.meshes.new("Studio_Floor")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(floor_mat)
    floor = bpy.data.objects.new("Studio_Floor", me)
    col.objects.link(floor)

    def light(name, kind, loc, energy, size=10.0, color=(1, 1, 1)):
        L = bpy.data.lights.new(name, kind)
        L.energy = energy
        L.color = color
        if kind == "AREA":
            L.size = size
        ob = bpy.data.objects.new(name, L)
        ob.location = loc
        ob.rotation_euler = (Vector((0, 0, 16)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        col.objects.link(ob)
        return ob

    light("Key", "AREA", (-28, -38, 42), 50000, size=18, color=(1.0, 0.96, 0.9))
    light("Fill", "AREA", (40, -26, 20), 14000, size=24, color=(0.9, 0.95, 1.0))
    light("Rim", "AREA", (10, 45, 38), 38000, size=16)
    light("BackKey", "AREA", (-30, 40, 30), 16000, size=18)

    cams = {}

    def cam(name, loc, target, lens):
        c = bpy.data.objects.new(name, bpy.data.cameras.new(name))
        c.location = loc
        c.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        c.data.lens = lens
        c.data.clip_end = 1000
        col.objects.link(c)
        cams[name] = c

    cam("Cam_Front", (0, -95, 16.5), (0, 0, 15.2), 60)
    cam("Cam_ThreeQuarter", (58, -72, 24), (0, 0, 15.5), 60)
    cam("Cam_Back", (-22, 92, 27), (0, 0, 17.5), 60)
    cam("Cam_Face", (6, -22, 28.5), (0, -1.2, 26.6), 70)
    return cams


def render_reviews(cams):
    os.makedirs(REVIEW_DIR, exist_ok=True)
    scn = bpy.context.scene
    shots = [("Cam_Front", "front"), ("Cam_ThreeQuarter", "three_quarter"),
             ("Cam_Back", "back"), ("Cam_Face", "face")]
    out = []
    for cam_name, tag in shots:
        scn.camera = cams[cam_name]
        if tag == "face":
            scn.render.resolution_x, scn.render.resolution_y = 1280, 1024
        else:
            scn.render.resolution_x, scn.render.resolution_y = 1024, 1280
        scn.render.filepath = os.path.join(REVIEW_DIR, "titan_pure_v2_%s.png" % tag)
        bpy.ops.render.render(write_still=True)
        out.append(scn.render.filepath)
    return out


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------


def clear_scene():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for coll in list(bpy.data.collections):
        bpy.data.collections.remove(coll)
    for block in (bpy.data.meshes, bpy.data.materials, bpy.data.lights, bpy.data.cameras):
        for item in list(block):
            if item.users == 0:
                block.remove(item)


def main():
    clear_scene()
    scn = bpy.context.scene
    scn.unit_settings.system = "METRIC"
    scn.unit_settings.scale_length = 1.0
    titan_col = bpy.data.collections.new("AOT_Titan_Pure_v2")
    review_col = bpy.data.collections.new("Review_Studio")
    scn.collection.children.link(titan_col)
    scn.collection.children.link(review_col)

    mats = make_materials()
    f = build_field()
    verts, polys = mesh_from_field(f, VOXEL)
    print("skin: %d verts, %d quads" % (len(verts), len(polys)))
    parts = split_skin(f, verts, polys, mats, titan_col)
    report = {}
    for name, ob in parts.items():
        report[name] = finish_mesh(ob, field=f, recalc=False)
    for ob in build_eyes(mats, titan_col):
        report[ob.name] = finish_mesh(ob)
    teeth = build_teeth(mats, titan_col)
    report["Teeth"] = finish_mesh(teeth)
    hair, report["Hair"] = build_hair(f, mats, titan_col)
    nape = build_nape(f, mats, titan_col)
    report["Nape"] = finish_mesh(nape)

    # Each part's origin sits at its own bounding-box centre (as Roblox expects).
    for ob in titan_col.objects:
        set_origin(ob, bbox_center(ob))
        ob["aot_part"] = ob.name

    # Reference empties at the R15 joint positions (kept in the .blend only).
    joints_col = bpy.data.collections.new("R15_Joint_Reference")
    scn.collection.children.link(joints_col)
    for jn in ("Neck", "Waist", "Root") + tuple(s + j for s in ("Left", "Right") for j in
                                              ("Shoulder", "Elbow", "Wrist", "Hip", "Knee", "Ankle")):
        key = {"Neck": "neck", "Waist": "waist", "Root": "root"}.get(jn, jn)
        e = bpy.data.objects.new(jn + "RigAttachment", None)
        e.empty_display_type = "SPHERE"
        e.empty_display_size = 0.4
        e.location = Vector(J[key])
        joints_col.objects.link(e)

    if DEBUG_PARTS:
        rng = np.random.default_rng(3)
        for name, ob in parts.items():
            m = material("dbg_" + name, tuple(rng.random(3) * 0.8 + 0.1), rough=0.6)
            ob.data.materials[0] = m

    total = sum(report.values())
    print("triangles per part:")
    for k in sorted(report):
        print("  %-16s %6d" % (k, report[k]))
    print("  %-16s %6d" % ("TOTAL", total))

    cams = setup_review(review_col)
    if DO_RENDER:
        for p in render_reviews(cams):
            print("rendered", p)
    if DO_EXPORT:
        os.makedirs(EXPORT_DIR, exist_ok=True)
        os.makedirs(SOURCE_DIR, exist_ok=True)
        bpy.ops.object.select_all(action="DESELECT")
        for ob in titan_col.objects:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = titan_col.objects[0]
        fbx = os.path.join(EXPORT_DIR, "AOT_Titan_Pure_v2.fbx")
        bpy.ops.export_scene.fbx(
            filepath=fbx,
            use_selection=True,
            object_types={"MESH"},
            axis_forward="-Z",
            axis_up="Y",
            apply_unit_scale=True,
            apply_scale_options="FBX_SCALE_UNITS",
            use_mesh_modifiers=True,
            mesh_smooth_type="OFF",
            add_leaf_bones=False,
            bake_anim=False,
            path_mode="AUTO",
        )
        print("exported", fbx)
        blend = os.path.join(SOURCE_DIR, "AOT_Titan_Pure_v2.blend")
        bpy.ops.wm.save_as_mainfile(filepath=blend, check_existing=False)
        print("saved", blend)
    return report


if __name__ == "__main__":
    main()
