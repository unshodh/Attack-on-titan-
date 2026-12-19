"""Build, bake, render and export the three blocky R6 titans in Blender.

    Titan Standard  - warm tan, bald, fierce glare and grimace      10.2 m
    Titan Grinning  - pale tan, messy dark hair, manic smile         10.6 m
    Titan Abnormal  - bronze-red, wild shaggy hair, glowing eyes     11.0 m

Runs with Blender 4.2+ / 5.x, either inside Blender's Scripting tab or headless:

    blender -b -P blender/titans/titan_r6_anime_build.py -- --out assets/titans/blender
    python  blender/titans/titan_r6_anime_build.py --out ...      (with the `bpy` pip module)

For each titan it:
  1. builds the six R6 parts as beveled blocks (1,200 tris each) with UVs,
  2. builds the hair as tapered 3D clumps on a hair cap (under 2,500 tris),
  3. paints 1024x1024 colour textures, a normal map that carves the muscle and
     face lines into the surface, and an emission map for glowing eyes,
  4. bakes ambient occlusion with Cycles and multiplies it into the colour,
  5. sets up skin (subsurface), hair and eye materials, studio lights and cameras,
  6. renders front / 3/4 / face views, and
  7. saves Titan_<Style>.blend and exports Titan_<Style>.glb and .fbx.

The art (faces, muscle lines, hair layout, colours) comes from
tools/titan_models/titan_spec.py, the same data the game's TitanArt module
uses, so the Blender models and the in-game titans match.
"""

import argparse
import math
import os
import sys

import bpy
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools", "titan_models"))
import titan_spec as S  # noqa: E402
import build_titans as BT  # noqa: E402

TRI_BUDGET = 2500


# ---------------------------------------------------------------------------
# Coordinates: titan_spec uses Roblox axes (Y up, front -Z). Blender is Z up
# with the front view looking at -Y. (x, y, z) -> (-x, z, y) keeps handedness.
# ---------------------------------------------------------------------------

def rbx_to_blender(a):
    a = np.asarray(a, dtype=np.float64)
    out = np.empty_like(a)
    out[..., 0] = -a[..., 0]
    out[..., 1] = a[..., 2]
    out[..., 2] = a[..., 1]
    return out


# ---------------------------------------------------------------------------
# Hair as 3D tubes
# ---------------------------------------------------------------------------

def hair_tubes(style, rings=6, sides=4):
    """Hair cap + one tapered, flattened tube per clump, in head-local units."""
    return hair_tubes_from(S.hair_cap(style), S.hair_clumps(style), rings=7, sides=6, flat=0.32, taper_pow=0.6)


def hair_tubes_from(cap, clumps, rings=6, sides=4, flat=0.24, taper_pow=0.9):
    P, N, UV, I = [], [], [], []
    size, centre, r = cap
    p, n, uv, idx = BT.rounded_box(size, r, lambda f: (0.52, 0.02, 0.98, 0.98), interior=1)
    P += list(p + np.array(centre))
    N += list(n)
    UV += list(uv)
    I += list(idx)
    for ci, c in enumerate(clumps):
        root, ctrl, tip, w = (np.array(c["root"]), np.array(c["ctrl"]), np.array(c["tip"]), c["w"])
        base = len(P)
        u0 = (ci * 0.037) % 0.4
        for i in range(rings):
            t = i / (rings - 1)
            pc = BT.qbez(root, ctrl, tip, t)
            tg = BT.qbez_d(root, ctrl, tip, t)
            tg /= np.linalg.norm(tg) + 1e-9
            out = pc - np.array([0.0, -0.1, 0.0])
            side = np.cross(tg, out)
            side /= np.linalg.norm(side) + 1e-9
            nrm = np.cross(side, tg)
            if np.dot(nrm, out) < 0:
                nrm = -nrm
            taper = (1 - t) ** taper_pow
            half_w = w * 0.56 * taper + 0.003
            half_t = w * flat * taper + 0.002
            for k in range(sides):
                a = k / sides * math.tau
                d = side * math.cos(a) * half_w + nrm * math.sin(a) * half_t
                P.append(pc + d)
                dn = side * math.cos(a) / max(half_w, 1e-4) + nrm * math.sin(a) / max(half_t, 1e-4)
                N.append(dn / (np.linalg.norm(dn) + 1e-9))
                UV.append((u0 + 0.06 * k / sides, 0.02 + 0.96 * t))
        for i in range(rings - 1):
            for k in range(sides):
                a = base + i * sides + k
                b = base + i * sides + (k + 1) % sides
                c2 = a + sides
                d2 = b + sides
                I += [a, c2, b, b, c2, d2]  # counter-clockwise seen from outside
    return np.array(P), np.array(N), np.array(UV), np.array(I, dtype=np.uint32)


