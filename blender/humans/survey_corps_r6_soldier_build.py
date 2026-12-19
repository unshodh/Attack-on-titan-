"""Build, bake, render and export the blocky R6 Survey Corps soldier in Blender.

Blond chunky hair, anime face, tan cropped jacket over a dark shirt, Wings of
Freedom on the back, brown belt and harness straps, red armband, knee boots,
and ODM gear (blade boxes, gas tanks and the engine on the belt).

    blender -b -P blender/humans/survey_corps_r6_soldier_build.py -- --out assets/soldier
    python  blender/humans/survey_corps_r6_soldier_build.py --out ...   (with the `bpy` pip module)

Art data: tools/titan_models/soldier_spec.py (also exported to SoldierArt.lua
for the in-game uniform). Shares its helpers with the titan build script.
"""

import argparse
import json
import math
import os
import sys
import zlib

import bpy
import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools", "titan_models"))
sys.path.insert(0, os.path.join(REPO, "blender", "titans"))
import soldier_spec as SS  # noqa: E402
import build_titans as BT  # noqa: E402
import titan_r6_anime_build as TB  # noqa: E402

TRI_BUDGET = 2500


def paint_part(part, art):
    rng = np.random.default_rng(zlib.crc32(f"soldier/{part}".encode()))
    base = SS.BASE[part]
    tex = Image.new("RGB", (BT.TEX, BT.TEX), tuple(base))
    for face in SS_FACES:
        fw, fh = SS.face_dims(part, face)
        tex.paste(BT.paint_face(art[part][face], fw, fh, base, face, rng), BT.CELLS[face][:2])
    return tex


SS_FACES = ["Front", "Back", "Right", "Left", "Top", "Bottom"]


def paint_normal(part, art, strength=4.0):
    def keep(s):
        return (s["kind"] == "stroke" and s["alpha"] >= 0.6) or (s["kind"] == "rect" and s["alpha"] >= 0.99)

    def value(s):
        return 0.8 if s["kind"] == "stroke" else 0.25

    depth = Image.new("L", (BT.TEX, BT.TEX), 0)
    for face in SS_FACES:
        fw, fh = SS.face_dims(part, face)
        shapes = art[part][face]
        if part == "Head":
            shapes = [s for s in shapes if s["kind"] == "stroke"]
        cell = TB._paint_mask(shapes, fw, fh, face, keep, value)
        depth.paste(cell, BT.CELLS[face][:2])
    depth = depth.filter(ImageFilter.GaussianBlur(2.0))
    h = 1.0 - np.asarray(depth, dtype=np.float32) / 255.0
    gy, gx = np.gradient(h)
    nx, ny, nz = -gx * strength, gy * strength, np.ones_like(h)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    rgb = np.stack([nx / ln, ny / ln, nz / ln], axis=-1) * 0.5 + 0.5
    return Image.fromarray((rgb * 255).astype(np.uint8), "RGB")


def paint_hair(colour):
    """Hair texture: streaks along the strands, lighter roots, an anime shine band."""
    hc = np.array(colour, dtype=np.float32)
    rng = np.random.default_rng(9)
    ys, xs = np.mgrid[0:BT.TEX, 0:BT.TEX].astype(np.float32)
    streak = np.convolve(rng.normal(1.0, 0.10, size=BT.TEX).astype(np.float32), np.ones(7) / 7, mode="same")
    shade_v = 1.08 - 0.35 * (ys / BT.TEX)
    band = 1 + 0.22 * np.exp(-((ys / BT.TEX - 0.25) / 0.05) ** 2)
    img = hc[None, None, :] * (streak[None, :] * shade_v * band)[..., None]
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")


def solid_material(name, rgb, rough=0.5, metal=0.0):
    mat = bpy.data.materials.new(name)
    nt, bsdf = TB.principled(mat)
    TB.set_input(bsdf, ["Base Color"], (*(c / 255.0 for c in rgb), 1.0))
    TB.set_input(bsdf, ["Roughness"], rough)
    TB.set_input(bsdf, ["Metallic"], metal)
    return mat


