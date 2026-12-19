"""Build the three blocky R6-style titans.

Outputs (under --out, default assets/titans):
  Titan_<Style>.glb                     meshes + embedded 1024x1024 textures, Y-up, metres
  textures/Titan_<Style>_<Part>.png     the same textures as loose PNGs
  titan_stats.json                      triangle counts and sizes
and roblox/ReplicatedStorage/TitanArt.lua, the data module the game uses to draw
the same faces, muscles and hair with Roblox parts and SurfaceGuis.

Run:  python3 tools/titan_models/build_titans.py
Needs numpy, Pillow and pygltflib.
"""

import argparse
import io
import json
import math
import os
import random
import sys
import zlib

import numpy as np
from PIL import Image, ImageDraw
import pygltflib as G

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import titan_spec as S  # noqa: E402

TEX = 1024
SS = 2  # supersampling for anti-aliased painting
# texture atlas cells (x0, y0, x1, y1) in pixels
CELLS = {
    "Front": (0, 0, 512, 768),
    "Back": (512, 0, 1024, 768),
    "Right": (0, 768, 256, 1024),
    "Left": (256, 768, 512, 1024),
    "Top": (512, 768, 768, 1024),
    "Bottom": (768, 768, 1024, 1024),
}
# face frames: normal, u axis (viewer right), v axis (viewer down)
FRAMES = {
    "Front": ((0, 0, -1), (-1, 0, 0), (0, -1, 0)),
    "Back": ((0, 0, 1), (1, 0, 0), (0, -1, 0)),
    "Right": ((1, 0, 0), (0, 0, -1), (0, -1, 0)),
    "Left": ((-1, 0, 0), (0, 0, 1), (0, -1, 0)),
    "Top": ((0, 1, 0), (1, 0, 0), (0, 0, 1)),
    "Bottom": ((0, -1, 0), (1, 0, 0), (0, 0, -1)),
}


# ---------------------------------------------------------------------------
# Geometry
# ---------------------------------------------------------------------------

def axis_fracs(length, r, interior):
    d = [0.0, 0.3 * r, 0.65 * r, r]
    inner = [r + (length - 2 * r) * k / interior for k in range(1, interior)]
    vals = d + inner + [length - x for x in reversed(d)]
    return [v / length for v in vals]


def rounded_box(size, r, uv_rect_for_face, interior=4):
    """Rounded box centred on the origin. Returns (pos, nrm, uv, idx) arrays."""
    ext = np.array(size, dtype=np.float64) / 2
    inner = ext - r
    P, N, UV, I = [], [], [], []
    for face in S.FACES:
        n, u, v = (np.array(a, dtype=np.float64) for a in FRAMES[face])
        w = abs(np.dot(u, size))
        h = abs(np.dot(v, size))
        hn = abs(np.dot(n, ext))
        su = axis_fracs(w, r, interior)
        sv = axis_fracs(h, r, interior)
        x0, y0, x1, y1 = uv_rect_for_face(face)
        base = len(P)
        for t in sv:
            for s in su:
                p = n * hn + (s - 0.5) * w * u + (t - 0.5) * h * v
                q = np.clip(p, -inner, inner)
                d = p - q
                dl = np.linalg.norm(d)
                nn = d / dl if dl > 1e-9 else n
                P.append(q + nn * r)
                N.append(nn)
                UV.append((x0 + s * (x1 - x0), y0 + t * (y1 - y0)))
        cols = len(su)
        for j in range(len(sv) - 1):
            for i in range(cols - 1):
                a = base + j * cols + i
                b = a + 1
                c = a + cols
                d2 = c + 1
                I += [a, c, b, b, c, d2]  # counter-clockwise from outside
    return np.array(P), np.array(N), np.array(UV), np.array(I, dtype=np.uint32)


def atlas_uv(face, inset=3):
    x0, y0, x1, y1 = CELLS[face]
    return ((x0 + inset) / TEX, (y0 + inset) / TEX, (x1 - inset) / TEX, (y1 - inset) / TEX)


def qbez(p0, p1, p2, t):
    p0, p1, p2 = (np.array(p) for p in (p0, p1, p2))
    return (1 - t) ** 2 * p0 + 2 * (1 - t) * t * p1 + t * t * p2