# ---------------------------------------------------------------------------
# Texture painting: normal map + emission
# ---------------------------------------------------------------------------

def _paint_mask(shapes, fw, fh, face, keep, value_for):
    x0, y0, x1, y1 = BT.CELLS[face]
    ss = 2
    cw, ch = (x1 - x0) * ss, (y1 - y0) * ss
    img = Image.new("L", (cw, ch), 0)
    sx, sy = cw / fw, ch / fh
    for shape in shapes:
        if not keep(shape):
            continue
        layer = Image.new("L", (cw, ch), 0)
        d = ImageDraw.Draw(layer)
        for poly in BT.shape_polys(shape):
            d.polygon([(x * sx, y * sy) for x, y in poly], fill=int(255 * value_for(shape)))
        img = Image.fromarray(np.maximum(np.asarray(img), np.asarray(layer)))
    return img.resize((x1 - x0, y1 - y0), Image.LANCZOS)


def paint_normal_map(style, part, art, strength=5.0):
    """Lines become shallow grooves; teeth and eyes get a slight inset."""
    line = S.STYLES[style]["line"]

    def keep(s):
        if s["kind"] == "stroke":
            return s["alpha"] >= 0.6
        return part == "Head" and s["kind"] in ("ellipse", "rect") and s["alpha"] >= 0.99 and s["col"] != tuple(S.STYLES[style].get("hair") or (-1,))

    def value(s):
        if s["kind"] == "stroke":
            dark = sum(s["col"]) < sum(line) * 1.6
            return 1.0 if dark else 0.5
        return 0.35

    depth = Image.new("L", (BT.TEX, BT.TEX), 0)
    for face in S.FACES:
        fw, fh = S.face_dims(part, face)
        cell = _paint_mask(art[part][face], fw, fh, face, keep, value)
        depth.paste(cell, BT.CELLS[face][:2])
    depth = depth.filter(ImageFilter.GaussianBlur(2.2))
    h = 1.0 - np.asarray(depth, dtype=np.float32) / 255.0
    gy, gx = np.gradient(h)
    nx = -gx * strength
    ny = gy * strength  # OpenGL convention (green = up in texture space)
    nz = np.ones_like(h)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    rgb = np.stack([nx / ln, ny / ln, nz / ln], axis=-1) * 0.5 + 0.5
    return Image.fromarray((rgb * 255).astype(np.uint8), "RGB")


def paint_emission(style, part, art):
    shapes = art[part]["Front"]
    glow = [s for s in shapes if s.get("glow")]
    if not glow:
        return None
    x0, y0, x1, y1 = BT.CELLS["Front"]
    fw, fh = S.face_dims(part, "Front")
    ss = 2
    cw, ch = (x1 - x0) * ss, (y1 - y0) * ss
    img = Image.new("RGB", (cw, ch), (0, 0, 0))
    d = ImageDraw.Draw(img)
    sx, sy = cw / fw, ch / fh
    # glow colours, then anything drawn on top of them (pupils) in black
    started = False
    for s in shapes:
        if s.get("glow"):
            started = True
        if not started:
            continue
        col = tuple(s["col"]) if s.get("glow") else (0, 0, 0)
        bx = [p for poly in BT.shape_polys(s) for p in poly]
        inside = all(0.15 < x < 0.85 and 0.35 < y < 0.56 for x, y in bx)
        if not inside:
            continue
        for poly in BT.shape_polys(s):
            d.polygon([(x * sx, y * sy) for x, y in poly], fill=col)
    out = Image.new("RGB", (BT.TEX, BT.TEX), (0, 0, 0))
    out.paste(img.resize((x1 - x0, y1 - y0), Image.LANCZOS), (x0, y0))
    return out


# ---------------------------------------------------------------------------
# Blender helpers
# ---------------------------------------------------------------------------

def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.unit_settings.system = "METRIC"
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 64
    sc.cycles.use_denoising = True
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    sc.render.film_transparent = False
    return sc


def pil_to_bpy(img, path, non_color=False):
    """Save a PIL image as PNG and load it into Blender (kept as a real file so
    the FBX/glTF exporters can embed it; packed into the .blend at the end)."""
    img.save(path, optimize=True)
    bimg = bpy.data.images.load(path, check_existing=False)
    bimg.colorspace_settings.name = "Non-Color" if non_color else "sRGB"
    return bimg