def cylinder_mesh(radius, length, segs=20):
    P, N, UV, I = [], [], [], []
    for ring, y in enumerate((-length / 2, length / 2)):
        for k in range(segs):
            a = k / segs * math.tau
            P.append((math.cos(a) * radius, y, math.sin(a) * radius))
            N.append((math.cos(a), 0, math.sin(a)))
            UV.append((0.5, 0.5))
    for k in range(segs):
        a, b = k, (k + 1) % segs
        I += [a, b, a + segs, b, b + segs, a + segs]
    for y, sgn in ((-length / 2, -1), (length / 2, 1)):  # caps
        c = len(P)
        P.append((0, y, 0))
        N.append((0, sgn, 0))
        UV.append((0.5, 0.5))
        base = 0 if sgn < 0 else segs
        for k in range(segs):
            a, b = base + k, base + (k + 1) % segs
            I += [c, a, b] if sgn > 0 else [c, b, a]
    return np.array(P), np.array(N), np.array(UV), np.array(I, dtype=np.uint32)


def setup_soft_stage(height):
    """Plain blue-grey studio with soft lights (no visible floor). The camera sees
    the blue-grey backdrop; the lighting only gets a dim, neutral fill from it."""
    sc = bpy.context.scene
    world = bpy.data.worlds.new("Studio")
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes["Background"]
    bg.inputs["Color"].default_value = (0.05, 0.055, 0.07, 1)
    cam_bg = nt.nodes.new("ShaderNodeBackground")
    cam_bg.inputs["Color"].default_value = (0.13, 0.17, 0.26, 1)
    lp = nt.nodes.new("ShaderNodeLightPath")
    mix = nt.nodes.new("ShaderNodeMixShader")
    out = nt.nodes["World Output"]
    nt.links.new(lp.outputs["Is Camera Ray"], mix.inputs[0])
    nt.links.new(bg.outputs["Background"], mix.inputs[1])
    nt.links.new(cam_bg.outputs["Background"], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs["Surface"])
    sc.world = world
    h = height
    k = (h / 10) ** 2
    TB.add_area("Key", (h * 0.9, -h * 1.7, h * 1.3), (0, 0, h * 0.55), 2000 * k, h * 1.0, (1.0, 0.96, 0.9))
    TB.add_area("Fill", (-h * 1.5, -h * 1.1, h * 0.7), (0, 0, h * 0.5), 800 * k, h * 1.4, (0.9, 0.94, 1.0))
    TB.add_area("Rim", (-h * 0.5, h * 1.4, h * 1.3), (0, 0, h * 0.6), 1600 * k, h * 0.6, (0.8, 0.86, 1.0))
    TB.add_area("Back", (h * 0.3, h * 2.0, h * 0.8), (0, 0, h * 0.5), 900 * k, h * 1.4, (1.0, 0.98, 0.95))