def qbez_d(p0, p1, p2, t):
    p0, p1, p2 = (np.array(p) for p in (p0, p1, p2))
    return 2 * (1 - t) * (p1 - p0) + 2 * t * (p2 - p1)


def hair_mesh(style):
    rnd = random.Random(42)
    cap = S.hair_cap(style)
    P, N, UV, I = [], [], [], []
    if cap:
        size, centre, r = cap
        p, n, uv, idx = rounded_box(size, r, lambda f: (0.52, 0.02, 0.98, 0.98), interior=3)
        p = p + np.array(centre)
        P += list(p)
        N += list(n)
        UV += list(uv)
        I += list(idx)
    segs = 4
    for clump in S.hair_clumps(style):
        root, ctrl, tip, w = (np.array(clump["root"]), np.array(clump["ctrl"]),
                              np.array(clump["tip"]), clump["w"])
        t_mid = qbez_d(root, ctrl, tip, 0.0)
        out0 = root - np.array([0, -0.1, 0])
        side0 = np.cross(t_mid, out0)
        side0 /= np.linalg.norm(side0) + 1e-9
        for k in range(4):
            off = (k - 1.5) / 1.5 * w * 0.38
            jit = np.array([rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)]) * w * 0.25
            r0 = root + side0 * off
            c0 = ctrl + side0 * off * 1.1
            t0 = tip + side0 * off * 1.3 + jit
            sw = w * rnd.uniform(0.45, 0.6)
            u0 = rnd.uniform(0.02, 0.40)
            base = len(P)
            for i in range(segs + 1):
                t = i / segs
                p = qbez(r0, c0, t0, t)
                tg = qbez_d(r0, c0, t0, t)
                tg /= np.linalg.norm(tg) + 1e-9
                out = p - np.array([0, -0.1, 0])
                side = np.cross(tg, out)
                side /= np.linalg.norm(side) + 1e-9
                nrm = np.cross(side, tg)
                if np.dot(nrm, out) < 0:
                    nrm = -nrm
                width = sw * (1 - t) ** 0.85 + 0.004
                for sgn, uu in ((-1, u0), (1, u0 + 0.08)):
                    P.append(p + side * sgn * width / 2)
                    N.append(nrm)
                    UV.append((uu, 0.02 + 0.96 * t))
            for i in range(segs):
                a = base + 2 * i
                I += [a, a + 2, a + 1, a + 1, a + 2, a + 3]
    return np.array(P), np.array(N), np.array(UV), np.array(I, dtype=np.uint32)


# ---------------------------------------------------------------------------
# Painting
# ---------------------------------------------------------------------------

def taper_w(shape, t):
    a, b, c = shape["taper"]
    m = a + (b - a) * (t / 0.5) if t < 0.5 else b + (c - b) * ((t - 0.5) / 0.5)
    return shape["w"] * m


def stroke_polygon(shape, pts=None):
    pts = np.array(pts if pts is not None else shape["pts"], dtype=np.float64)
    n = len(pts)
    left, right = [], []
    for i in range(n):
        a = pts[max(0, i - 1)]
        b = pts[min(n - 1, i + 1)]
        d = b - a
        d /= np.linalg.norm(d) + 1e-12
        nrm = np.array([-d[1], d[0]])
        w = taper_w(shape, i / (n - 1)) / 2
        left.append(pts[i] + nrm * w)
        right.append(pts[i] - nrm * w)
    return left + right[::-1]


def ellipse_polygon(c, r, a_deg, n=48):
    a = math.radians(a_deg)
    ca, sa = math.cos(a), math.sin(a)
    out = []
    for i in range(n):
        t = i / n * math.tau
        x, y = math.cos(t) * r[0], math.sin(t) * r[1]
        out.append((c[0] + x * ca - y * sa, c[1] + x * sa + y * ca))
    return out


def rect_polygon(c, s, a_deg, rnd):
    w, h = s
    rr = min(w, h) * rnd
    pts = []
    corners = [(w / 2 - rr, h / 2 - rr, 0), (-w / 2 + rr, h / 2 - rr, 90),
               (-w / 2 + rr, -h / 2 + rr, 180), (w / 2 - rr, -h / 2 + rr, 270)]
    for cx, cy, start in corners:
        steps = 6 if rr > 0 else 1
        for k in range(steps):
            t = math.radians(start + 90 * k / max(1, steps - 1))
            pts.append((cx + math.cos(t) * rr, cy + math.sin(t) * rr))
    a = math.radians(a_deg)
    ca, sa = math.cos(a), math.sin(a)
    return [(c[0] + x * ca - y * sa, c[1] + x * sa + y * ca) for x, y in pts]