def bpy_to_pil(bimg):
    w, h = bimg.size
    arr = np.empty(w * h * 4, dtype=np.float32)
    bimg.pixels.foreach_get(arr)
    arr = arr.reshape(h, w, 4)[::-1]
    return Image.fromarray((np.clip(arr[..., :3], 0, 1) * 255).astype(np.uint8), "RGB")


def make_mesh(name, pos, nrm, uv, idx, scale):
    P = rbx_to_blender(pos) * scale
    tris = idx.reshape(-1, 3)
    me = bpy.data.meshes.new(name)
    me.from_pydata(P.tolist(), [], tris.tolist())
    uvl = me.uv_layers.new(name="UVMap")
    loop_v = np.empty(len(me.loops), dtype=np.int32)
    me.loops.foreach_get("vertex_index", loop_v)
    uvs = np.asarray(uv, dtype=np.float32)[loop_v].copy()
    uvs[:, 1] = 1.0 - uvs[:, 1]  # image rows go down, Blender UV v goes up
    uvl.data.foreach_set("uv", uvs.ravel())
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.normals_split_custom_set_from_vertices(rbx_to_blender(nrm).tolist())
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def principled(mat):
    mat.use_nodes = True
    nt = mat.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (500, 0)
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (200, 0)
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return nt, bsdf


def set_input(bsdf, names, value):
    for n in names:
        if n in bsdf.inputs:
            bsdf.inputs[n].default_value = value
            return


def tex_node(nt, image, loc, non_color=False):
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = image
    t.location = loc
    if non_color:
        image.colorspace_settings.name = "Non-Color"
    return t


def skin_material(name, base_img, normal_img, emis_img, skin_rgb):
    mat = bpy.data.materials.new(name)
    nt, bsdf = principled(mat)
    base = tex_node(nt, base_img, (-500, 200))
    base.name = "BaseColor"
    nt.links.new(base.outputs["Color"], bsdf.inputs["Base Color"])
    nrm = tex_node(nt, normal_img, (-500, -150), non_color=True)
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.location = (-200, -150)
    nm.inputs["Strength"].default_value = 1.0
    nt.links.new(nrm.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    set_input(bsdf, ["Roughness"], 0.58)
    set_input(bsdf, ["Specular IOR Level", "Specular"], 0.35)
    set_input(bsdf, ["Subsurface Weight", "Subsurface"], 0.12)
    set_input(bsdf, ["Subsurface Radius"], (1.0, 0.35, 0.2))
    set_input(bsdf, ["Subsurface Scale"], 0.06)
    if emis_img is not None:
        em = tex_node(nt, emis_img, (-500, -450))
        nt.links.new(em.outputs["Color"], bsdf.inputs["Emission Color"])
        set_input(bsdf, ["Emission Strength"], 6.0)
    return mat


def hair_material(name, img):
    mat = bpy.data.materials.new(name)
    nt, bsdf = principled(mat)
    t = tex_node(nt, img, (-400, 100))
    nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    set_input(bsdf, ["Roughness"], 0.45)
    set_input(bsdf, ["Specular IOR Level", "Specular"], 0.45)
    set_input(bsdf, ["Sheen Weight", "Sheen"], 0.3)
    return mat


def bake_ao(objs, ao_distance, size=BT.TEX):
    """Bake AO for each object into a new image; returns {name: PIL image}."""
    sc = bpy.context.scene
    if sc.world is None:
        sc.world = bpy.data.worlds.new("BakeWorld")
    sc.world.light_settings.distance = ao_distance
    sc.cycles.samples = 96
    sc.render.bake.margin = 8
    result = {}
    for ob in objs:
        img = bpy.data.images.new(f"AO_{ob.name}", size, size, alpha=False, is_data=True)
        mat = ob.data.materials[0]
        nt = mat.node_tree
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = img
        for n in nt.nodes:
            n.select = False
        node.select = True
        nt.nodes.active = node
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.bake(type="AO", margin=8, use_clear=True)
        result[ob.name] = bpy_to_pil(img)
        nt.nodes.remove(node)
    return result


def add_area(name, loc, target, energy, size, color=(1, 1, 1)):
    ld = bpy.data.lights.new(name, "AREA")
    ld.energy = energy
    ld.size = size
    ld.color = color
    ob = bpy.data.objects.new(name, ld)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = loc
    look_at(ob, target)
    return ob


def look_at(ob, target):
    from mathutils import Vector
    d = Vector(target) - ob.location
    ob.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()


def setup_stage(height):
    sc = bpy.context.scene
    world = bpy.data.worlds.new("Studio")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.045, 0.055, 0.085, 1)
    bg.inputs["Strength"].default_value = 1.0
    sc.world = world
    # backdrop floor
    bpy.ops.mesh.primitive_plane_add(size=height * 200, location=(0, 0, 0))
    floor = bpy.context.active_object
    floor.name = "Floor"
    fm = bpy.data.materials.new("Floor")
    nt, bsdf = principled(fm)
    set_input(bsdf, ["Base Color"], (0.05, 0.06, 0.09, 1))
    set_input(bsdf, ["Roughness"], 0.55)
    floor.data.materials.append(fm)
    h = height
    add_area("Key", (h * 0.9, -h * 1.6, h * 1.3), (0, 0, h * 0.55), 2200 * (h / 10) ** 2, h * 0.7, (1.0, 0.95, 0.88))
    add_area("Fill", (-h * 1.4, -h * 1.0, h * 0.6), (0, 0, h * 0.5), 700 * (h / 10) ** 2, h * 1.0, (0.85, 0.9, 1.0))
    add_area("Rim", (-h * 0.6, h * 1.3, h * 1.2), (0, 0, h * 0.6), 1800 * (h / 10) ** 2, h * 0.5, (0.7, 0.8, 1.0))
    add_area("Top", (0, 0, h * 2.2), (0, 0, 0), 600 * (h / 10) ** 2, h * 1.2)