def build(out_dir, renders=True):
    sc = TB.reset_scene()
    art = SS.art()
    head_c = np.array(SS.PARTS["Head"][1])
    hair = TB.hair_tubes_from(SS.hair_cap(), SS.hair_clumps(), rings=7, sides=6, flat=0.34, taper_pow=0.55)
    top_u = head_c[1] + float(hair[0][:, 1].max())
    scale = SS.HEIGHT_M / top_u

    root = bpy.data.objects.new("SurveyCorps_Soldier", None)
    sc.collection.objects.link(root)
    tex_dir = os.path.join(out_dir, "textures")
    os.makedirs(tex_dir, exist_ok=True)

    objs, colours, tris = {}, {}, {}
    for part in SS.PART_ORDER:
        size, centre, r = SS.PARTS[part]
        pos, nrm, uv, idx = BT.rounded_box(size, r, BT.atlas_uv)
        ob = TB.make_mesh(part, pos, nrm, uv, idx, scale)
        ob.location = tuple(TB.rbx_to_blender(centre) * scale)
        ob.parent = root
        colour = paint_part(part, art)
        colours[part] = colour
        tp = os.path.join(tex_dir, f"Soldier_{part}_")
        base_img = TB.pil_to_bpy(colour, tp + "Color.png")
        nrm_img = TB.pil_to_bpy(paint_normal(part, art), tp + "Normal.png", non_color=True)
        mat = TB.skin_material(f"Soldier_{part}", base_img, nrm_img, None, SS.BASE[part])
        if part != "Head":  # cloth: no subsurface, a bit rougher
            b = mat.node_tree.nodes["Principled BSDF"]
            TB.set_input(b, ["Subsurface Weight", "Subsurface"], 0.0)
            TB.set_input(b, ["Roughness"], 0.75)
        ob.data.materials.append(mat)
        objs[part] = ob
        tris[part] = len(idx) // 3

    pos, nrm, uv, idx = hair
    ob = TB.make_mesh("Hair", pos, nrm, uv, idx, scale)
    ob.location = tuple(TB.rbx_to_blender(head_c) * scale)
    ob.parent = root
    hc = SS.C["hair"]
    hair_img = paint_hair(hc)
    hmat = TB.hair_material("Soldier_Hair", TB.pil_to_bpy(hair_img, os.path.join(tex_dir, "Soldier_Hair_Color.png")))
    TB.set_input(hmat.node_tree.nodes["Principled BSDF"], ["Roughness"], 0.5)
    ob.data.materials.append(hmat)
    objs["Hair"] = ob
    tris["Hair"] = len(idx) // 3

    # 3D gear
    gear_objs = []
    for g in SS.gear():
        if g["kind"] == "box":
            pos, nrm, uv, idx = BT.rounded_box(g["size"], g["radius"], lambda f: (0.5, 0.5, 0.5, 0.5), interior=2)
        else:
            pos, nrm, uv, idx = cylinder_mesh(g["radius_c"], g["length"])
        ob = TB.make_mesh(g["name"], pos, nrm, uv, idx, scale)
        ob.location = tuple(TB.rbx_to_blender(g["centre"]) * scale)
        ob.parent = root
        metal = g["col"] in (SS.C["metal"], SS.C["metal_dark"])
        ob.data.materials.append(solid_material(f"Soldier_{g['name']}", g["col"], 0.3 if metal else 0.7, 0.3 if metal else 0.0))
        gear_objs.append(ob)
        tris[g["name"]] = len(idx) // 3

    over = {k: v for k, v in tris.items() if v >= TRI_BUDGET}
    assert not over, f"over the {TRI_BUDGET} triangle budget: {over}"

    ao = TB.bake_ao([objs[p] for p in SS.PART_ORDER], ao_distance=0.25)
    for part in SS.PART_ORDER:
        a = np.asarray(ao[part].convert("L"), dtype=np.float32)[..., None] / 255.0
        c = np.asarray(colours[part], dtype=np.float32)
        baked = Image.fromarray(np.clip(c * (0.5 + 0.5 * a), 0, 255).astype(np.uint8), "RGB")
        node = objs[part].data.materials[0].node_tree.nodes["BaseColor"]
        baked.save(node.image.filepath_raw, optimize=True)
        node.image.reload()

    stats = {"height_m": SS.HEIGHT_M, "triangles_per_part": tris, "triangles_total": sum(tris.values()),
             "max_tris_part": max(tris.values())}

    bpy.ops.object.select_all(action="DESELECT")
    for ob in [root] + list(objs.values()) + gear_objs:
        ob.select_set(True)
    glb = os.path.join(out_dir, "SurveyCorps_Soldier.glb")
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_yup=True, export_apply=True)
    fbx = os.path.join(out_dir, "SurveyCorps_Soldier.fbx")
    bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, path_mode="COPY", embed_textures=True,
                             axis_forward="-Z", axis_up="Y", apply_unit_scale=True, add_leaf_bones=False)

    if renders:
        H = SS.HEIGHT_M
        setup_soft_stage(H)
        rdir = os.path.join(out_dir, "renders")
        os.makedirs(rdir, exist_ok=True)
        body_t = (0, 0, H * 0.5)
        ht = tuple(TB.rbx_to_blender(head_c) * scale)
        ht = (ht[0], ht[1], ht[2] + 0.03 * H)
        shots = [
            ("front", body_t, H * 3.3, 0, 70, H * 0.03, 900, 1200),
            ("34", body_t, H * 3.3, 35, 70, H * 0.08, 900, 1200),
            ("back", body_t, H * 3.3, 180, 70, H * 0.05, 900, 1200),
            ("face", ht, H * 0.75, 15, 70, 0, 900, 720),
        ]
        for name, tgt, dist, yaw, lens, hoff, w, h in shots:
            cam = TB.camera_shot(f"Cam_{name}", tgt, dist, yaw, lens, hoff)
            TB.render(cam, os.path.join(rdir, f"Soldier_{name}.png"), w, h)

    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "SurveyCorps_Soldier.blend"), compress=True)
    with open(os.path.join(out_dir, "soldier_stats.json"), "w") as f:
        json.dump(stats, f, indent=2)
    return stats


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=os.path.join(REPO, "assets", "soldier"))
    ap.add_argument("--no-renders", action="store_true")
    a = ap.parse_args(argv)
    os.makedirs(a.out, exist_ok=True)
    print(build(a.out, renders=not a.no_renders))