def shape_polys(shape):
    k = shape["kind"]
    if k == "stroke":
        polys = [stroke_polygon(shape)]
        for end, t in ((shape["pts"][0], 0.0), (shape["pts"][-1], 1.0)):
            rr = taper_w(shape, t) / 2
            polys.append(ellipse_polygon(end, (rr, rr), 0, 16))
        return polys
    if k == "ellipse":
        return [ellipse_polygon(shape["c"], shape["r"], shape["a"])]
    return [rect_polygon(shape["c"], shape["s"], shape["a"], shape["round"])]


def base_skin(cw, ch, fw, fh, skin, face, rng):
    ys, xs = np.mgrid[0:ch, 0:cw].astype(np.float32)
    fx = xs / cw * fw
    fy = ys / ch * fh
    col = np.array(skin, dtype=np.float32)
    grad = 1.05 - 0.10 * (fy / fh) if face not in ("Top", "Bottom") else np.ones_like(fy)
    d = np.minimum.reduce([fx, fw - fx, fy, fh - fy])
    edge = 1.0 - 0.24 * np.clip(1.0 - d / 0.16, 0, 1) ** 2
    if face == "Bottom":
        edge *= 0.86
    noise = rng.normal(1.0, 0.012, size=(ch // 8 + 1, cw // 8 + 1)).astype(np.float32)
    noise = np.array(Image.fromarray(noise).resize((cw, ch), Image.BILINEAR))
    img = col[None, None, :] * (grad * edge * noise)[..., None]
    return np.clip(img, 0, 255)


def paint_face(shapes, fw, fh, skin, face, rng):
    x0, y0, x1, y1 = CELLS[face]
    cw, ch = (x1 - x0) * SS, (y1 - y0) * SS
    canvas = base_skin(cw, ch, fw, fh, skin, face, rng)
    img = Image.fromarray(canvas.astype(np.uint8), "RGB")
    sx, sy = cw / fw, ch / fh
    for shape in shapes:
        polys = [[(x * sx, y * sy) for x, y in poly] for poly in shape_polys(shape)]
        xs = [p[0] for poly in polys for p in poly]
        ys = [p[1] for poly in polys for p in poly]
        bx0, by0 = max(0, int(min(xs)) - 2), max(0, int(min(ys)) - 2)
        bx1, by1 = min(cw, int(max(xs)) + 3), min(ch, int(max(ys)) + 3)
        if bx1 <= bx0 or by1 <= by0:
            continue
        mask = Image.new("L", (bx1 - bx0, by1 - by0), 0)
        md = ImageDraw.Draw(mask)
        for poly in polys:
            md.polygon([(x - bx0, y - by0) for x, y in poly], fill=int(255 * shape["alpha"]))
        img.paste(tuple(shape["col"]), (bx0, by0, bx1, by1), mask)
    return img.resize((x1 - x0, y1 - y0), Image.LANCZOS)


def paint_part(style, part, art):
    rng = np.random.default_rng(zlib.crc32(f"{style}/{part}".encode()))
    skin = S.STYLES[style]["skin"]
    tex = Image.new("RGB", (TEX, TEX), tuple(skin))
    for face in S.FACES:
        fw, fh = S.face_dims(part, face)
        cell = paint_face(art[part][face], fw, fh, skin, face, rng)
        tex.paste(cell, CELLS[face][:2])
    return tex


def paint_hair(style):
    hc = np.array(S.STYLES[style]["hair"], dtype=np.float32)
    rng = np.random.default_rng(5)
    h, w = TEX, TEX
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    streak = rng.normal(1.0, 0.18, size=w).astype(np.float32)
    streak = np.convolve(streak, np.ones(5) / 5, mode="same")
    shade_v = 1.25 - 0.55 * (ys / h)                  # lighter at the roots
    band = 1 + 0.35 * np.exp(-((ys / h - 0.22) / 0.06) ** 2)  # anime highlight band
    img = hc[None, None, :] * (streak[None, :] * shade_v * band)[..., None]
    img = np.clip(img + 6, 0, 255).astype(np.uint8)
    return Image.fromarray(img, "RGB")


# ---------------------------------------------------------------------------
# glTF
# ---------------------------------------------------------------------------

class GlbBuilder:
    def __init__(self):
        self.g = G.GLTF2(asset=G.Asset(generator="AoT titan builder", version="2.0"))
        self.g.scene = 0
        self.g.scenes = [G.Scene(nodes=[])]
        self.g.samplers = [G.Sampler(magFilter=G.LINEAR, minFilter=G.LINEAR_MIPMAP_LINEAR)]
        self.blob = bytearray()

    def _view(self, data, target=None):
        while len(self.blob) % 4:
            self.blob.append(0)
        off = len(self.blob)
        self.blob += data
        self.g.bufferViews.append(G.BufferView(buffer=0, byteOffset=off, byteLength=len(data), target=target))
        return len(self.g.bufferViews) - 1

    def _acc(self, arr, ctype, typ, target, minmax=False):
        v = self._view(arr.tobytes(), target)
        acc = G.Accessor(bufferView=v, componentType=ctype, count=len(arr), type=typ)
        if minmax:
            acc.min = arr.min(axis=0).tolist()
            acc.max = arr.max(axis=0).tolist()
        self.g.accessors.append(acc)
        return len(self.g.accessors) - 1

    def material(self, name, image, double=False, rough=0.82):
        buf = io.BytesIO()
        image.save(buf, "PNG", optimize=True)
        v = self._view(buf.getvalue())
        self.g.images.append(G.Image(bufferView=v, mimeType="image/png", name=name))
        self.g.textures.append(G.Texture(source=len(self.g.images) - 1, sampler=0))
        self.g.materials.append(G.Material(
            name=name, doubleSided=double,
            pbrMetallicRoughness=G.PbrMetallicRoughness(
                baseColorTexture=G.TextureInfo(index=len(self.g.textures) - 1),
                metallicFactor=0.0, roughnessFactor=rough)))
        return len(self.g.materials) - 1

    def mesh_node(self, name, pos, nrm, uv, idx, mat, translation):
        pa = self._acc(pos.astype(np.float32), G.FLOAT, G.VEC3, G.ARRAY_BUFFER, True)
        na = self._acc(nrm.astype(np.float32), G.FLOAT, G.VEC3, G.ARRAY_BUFFER)
        ua = self._acc(uv.astype(np.float32), G.FLOAT, G.VEC2, G.ARRAY_BUFFER)
        ia = self._acc(idx.astype(np.uint32), G.UNSIGNED_INT, G.SCALAR, G.ELEMENT_ARRAY_BUFFER)
        self.g.meshes.append(G.Mesh(name=name, primitives=[G.Primitive(
            attributes=G.Attributes(POSITION=pa, NORMAL=na, TEXCOORD_0=ua), indices=ia, material=mat)]))
        self.g.nodes.append(G.Node(name=name, mesh=len(self.g.meshes) - 1, translation=list(map(float, translation))))
        return len(self.g.nodes) - 1

    def save(self, path, root_name, children):
        self.g.nodes.append(G.Node(name=root_name, children=children))
        self.g.scenes[0].nodes = [len(self.g.nodes) - 1]
        self.g.buffers = [G.Buffer(byteLength=len(self.blob))]
        self.g.set_binary_blob(bytes(self.blob))
        self.g.save_binary(path)


def to_gltf(v):
    """Roblox axes (front -Z) -> glTF axes (front +Z): rotate 180 deg about Y."""
    v = np.array(v, dtype=np.float64)
    out = v.copy()
    out[..., 0] = -v[..., 0]
    out[..., 2] = -v[..., 2]
    return out


# ---------------------------------------------------------------------------
# Lua export
# ---------------------------------------------------------------------------

def lua_num(x):
    s = f"{x:.4f}".rstrip("0").rstrip(".")
    return s if s not in ("-0", "") else "0"


def lua_col(c):
    return "{" + ",".join(str(int(v)) for v in c) + "}"


def lua_vec(v):
    return "{" + ",".join(lua_num(x) for x in v) + "}"


def resample(pts, n):
    pts = np.array(pts)
    seg = np.linalg.norm(np.diff(pts, axis=0), axis=1)
    cum = np.concatenate([[0], np.cumsum(seg)])
    out = []
    for i in range(n):
        d = cum[-1] * i / (n - 1)
        k = min(len(seg) - 1, np.searchsorted(cum, d, side="right") - 1)
        f = (d - cum[k]) / (seg[k] + 1e-12)
        out.append(pts[k] + (pts[k + 1] - pts[k]) * f)
    return out


def lua_shape(s):
    a = lua_num(s["alpha"])
    if s["kind"] == "stroke":
        n = 6 if len(s["pts"]) > 2 else 2
        pts = resample(s["pts"], n)
        flat = ",".join(lua_num(v) for p in pts for v in p)
        ws = ",".join(lua_num(taper_w(s, (i + 0.5) / (n - 1))) for i in range(n - 1))
        return f'{{k="s",c={lua_col(s["col"])},a={a},p={{{flat}}},w={{{ws}}}}}'
    if s["kind"] == "ellipse":
        g = ",g=true" if s.get("glow") else ""
        return (f'{{k="e",c={lua_col(s["col"])},a={a},x={lua_num(s["c"][0])},y={lua_num(s["c"][1])},'
                f'w={lua_num(s["r"][0] * 2)},h={lua_num(s["r"][1] * 2)},r={lua_num(s["a"])}{g}}}')
    return (f'{{k="r",c={lua_col(s["col"])},a={a},x={lua_num(s["c"][0])},y={lua_num(s["c"][1])},'
            f'w={lua_num(s["s"][0])},h={lua_num(s["s"][1])},r={lua_num(s["a"])},rd={lua_num(s["round"])}}}')


def write_lua(path, arts, heights_u):
    L = []
    L.append("-- TitanArt (ModuleScript, ReplicatedStorage)")
    L.append("-- GENERATED by tools/titan_models/build_titans.py. Do not edit by hand; edit titan_spec.py and rebuild.")
    L.append("-- Body layout, per-face surface art and hair for the three blocky titans. TitanSpawner draws")
    L.append("-- this with Parts + SurfaceGuis, so the in-game titans match the .glb models exactly.")
    L.append("-- Units are body units: a titan is " + lua_num(S.BODY_HEIGHT_U) + " units tall (feet to top of head).")
    L.append("-- Shapes: k=\"s\" stroke (p = x,y pairs, w = width per segment), \"e\" ellipse, \"r\" rect (rd = corner).")
    L.append("-- Face coordinates are face units from the top-left corner, seen from outside the face.")
    L.append("local TitanArt = {}")
    L.append(f"TitanArt.BodyHeight = {lua_num(S.BODY_HEIGHT_U)}")
    L.append("TitanArt.Parts = {")
    for name in S.PART_ORDER:
        size, centre, r = S.PARTS[name]
        L.append(f"\t{name} = {{ Size = {lua_vec(size)}, Center = {lua_vec(centre)} }},")
    L.append("}")
    L.append("TitanArt.Styles = {")
    for style, art in arts.items():
        st = S.STYLES[style]
        L.append(f"\t{style} = {{")
        L.append(f'\t\tDisplayName = "{st["display"]}",')
        L.append(f"\t\tHeightMeters = {lua_num(st['height_m'])},")
        L.append(f"\t\tHeightUnits = {lua_num(heights_u[style])}, -- feet to top of hair")
        L.append(f"\t\tSkin = {lua_col(st['skin'])},")
        L.append(f"\t\tLine = {lua_col(st['line'])},")
        if st["hair"]:
            L.append(f"\t\tHair = {lua_col(st['hair'])},")
            size, centre, r = S.hair_cap(style)
            L.append(f"\t\tHairCap = {{ Size = {lua_vec(size)}, Center = {lua_vec(centre)} }},")
            L.append("\t\tHairClumps = {")
            for c in S.hair_clumps(style):
                L.append(f"\t\t\t{{ {lua_vec(c['root'])}, {lua_vec(c['ctrl'])}, {lua_vec(c['tip'])}, {lua_num(c['w'])} }},")
            L.append("\t\t},")
        L.append("\t\tFaces = {")
        for part in S.PART_ORDER:
            L.append(f"\t\t\t{part} = {{")
            for face in S.FACES:
                shapes = art[part][face]
                if not shapes:
                    continue
                L.append(f"\t\t\t\t{face} = {{")
                for s in shapes:
                    L.append("\t\t\t\t\t" + lua_shape(s) + ",")
                L.append("\t\t\t\t},")
            L.append("\t\t\t},")
        L.append("\t\t},")
        L.append("\t},")
    L.append("}")
    L.append("return TitanArt")
    with open(path, "w") as f:
        f.write("\n".join(L) + "\n")


# ---------------------------------------------------------------------------

def build(out_dir, lua_path):
    os.makedirs(os.path.join(out_dir, "textures"), exist_ok=True)
    stats = {}
    arts = {}
    heights_u = {}
    for style, st in S.STYLES.items():
        art = S.all_art(style)
        arts[style] = art
        hair = hair_mesh(style) if st["hair"] else None
        top_u = S.BODY_HEIGHT_U
        if hair is not None:
            top_u = max(top_u, S.PARTS["Head"][1][1] + float(hair[0][:, 1].max()))
        heights_u[style] = top_u
        scale = st["height_m"] / top_u  # metres per unit; height includes the hair
        glb = GlbBuilder()
        children = []
        part_stats = {}
        for part in S.PART_ORDER:
            size, centre, r = S.PARTS[part]
            tex = paint_part(style, part, art)
            tex.save(os.path.join(out_dir, "textures", f"Titan_{style}_{part}.png"), optimize=True)
            pos, nrm, uv, idx = rounded_box(size, r, atlas_uv)
            mat = glb.material(f"{style}_{part}", tex)
            children.append(glb.mesh_node(part, to_gltf(pos) * scale, to_gltf(nrm), uv, idx, mat,
                                          to_gltf(centre) * scale))
            part_stats[part] = len(idx) // 3
        if st["hair"]:
            pos, nrm, uv, idx = hair
            tex = paint_hair(style)
            tex.save(os.path.join(out_dir, "textures", f"Titan_{style}_Hair.png"), optimize=True)
            mat = glb.material(f"{style}_Hair", tex, double=True, rough=0.7)
            head_c = S.PARTS["Head"][1]
            children.append(glb.mesh_node("Hair", to_gltf(pos) * scale, to_gltf(nrm), uv, idx, mat,
                                          to_gltf(head_c) * scale))
            part_stats["Hair"] = len(idx) // 3
        path = os.path.join(out_dir, f"Titan_{style}.glb")
        glb.save(path, f"Titan_{style}", children)
        stats[style] = {
            "file": os.path.basename(path),
            "height_m": st["height_m"],
            "triangles_total": sum(part_stats.values()),
            "triangles_per_part": part_stats,
            "max_tris_part": max(part_stats.values()),
            "textures": len(part_stats),
            "bytes": os.path.getsize(path),
        }
        print(f"{style}: {stats[style]['triangles_total']} tris, max/part {stats[style]['max_tris_part']}, "
              f"{stats[style]['bytes'] / 1e6:.1f} MB")
        assert stats[style]["max_tris_part"] < 2500, "part over the 2,500 triangle budget"
    with open(os.path.join(out_dir, "titan_stats.json"), "w") as f:
        json.dump(stats, f, indent=2)
    write_lua(lua_path, arts, heights_u)
    print("wrote", lua_path)


if __name__ == "__main__":
    here = os.path.dirname(os.path.abspath(__file__))
    repo = os.path.abspath(os.path.join(here, "..", ".."))
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=os.path.join(repo, "assets", "titans"))
    ap.add_argument("--lua", default=os.path.join(repo, "roblox", "ReplicatedStorage", "TitanArt.lua"))
    ap.add_argument("--lua-only", action="store_true",
                    help="only regenerate TitanArt.lua (the Blender script makes the models)")
    a = ap.parse_args()
    if a.lua_only:
        heights = {}
        for style, st in S.STYLES.items():
            top = S.BODY_HEIGHT_U
            if st["hair"]:
                top = max(top, S.PARTS["Head"][1][1] + float(hair_mesh(style)[0][:, 1].max()))
            heights[style] = top
        write_lua(a.lua, {s: S.all_art(s) for s in S.STYLES}, heights)
    else:
        build(a.out, a.lua)