def camera_shot(name, target, dist, yaw_deg, lens=70, height_off=0.0):
    from mathutils import Vector
    cd = bpy.data.cameras.new(name)
    cd.lens = lens
    cam = bpy.data.objects.new(name, cd)
    bpy.context.scene.collection.objects.link(cam)
    yaw = math.radians(yaw_deg)
    t = Vector(target)
    cam.location = (t.x + math.sin(yaw) * dist, t.y - math.cos(yaw) * dist, t.z + height_off)
    look_at(cam, t)
    return cam


def render(cam, path, w, h, samples=64):
    sc = bpy.context.scene
    sc.camera = cam
    sc.cycles.samples = samples
    sc.render.resolution_x = w
    sc.render.resolution_y = h
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


# ---------------------------------------------------------------------------

def build_titan(style, out_dir, renders=True):
    st = S.STYLES[style]
    sc = reset_scene()
    art = S.all_art(style)
    head_c = np.array(S.PARTS["Head"][1])

    hair = hair_tubes(style) if st["hair"] else None
    top_u = S.BODY_HEIGHT_U
    if hair is not None:
        top_u = max(top_u, head_c[1] + float(hair[0][:, 1].max()))
    scale = st["height_m"] / top_u

    root = bpy.data.objects.new(f"Titan_{style}", None)
    sc.collection.objects.link(root)

    tex_dir = os.path.join(out_dir, "textures")
    os.makedirs(tex_dir, exist_ok=True)
    objs, colours, tris = {}, {}, {}
    for part in S.PART_ORDER:
        size, centre, r = S.PARTS[part]
        pos, nrm, uv, idx = BT.rounded_box(size, r, BT.atlas_uv)
        ob = make_mesh(part, pos, nrm, uv, idx, scale)
        ob.location = tuple(rbx_to_blender(centre) * scale)
        ob.parent = root
        colour = BT.paint_part(style, part, art)
        normal = paint_normal_map(style, part, art)
        emis = paint_emission(style, part, art) if part == "Head" else None
        colours[part] = colour
        tp = os.path.join(tex_dir, f"Titan_{style}_{part}_")
        base_img = pil_to_bpy(colour, tp + "Color.png")
        nrm_img = pil_to_bpy(normal, tp + "Normal.png", non_color=True)
        em_img = pil_to_bpy(emis, tp + "Emission.png") if emis is not None else None
        ob.data.materials.append(skin_material(f"{style}_{part}", base_img, nrm_img, em_img, st["skin"]))
        objs[part] = ob
        tris[part] = len(idx) // 3

    if hair is not None:
        pos, nrm, uv, idx = hair
        ob = make_mesh("Hair", pos, nrm, uv, idx, scale)
        ob.location = tuple(rbx_to_blender(head_c) * scale)
        ob.parent = root
        himg = pil_to_bpy(BT.paint_hair(style), os.path.join(tex_dir, f"Titan_{style}_Hair_Color.png"))
        ob.data.materials.append(hair_material(f"{style}_Hair", himg))
        objs["Hair"] = ob
        tris["Hair"] = len(idx) // 3

    over = {k: v for k, v in tris.items() if v >= TRI_BUDGET}
    assert not over, f"over the {TRI_BUDGET} triangle budget: {over}"

    # Ambient occlusion baked into the colour textures (helps a lot in Roblox too)
    ao = bake_ao([objs[p] for p in S.PART_ORDER], ao_distance=st["height_m"] * 0.12)
    for part in S.PART_ORDER:
        a = np.asarray(ao[part].convert("L"), dtype=np.float32)[..., None] / 255.0
        c = np.asarray(colours[part], dtype=np.float32)
        baked = Image.fromarray(np.clip(c * (0.45 + 0.55 * a), 0, 255).astype(np.uint8), "RGB")
        node = objs[part].data.materials[0].node_tree.nodes["BaseColor"]
        baked.save(node.image.filepath_raw, optimize=True)
        node.image.reload()

    stats = {"height_m": st["height_m"], "triangles_per_part": tris,
             "triangles_total": sum(tris.values()), "max_tris_part": max(tris.values())}

    # Exports (before adding the stage)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in [root] + list(objs.values()):
        ob.select_set(True)
    glb = os.path.join(out_dir, f"Titan_{style}.glb")
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_yup=True,
                              export_apply=True)
    fbx = os.path.join(out_dir, f"Titan_{style}.fbx")
    bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, path_mode="COPY", embed_textures=True,
                             axis_forward="-Z", axis_up="Y", apply_unit_scale=True, add_leaf_bones=False)

    if renders:
        H = st["height_m"]
        setup_stage(H)
        rdir = os.path.join(out_dir, "renders")
        os.makedirs(rdir, exist_ok=True)
        body_t = (0, 0, H * 0.48)
        head_t = tuple(rbx_to_blender(head_c) * scale)
        head_t = (head_t[0], head_t[1], head_t[2] + 0.02 * H)
        shots = [
            ("front", body_t, H * 3.1, 0, 70, H * 0.02, 900, 1200),
            ("34", body_t, H * 3.1, 35, 70, H * 0.06, 900, 1200),
            ("face", head_t, H * 0.62, 0, 70, 0, 900, 720),
            ("face34", head_t, H * 0.62, 35, 70, 0, 900, 720),
        ]
        for name, tgt, dist, yaw, lens, hoff, w, h in shots:
            cam = camera_shot(f"Cam_{name}", tgt, dist, yaw, lens, hoff)
            render(cam, os.path.join(rdir, f"Titan_{style}_{name}.png"), w, h)
        stats["renders"] = [f"renders/Titan_{style}_{n}.png" for n, *_ in shots]

    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, f"Titan_{style}.blend"), compress=True)
    stats["files"] = [os.path.basename(p) for p in (glb, fbx)] + [f"Titan_{style}.blend"]
    return stats


def hero_shot(out_dir):
    """All three titans side by side, loaded back from the exported .glb files."""
    reset_scene()
    xs = {"Standard": -9.6, "Grinning": 0.0, "Abnormal": 9.6}
    for style, x in xs.items():
        bpy.ops.import_scene.gltf(filepath=os.path.join(out_dir, f"Titan_{style}.glb"))
        for ob in bpy.context.selected_objects:
            if ob.parent is None:
                ob.location.x += x
    setup_stage(11.0)
    cam = camera_shot("Cam_hero", (0, 0, 5.4), 62, 14, 55, 2.0)
    render(cam, os.path.join(out_dir, "renders", "Titans_hero.png"), 1920, 1080, samples=96)


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=os.path.join(REPO, "assets", "titans"))
    ap.add_argument("--styles", default="Standard,Grinning,Abnormal")
    ap.add_argument("--no-renders", action="store_true")
    a = ap.parse_args(argv)
    os.makedirs(a.out, exist_ok=True)
    import json
    stats = {}
    for style in a.styles.split(","):
        stats[style] = build_titan(style, a.out, renders=not a.no_renders)
        print(style, stats[style], flush=True)
    if not a.no_renders and len(stats) == 3:
        hero_shot(a.out)
    with open(os.path.join(a.out, "blender_titan_stats.json"), "w") as f:
        json.dump(stats, f, indent=2)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    main(argv)
