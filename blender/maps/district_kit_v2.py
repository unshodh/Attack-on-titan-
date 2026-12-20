"""
District kit v2: modular medieval walled-town pieces for District 01.

Builds, as separate objects (1 Blender unit = 1 Roblox stud, Z up):
  * AOT_House_A_TwoStorey   - stone ground floor, half-timbered upper floor
  * AOT_House_B_Jettied     - three storeys, upper floors jut out over the street
  * AOT_House_C_GableFront  - narrow, tall, gable end facing the street
  * AOT_Wall_Segment        - 40-stud run of the 100-stud Wall, ashlar courses,
                              string courses, parapet with merlons, buttress
  * AOT_GiantTree           - twisted trunk with root flare, big branches,
                              leaf clusters

Then it lays out a review scene (cobbled street, houses, a Wall section, giant
trees, blue-grey mist and light shafts), renders it, exports every kit piece
as FBX (Y up) and saves the .blend.

Run from the repository root with Blender's Python (or blender -b -P):
    python blender/maps/district_kit_v2.py
    blender -b -P blender/maps/district_kit_v2.py

Outputs:
    assets/maps/review/district_kit_v2.png
    assets/maps/export/<piece>.fbx
    assets/maps/source/district_kit_v2.blend
"""

import math
import os
import random
import sys

import bpy  # noqa: E402  (import bpy first: bmesh needs it when bpy runs as a module)
import bmesh
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
REVIEW_DIR = os.path.join(ROOT, "assets", "maps", "review")
EXPORT_DIR = os.path.join(ROOT, "assets", "maps", "export")
SOURCE_DIR = os.path.join(ROOT, "assets", "maps", "source")
TRI_BUDGET = 10000

# Render settings; lower SAMPLES for quick looks.
SAMPLES = int(os.environ.get("KIT_SAMPLES", "96"))
RES_X, RES_Y = 1600, 900

# --------------------------------------------------------------------------
# Scene reset and materials
# --------------------------------------------------------------------------


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    return scene


def _bsdf(mat):
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    bsdf = nodes.get("Principled BSDF")
    if bsdf is None:
        bsdf = nodes.new("ShaderNodeBsdfPrincipled")
        out = nodes.get("Material Output") or nodes.new("ShaderNodeOutputMaterial")
        mat.node_tree.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return bsdf


def _noise_tint(mat, bsdf, color, scale, amount, dark=0.75):
    """Break up a flat colour with object-space noise (render only; the FBX
    keeps the flat base colour, which maps to Roblox's material colour)."""
    nt = mat.node_tree
    coord = nt.nodes.new("ShaderNodeTexCoord")
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = scale
    noise.inputs["Detail"].default_value = 6.0
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    lo = tuple(c * dark for c in color)
    ramp.color_ramp.elements[0].color = (*lo, 1)
    ramp.color_ramp.elements[1].color = (*color, 1)
    ramp.color_ramp.elements[0].position = 0.5 - amount
    ramp.color_ramp.elements[1].position = 0.5 + amount
    nt.links.new(coord.outputs["Object"], noise.inputs["Vector"])
    nt.links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.25
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])


def material(name, color, rough=0.85, noise_scale=0.0, noise_amount=0.25, dark=0.75):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    bsdf = _bsdf(mat)
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = rough
    if noise_scale > 0:
        _noise_tint(mat, bsdf, color, noise_scale, noise_amount, dark)
    return mat


def cobble_material():
    """Voronoi cobblestones for the review street (render only)."""
    mat = bpy.data.materials.new("District | cobblestone street")
    mat.diffuse_color = (0.20, 0.20, 0.21, 1)
    bsdf = _bsdf(mat)
    nt = mat.node_tree
    coord = nt.nodes.new("ShaderNodeNewGeometry")  # world-space position: round stones on any plane size
    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.feature = "DISTANCE_TO_EDGE"
    vor.inputs["Scale"].default_value = 0.45
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (0.05, 0.05, 0.05, 1)
    ramp.color_ramp.elements[1].position = 0.12
    ramp.color_ramp.elements[1].color = (0.24, 0.24, 0.25, 1)
    vor2 = nt.nodes.new("ShaderNodeTexVoronoi")
    vor2.inputs["Scale"].default_value = 0.45
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 0.35
    nt.links.new(coord.outputs["Position"], vor.inputs["Vector"])
    nt.links.new(coord.outputs["Position"], vor2.inputs["Vector"])
    nt.links.new(vor.outputs["Distance"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], mix.inputs["A"])
    grey = nt.nodes.new("ShaderNodeRGBToBW")
    nt.links.new(vor2.outputs["Color"], grey.inputs["Color"])
    nt.links.new(grey.outputs["Val"], mix.inputs["B"])
    nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.8
    nt.links.new(vor.outputs["Distance"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = 0.9
    return mat


def leafy(mat):
    """Render-only foliage look: fine clumpy bump and a little light through the leaves."""
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.inputs["Scale"].default_value = 0.35
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 1.0
    bump.inputs["Distance"].default_value = 2.0
    nt.links.new(geo.outputs["Position"], vor.inputs["Vector"])
    nt.links.new(vor.outputs["Distance"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    for key in ("Subsurface Weight",):
        if key in bsdf.inputs:
            bsdf.inputs[key].default_value = 0.0
    if "Transmission Weight" in bsdf.inputs:
        bsdf.inputs["Transmission Weight"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = 0.9


def make_materials():
    m = {}
    # Names start with the Roblox material they are meant to map to.
    m["plaster_cream"] = material("Plaster | cream", (0.62, 0.57, 0.46), 0.9, 0.35, 0.3, 0.82)
    m["plaster_ochre"] = material("Plaster | ochre", (0.56, 0.45, 0.28), 0.9, 0.35, 0.3, 0.8)
    m["plaster_pale"] = material("Plaster | pale grey", (0.60, 0.60, 0.57), 0.9, 0.35, 0.3, 0.82)
    m["timber"] = material("WoodPlanks | dark timber", (0.085, 0.05, 0.03), 0.8, 2.0, 0.3, 0.7)
    m["roof_red"] = material("ClayRoofTiles | red clay", (0.36, 0.11, 0.06), 0.75, 1.2, 0.3, 0.7)
    m["roof_brown"] = material("ClayRoofTiles | brown clay", (0.28, 0.12, 0.07), 0.75, 1.2, 0.3, 0.7)
    m["stone"] = material("Limestone | house stone", (0.42, 0.40, 0.36), 0.9, 0.6, 0.3, 0.7)
    m["brick"] = material("Brick | chimney", (0.30, 0.15, 0.10), 0.9, 1.5, 0.3, 0.7)
    m["glass"] = material("Glass | dark window", (0.035, 0.045, 0.055), 0.25)
    m["door"] = material("WoodPlanks | door", (0.14, 0.075, 0.04), 0.8, 2.0, 0.3, 0.7)
    m["wall"] = material("Limestone | Wall", (0.50, 0.50, 0.47), 0.95, 0.08, 0.3, 0.72)
    m["wall_cap"] = material("Pavement | Wall cap", (0.56, 0.56, 0.53), 0.95, 0.3, 0.3, 0.8)
    m["bark"] = material("Wood | giant bark", (0.20, 0.17, 0.14), 0.95, 0.35, 0.3, 0.55)
    m["leaves"] = material("LeafyGrass | canopy", (0.08, 0.14, 0.10), 0.85, 0.15, 0.3, 0.6)
    m["leaves_light"] = material("LeafyGrass | canopy light", (0.12, 0.19, 0.13), 0.85, 0.15, 0.3, 0.6)
    for key in ("leaves", "leaves_light"):
        leafy(m[key])
    m["cobble"] = cobble_material()
    m["ground"] = material("Ground | field", (0.12, 0.15, 0.10), 0.95, 0.05, 0.3, 0.6)
    return m


# --------------------------------------------------------------------------
# Mesh builder: accumulate boxes, beams, prisms and tubes in one bmesh
# --------------------------------------------------------------------------


class Kit:
    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.mats = []

    def _mi(self, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)

    def _faces(self, verts, faces, mat, smooth=False):
        bv = [self.bm.verts.new(v) for v in verts]
        mi = self._mi(mat)
        for f in faces:
            face = self.bm.faces.new([bv[i] for i in f])
            face.material_index = mi
            face.smooth = smooth

    def obox(self, center, ax, ay, az, size, mat):
        """Oriented box: ax/ay/az are unit axes, size the full extents."""
        c = Vector(center)
        hx, hy, hz = (Vector(ax) * size[0] / 2, Vector(ay) * size[1] / 2, Vector(az) * size[2] / 2)
        verts = []
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    verts.append(c + hx * sx + hy * sy + hz * sz)
        # index = sx*4 + sy*2 + sz with s in {0,1}
        faces = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        self._faces(verts, faces, mat)

    def box(self, center, size, mat):
        self.obox(center, (1, 0, 0), (0, 1, 0), (0, 0, 1), size, mat)

    def beam(self, a, b, w, t, mat, normal=(0, 0, 1)):
        """Square-ish beam from a to b; w across, t along `normal`."""
        a, b = Vector(a), Vector(b)
        d = b - a
        length = d.length
        ax = d.normalized()
        n = Vector(normal)
        ay = n.cross(ax)
        if ay.length < 1e-6:
            ay = Vector((0, 1, 0)).cross(ax)
        ay.normalize()
        az = ax.cross(ay).normalized()
        self.obox((a + b) / 2, ax, ay, az, (length, w, t), mat)

    def prism(self, x0, x1, y0, y1, z0, ridge_z, mat):
        """Gable attic: triangular prism along X, ridge at y = mid."""
        ym = (y0 + y1) / 2
        verts = [(x0, y0, z0), (x0, y1, z0), (x0, ym, ridge_z), (x1, y0, z0), (x1, y1, z0), (x1, ym, ridge_z)]
        faces = [(0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (0, 3, 5, 2)]
        self._faces(verts, faces, mat)

    def tube(self, path, radii, sides, mat, lobes=None, cap=True):
        """Loft rings along a polyline. lobes(i, angle) -> radius multiplier."""
        rings = []
        prev_n = None
        for i, p in enumerate(path):
            p = Vector(p)
            if i == 0:
                t = Vector(path[1]) - p
            elif i == len(path) - 1:
                t = p - Vector(path[i - 1])
            else:
                t = Vector(path[i + 1]) - Vector(path[i - 1])
            t.normalize()
            ref = prev_n if prev_n is not None else (Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0)))
            n = (ref - t * ref.dot(t)).normalized()
            prev_n = n
            bnorm = t.cross(n)
            ring = []
            for k in range(sides):
                ang = 2 * math.pi * k / sides
                r = radii[i] * (lobes(i, ang) if lobes else 1.0)
                ring.append(p + (n * math.cos(ang) + bnorm * math.sin(ang)) * r)
            rings.append(ring)
        verts = [v for ring in rings for v in ring]
        faces = []
        for i in range(len(rings) - 1):
            for k in range(sides):
                k2 = (k + 1) % sides
                faces.append((i * sides + k, i * sides + k2, (i + 1) * sides + k2, (i + 1) * sides + k))
        if cap:
            last = len(rings) - 1
            faces.append(tuple(last * sides + k for k in range(sides)))
        self._faces(verts, faces, mat, smooth=True)

    def blob(self, center, radius, squash, mat, rng, subdiv=3):
        """Lumpy leaf cluster from a displaced icosphere."""
        tmp = bmesh.new()
        bmesh.ops.create_icosphere(tmp, subdivisions=subdiv, radius=1.0)  # 3 -> 320 tris
        phase = [rng.uniform(0, 6.28) for _ in range(3)]
        verts = []
        for v in tmp.verts:
            d = v.co.normalized()
            bump = (
                1
                + 0.16 * math.sin(d.x * 4 + phase[0]) * math.sin(d.y * 5 + phase[1])
                + 0.10 * math.sin(d.z * 6 + phase[2])
                + 0.07 * math.sin(d.x * 13 + d.y * 11 + phase[0]) * math.sin(d.z * 12 + phase[1])
            )
            verts.append(Vector(center) + Vector((d.x * radius * bump, d.y * radius * bump, d.z * radius * squash * bump)))
        index = {v: i for i, v in enumerate(tmp.verts)}
        faces = [tuple(index[v] for v in f.verts) for f in tmp.faces]
        tmp.free()
        self._faces(verts, faces, mat, smooth=True)

    def finish(self, collection, shade_flat=True):
        mesh = bpy.data.meshes.new(self.name)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for mat in self.mats:
            mesh.materials.append(mat)
        obj = bpy.data.objects.new(self.name, mesh)
        collection.objects.link(obj)
        return obj


def tri_count(obj):
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)


# --------------------------------------------------------------------------
# Houses
# --------------------------------------------------------------------------


def timber_face(k, M, origin, u, n, length, z0, z1, bays, door_bay, mats, with_windows, braces, stone_below=None):
    """Half-timber framing + windows + door on one wall face.

    origin: bottom-left corner of the face (on the wall surface)
    u: unit vector along the face, n: outward normal
    """
    origin, u, n = Vector(origin), Vector(u), Vector(n)
    up = Vector((0, 0, 1))
    tw = 0.9  # timber width
    out = n * 0.25  # timber sits proud of the plaster
    bay = length / bays

    def at(s, z, depth=0.0):
        return origin + u * s + up * z + n * depth

    # Rails: sill and head of this storey.
    k.beam(at(0, z0 + tw / 2) + out, at(length, z0 + tw / 2) + out, tw, 0.5, M["timber"], normal=n)
    k.beam(at(0, z1 - tw / 2) + out, at(length, z1 - tw / 2) + out, tw, 0.5, M["timber"], normal=n)
    # Posts at bay lines.
    for i in range(bays + 1):
        s = min(max(i * bay, tw / 2), length - tw / 2)
        k.beam(at(s, z0) + out, at(s, z1) + out, tw, 0.5, M["timber"], normal=n)
    # Braces in the end bays (the classic half-timbered look).
    if braces:
        for i in (0, bays - 1):
            if i < 0:
                continue
            s0, s1 = i * bay, (i + 1) * bay
            if i == 0:
                k.beam(at(s0 + tw, z0 + tw), at(s1 - tw / 2, z1 - tw), tw * 0.8, 0.45, M["timber"], normal=n)
            else:
                k.beam(at(s1 - tw, z0 + tw), at(s0 + tw / 2, z1 - tw), tw * 0.8, 0.45, M["timber"], normal=n)
            # The braced bays get their own window-less infill, so skip windows there.
    if not with_windows:
        return
    h = z1 - z0
    for i in range(bays):
        if braces and bays > 2 and i in (0, bays - 1):
            continue
        sc = (i + 0.5) * bay
        if i == door_bay:
            # Door: frame, plank leaf and a lintel.
            dw, dh = 3.6, min(7.5, h - 1.5)
            k.obox(at(sc, z0 + dh / 2, 0.05), u, n, up, (dw, 0.3, dh), M["door"])
            k.beam(at(sc - dw / 2 - 0.35, z0), at(sc - dw / 2 - 0.35, z0 + dh + 0.4), 0.7, 0.6, M["timber"], normal=n)
            k.beam(at(sc + dw / 2 + 0.35, z0), at(sc + dw / 2 + 0.35, z0 + dh + 0.4), 0.7, 0.6, M["timber"], normal=n)
            k.beam(at(sc - dw / 2 - 0.7, z0 + dh + 0.5), at(sc + dw / 2 + 0.7, z0 + dh + 0.5), 0.9, 0.7, M["timber"], normal=n)
            continue
        ww, wh = min(2.8, bay * 0.45), min(4.2, h * 0.5)
        wz = z0 + h * 0.52
        k.obox(at(sc, wz, 0.05), u, n, up, (ww, 0.25, wh), M["glass"])
        # Mullion and transom.
        k.beam(at(sc, wz - wh / 2), at(sc, wz + wh / 2), 0.25, 0.35, M["timber"], normal=n)
        k.beam(at(sc - ww / 2, wz + wh * 0.15), at(sc + ww / 2, wz + wh * 0.15), 0.25, 0.35, M["timber"], normal=n)
        # Frame.
        for sx in (-1, 1):
            k.beam(at(sc + sx * (ww / 2 + 0.2), wz - wh / 2 - 0.2, 0.25), at(sc + sx * (ww / 2 + 0.2), wz + wh / 2 + 0.2, 0.25), 0.4, 0.5, M["timber"], normal=n)
        k.beam(at(sc - ww / 2 - 0.4, wz + wh / 2 + 0.25, 0.25), at(sc + ww / 2 + 0.4, wz + wh / 2 + 0.25, 0.25), 0.5, 0.5, M["timber"], normal=n)
        # Sill.
        k.obox(at(sc, wz - wh / 2 - 0.3, 0.35), u, n, up, (ww + 1.2, 0.9, 0.35), M["timber"] if stone_below is None else stone_below)


def house(name, M, coll, w, d, floors, floor_h, pitch_deg, plaster, roof, jetty=0.0, stone_ground=False, chimney=(0.3, 0.25), gable_front=False, seed=1):
    """Build a house with its ridge along X. With gable_front the finished
    mesh is turned 90 degrees so the gable faces the street (-Y)."""
    rng = random.Random(seed)
    k = Kit(name)
    z = 0.0
    up = Vector((0, 0, 1))
    # Stone plinth course.
    k.box((0, 0, 0.6), (w + 0.6, d + 0.6, 1.2), M["stone"])
    cw, cd = w, d
    for f in range(floors):
        fw, fd = cw, cd
        ground = f == 0
        mat = M["stone"] if (ground and stone_ground) else plaster
        k.box((0, 0, z + floor_h / 2), (fw, fd, floor_h), mat)
        x0, y0 = -fw / 2, -fd / 2
        timbered = not (ground and stone_ground)
        bays_long = max(2, round(fw / 7))
        bays_short = max(2, round(fd / 7))
        door_bay = (bays_short // 2 if gable_front else bays_long // 2) if ground else -1
        front_door, side_door = (-1, door_bay) if gable_front else (door_bay, -1)
        # Front (-Y), back (+Y), left (-X), right (+X).
        faces = [
            ((x0, y0, 0), (1, 0, 0), (0, -1, 0), fw, bays_long, front_door),
            ((-x0, -y0, 0), (-1, 0, 0), (0, 1, 0), fw, bays_long, -1),
            ((x0, -y0, 0), (0, -1, 0), (-1, 0, 0), fd, bays_short, side_door),
            ((-x0, y0, 0), (0, 1, 0), (1, 0, 0), fd, bays_short, -1),
        ]
        for origin, u, n, length, bays, db in faces:
            if timbered:
                timber_face(k, M, origin, u, n, length, z, z + floor_h, bays, db, M, True, braces=not ground or bays > 2)
            else:
                # Stone ground floor: door and small windows with stone surrounds.
                o, uu, nn = Vector(origin), Vector(u), Vector(n)
                bay = length / bays
                for i in range(bays):
                    sc = (i + 0.5) * bay
                    p = o + uu * sc + up * z
                    if i == db:
                        k.obox(p + up * 3.9 + nn * 0.05, uu, nn, up, (3.8, 0.3, 7.8), M["door"])
                        k.obox(p + up * 8.3 + nn * 0.3, uu, nn, up, (5.4, 0.7, 1.0), M["stone"])
                    else:
                        k.obox(p + up * (floor_h * 0.55) + nn * 0.05, uu, nn, up, (2.2, 0.3, 3.0), M["glass"])
                        k.obox(p + up * (floor_h * 0.55 - 1.8) + nn * 0.3, uu, nn, up, (3.2, 0.7, 0.6), M["stone"])
                        k.obox(p + up * (floor_h * 0.55 + 1.8) + nn * 0.3, uu, nn, up, (3.2, 0.7, 0.6), M["stone"])
                # Quoins at the corners.
                for s in (0.6, length - 0.6):
                    for q in range(int(floor_h // 2.4)):
                        qw = 1.6 if q % 2 == 0 else 1.1
                        c = o + uu * (s + (qw / 2 - 0.6 if s < 1 else -(qw / 2 - 0.6))) + up * (z + 1.2 + q * 2.4) + nn * 0.15
                        k.obox(c, uu, nn, up, (qw, 0.5, 2.1), M["stone"])
        z += floor_h
        if jetty > 0 and f < floors - 1:
            # Upper floor juts out on the long sides; joist ends show.
            cd = cd + jetty * 2
            for side in (-1, 1):
                k.box((0, side * (fd / 2 + jetty / 2), z - 0.5), (fw + 0.4, jetty + 0.4, 1.0), M["timber"])
                for i in range(int(fw // 2.5)):
                    x = -fw / 2 + 1.25 + i * 2.5
                    k.box((x, side * (fd / 2 + jetty / 2), z - 1.4), (0.7, jetty, 0.8), M["timber"])

    # Roof: overhanging slabs, rows of tiles, ridge cap, gable attic.
    span = cd / 2
    pitch = math.radians(pitch_deg)
    rise = span * math.tan(pitch)
    eave_over, gable_over = 2.2, 1.6
    k.prism(-cw / 2, cw / 2, -cd / 2, cd / 2, z, z + rise, plaster)
    # Gable timber: king post and collar on each end.
    for sx in (-1, 1):
        x = sx * (cw / 2 + 0.25)
        k.beam((x, 0, z), (x, 0, z + rise - 0.8), 0.9, 0.5, M["timber"], normal=(sx, 0, 0))
        k.beam((x, -span * 0.5, z + rise * 0.5), (x, span * 0.5, z + rise * 0.5), 0.9, 0.5, M["timber"], normal=(sx, 0, 0))
        k.beam((x, -span * 0.95, z + 0.45), (x, span * 0.95, z + 0.45), 0.9, 0.5, M["timber"], normal=(sx, 0, 0))
        # A small attic window.
        if rise > 7:
            k.obox((x + sx * 0.05, 0, z + rise * 0.3), (0, 1, 0), (sx, 0, 0), (0, 0, 1), (1.8, 0.3, 2.4), M["glass"])
    slope_len = span / math.cos(pitch) + eave_over
    rows = max(5, int(slope_len / 1.6))
    L = cw + gable_over * 2
    for side in (-1, 1):
        # Slope direction from ridge down to the eave.
        down = Vector((0, side * math.cos(pitch), -math.sin(pitch)))
        normal = Vector((0, side * math.sin(pitch), math.cos(pitch)))
        ridge = Vector((0, 0, z + rise))
        start = ridge + normal * 0.5
        center = start + down * (slope_len / 2)
        k.obox(center, (1, 0, 0), down, normal, (L, slope_len, 0.8), roof)
        # Tile rows: overlapping strips, each a touch thicker at its lower edge.
        for r in range(rows):
            t0 = r * slope_len / rows
            c = start + down * (t0 + slope_len / rows * 0.6) + normal * 0.55
            tilt = (down * math.cos(0.08) + normal * -math.sin(0.08)).normalized()
            tnorm = tilt.cross(Vector((1, 0, 0))) * -1
            if tnorm.dot(normal) < 0:
                tnorm = -tnorm
            k.obox(c, (1, 0, 0), tilt, tnorm, (L - 0.1, slope_len / rows * 1.1, 0.35), roof)
        # Barge boards along the gable edges.
        for sx in (-1, 1):
            a = start + Vector((sx * (L / 2 - 0.3), 0, 0)) + normal * 0.3
            b = a + down * slope_len
            k.beam(a, b, 0.6, 1.2, M["timber"], normal=normal)
    k.beam((-L / 2, 0, z + rise + 1.0), (L / 2, 0, z + rise + 1.0), 1.3, 1.0, roof)

    # Chimney through the roof.
    cx, cy = chimney[0] * cw, chimney[1] * cd
    roof_z = z + rise * (1 - abs(cy) / span)
    top = z + rise + 4.5
    k.box((cx, cy, (z + top) / 2), (3.2, 3.2, top - z), M["brick"])
    k.box((cx, cy, top + 0.35), (4.2, 4.2, 0.7), M["stone"])
    k.box((cx, cy, top + 1.2), (1.4, 1.4, 1.0), M["brick"])
    _ = roof_z

    obj = k.finish(coll)
    if gable_front:
        obj.data.transform(Matrix.Rotation(math.radians(90), 4, "Z"))
    return obj


# --------------------------------------------------------------------------
# The Wall
# --------------------------------------------------------------------------


def wall_segment(M, coll, length=40.0, height=100.0, thick=24.0, seed=7):
    """Outer face is -Y (the field side); inner face +Y (the district)."""
    rng = random.Random(seed)
    k = Kit("AOT_Wall_Segment")
    k.box((0, 0, height / 2), (length, thick, height), M["wall"])
    # Battered base (wider at the foot), outer and inner.
    for side in (-1, 1):
        k.obox((0, side * (thick / 2 + 1.0), 4), (1, 0, 0), (0, side, 0), (0, 0, 1), (length, 2.0, 8), M["wall"])
        k.obox((0, side * (thick / 2 + 1.6), 1.5), (1, 0, 0), (0, side, 0), (0, 0, 1), (length, 3.2, 3), M["wall_cap"])
    # Ashlar blocks on both faces: staggered courses, slightly uneven.
    course_h, block_w = 5.0, 10.0
    for side in (-1, 1):
        for row in range(int(8 // course_h) + 1, int((height - 6) // course_h)):
            zc = row * course_h + course_h / 2
            offset = (row % 2) * block_w / 2
            x = -length / 2 - offset
            while x < length / 2:
                x0, x1 = max(x, -length / 2), min(x + block_w, length / 2)
                if x1 - x0 > 1.0:
                    proud = rng.uniform(0.15, 0.45)
                    k.box(((x0 + x1) / 2, side * (thick / 2 + proud / 2), zc), (x1 - x0 - 0.35, proud, course_h - 0.35), M["wall"])
                x += block_w
    # String courses (same heights as the game's Wall bands: 72 and 92).
    for zc in (72.0, 92.0):
        for side in (-1, 1):
            k.box((0, side * (thick / 2 + 0.9), zc), (length, 1.8, 1.6), M["wall_cap"])
    # Wall walk cap and parapet with merlons on the outer edge.
    k.box((0, 0, height + 0.5), (length, thick + 2, 1.0), M["wall_cap"])
    k.box((0, -(thick / 2 - 1), height + 3), (length, 2.4, 4), M["wall"])
    n_merlons = int(length // 5)
    for i in range(n_merlons):
        x = -length / 2 + 2.5 + i * 5
        k.box((x, -(thick / 2 - 1), height + 6.2), (2.8, 2.6, 2.6), M["wall_cap"])
    # Low inner rail.
    k.box((0, thick / 2 - 0.6, height + 1.6), (length, 1.2, 2.2), M["wall_cap"])
    # Corbels under the parapet.
    for i in range(int(length // 4)):
        x = -length / 2 + 2 + i * 4
        k.box((x, -(thick / 2 + 1.0), height - 1.5), (1.6, 2.0, 2.4), M["wall_cap"])
    # Buttress on the outer face: stepped, narrowing as it rises.
    steps = [(0, 30, 14, 9), (30, 62, 12, 7), (62, 90, 10, 5)]
    for z0, z1, bw, bd in steps:
        k.box((0, -(thick / 2 + bd / 2), (z0 + z1) / 2), (bw, bd, z1 - z0), M["wall"])
        # Weathering slope cap on each step.
        k.obox((0, -(thick / 2 + bd / 2), z1 + 0.6), (1, 0, 0), (0, 1, 0), (0, 0, 1), (bw + 0.6, bd + 0.6, 1.2), M["wall_cap"])
    # Drain spouts on the inner face.
    for x in (-length / 4, length / 4):
        k.box((x, thick / 2 + 1.5, height - 3), (1.2, 3, 1.2), M["wall_cap"])
    return k.finish(coll)


# --------------------------------------------------------------------------
# Giant tree
# --------------------------------------------------------------------------


def giant_tree(M, coll, height=210.0, base_r=13.0, seed=3, name="AOT_GiantTree"):
    rng = random.Random(seed)
    k = Kit(name)
    rings = 26
    lean = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0)).normalized() * 6
    path, radii = [], []
    for i in range(rings):
        t = i / (rings - 1)
        z = -3 + t * (height + 3)
        sway = Vector((math.sin(t * 5.1 + seed) * 3.0, math.cos(t * 4.3 + seed) * 3.0, 0)) * t + lean * t * t
        path.append(Vector((0, 0, z)) + sway)
        flare = 1 + 2.4 * math.exp(-t * 18)  # root flare
        radii.append(base_r * (1 - 0.72 * t) * flare)

    def lobes(i, ang):
        t = i / (rings - 1)
        twist = t * 2.6  # the ribs spiral up the trunk
        ribs = 0.10 + 0.28 * math.exp(-t * 10)
        return 1 + ribs * math.sin(5 * (ang + twist)) + 0.04 * math.sin(13 * ang + i)

    k.tube(path, radii, 20, M["bark"], lobes=lobes)

    # Roots: thick, arching out and down into the ground.
    for r in range(7):
        a = r / 7 * 2 * math.pi + rng.uniform(-0.25, 0.25)
        d = Vector((math.cos(a), math.sin(a), 0))
        reach = rng.uniform(26, 38)
        pts, rr = [], []
        for j in range(7):
            t = j / 6
            pts.append(d * (base_r * 0.8 + reach * t) + Vector((0, 0, 9 * (1 - t) ** 1.6 - 2.0 * t)))
            rr.append(base_r * 0.42 * (1 - 0.8 * t) + 0.4)
        k.tube(pts, rr, 8, M["bark"])

    # Big branches: perches and hook points, ending in leaf clusters.
    tips = []
    n_branches = 6
    for b in range(n_branches):
        a = b / n_branches * 2 * math.pi + rng.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        t0 = rng.uniform(0.45, 0.78)
        i0 = int(t0 * (rings - 1))
        start = path[i0].copy()
        reach = rng.uniform(55, 80)
        pts, rr = [], []
        for j in range(9):
            t = j / 8
            pts.append(start + d * reach * t + Vector((0, 0, 22 * t - 10 * t * t + 6 * math.sin(t * 3 + b))))
            rr.append(radii[i0] * 0.42 * (1 - 0.75 * t) + 0.3)
        k.tube(pts, rr, 9, M["bark"])
        tips.append(pts[-1])
        # A side branch.
        mid = pts[4]
        side = d.cross(Vector((0, 0, 1))) * (1 if b % 2 else -1)
        sp = [mid + (side * 22 + d * 10) * (j / 4) + Vector((0, 0, 12 * j / 4)) for j in range(5)]
        k.tube(sp, [rr[4] * 0.6 * (1 - 0.6 * j / 4) + 0.2 for j in range(5)], 7, M["bark"])
        tips.append(sp[-1])
    # Leaf clusters: billowy groups of small lumps at the crown and at every
    # branch tip (many small lumps read as foliage; one big lump reads as rock).
    def cluster(center, spread, count, r0, r1):
        for c in range(count):
            off = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.35, 0.5))) * spread
            mat = M["leaves_light"] if (c + count) % 3 == 0 else M["leaves"]
            k.blob(Vector(center) + off, rng.uniform(r0, r1), 0.62, mat, rng, subdiv=2)

    crown = path[-1]
    cluster(crown + Vector((0, 0, 4)), 28, 10, 14, 20)
    for tip in tips:
        cluster(tip + Vector((0, 0, 3)), 12, 3, 10, 15)
    return k.finish(coll)


# --------------------------------------------------------------------------
# Review scene
# --------------------------------------------------------------------------


def instance(src, coll, loc, rot_z=0.0, name=None):
    o = bpy.data.objects.new(name or (src.name + "_inst"), src.data)
    o.location = loc
    o.rotation_euler = (0, 0, rot_z)
    coll.objects.link(o)
    return o


def build_review(scene, M, kit):
    rev = bpy.data.collections.new("Review_Scene")
    scene.collection.children.link(rev)

    # Ground: cobbled street (along Y) and the yard ground around it.
    bpy.ops.mesh.primitive_plane_add(size=1)
    street = bpy.context.object
    street.scale = (36, 520, 1)
    street.location = (0, 150, 0.02)
    street.data.materials.append(M["cobble"])
    bpy.ops.mesh.primitive_plane_add(size=1)
    ground = bpy.context.object
    ground.scale = (2400, 2400, 1)
    ground.location = (0, 0, 0)
    ground.data.materials.append(M["ground"])
    for o in (street, ground):
        for c in list(o.users_collection):
            c.objects.unlink(o)
        rev.objects.link(o)

    A, B, C = kit["house_a"], kit["house_b"], kit["house_c"]
    # Houses on both sides of the street, facades facing it, running toward the Wall (+Y).
    left = [(A, 28), (C, 20), (B, 26), (A, 28), (C, 20)]
    right = [(B, 26), (A, 28), (C, 20), (B, 26), (C, 20)]
    for side, row in ((-1, left), (1, right)):
        y = -40.0 if side < 0 else -32.0
        for src, width in row:
            half_depth = 11 if src is not C else 14
            x = side * (18 + 1.5 + half_depth)
            # Front faces -Y in the kit; turn it to face the street.
            rot = math.pi / 2 if side < 0 else -math.pi / 2
            instance(src, rev, (x, y + width / 2, 0), rot)
            y += width + 1.0

    # Wall across the end of the street (inner face toward the camera).
    W = kit["wall"]
    wall_y = 250.0
    for i in range(-8, 9):
        instance(W, rev, (i * 40.0, wall_y, 0), math.pi)

    # Giant trees: one huge one beyond the Wall, one in a yard by the street, more in the mist.
    T = kit["tree"]
    instance(T, rev, (-60, 360, 0), 0.4)
    instance(T, rev, (95, 430, 0), 2.1)
    instance(T, rev, (-230, 470, 0), 1.0)
    instance(T, rev, (240, 350, 0), 3.0)
    instance(T, rev, (20, 620, 0), 4.2)
    instance(T, rev, (-140, 720, 0), 5.0)
    instance(T, rev, (190, 760, 0), 0.9)
    instance(T, rev, (-48, 195, 0), 1.7)  # inside the Wall, at the end of the street

    # Camera low on the street, looking up toward the Wall.
    cam_data = bpy.data.cameras.new("ReviewCam")
    cam_data.lens = 20
    cam = bpy.data.objects.new("ReviewCam", cam_data)
    rev.objects.link(cam)
    cam.location = (4, -78, 12)
    target = Vector((-2, 200, 72))
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam

    # Cool morning sun from behind the trees (light shafts through the mist).
    sun_data = bpy.data.lights.new("Sun", "SUN")
    sun_data.energy = 4.5
    sun_data.color = (0.92, 0.95, 1.0)
    sun_data.angle = math.radians(2.0)
    sun = bpy.data.objects.new("Sun", sun_data)
    rev.objects.link(sun)
    sun.rotation_euler = (math.radians(52), 0, math.radians(150))

    # World: blue-grey sky, and a volume of mist for depth and shafts.
    world = bpy.data.worlds.new("Misty")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.42, 0.48, 0.56, 1)
    bg.inputs["Strength"].default_value = 0.9

    bpy.ops.mesh.primitive_cube_add(size=1)
    fog = bpy.context.object
    fog.name = "Mist_Volume"
    fog.scale = (2400, 2600, 900)
    fog.location = (0, 300, 430)  # bottom face below the ground, not on it
    for c in list(fog.users_collection):
        c.objects.unlink(fog)
    rev.objects.link(fog)
    fm = bpy.data.materials.new("Mist")
    fm.use_nodes = True
    nt = fm.node_tree
    for n in list(nt.nodes):
        if n.type == "BSDF_PRINCIPLED":
            nt.nodes.remove(n)
    out = nt.nodes["Material Output"]
    vol = nt.nodes.new("ShaderNodeVolumePrincipled")
    vol.inputs["Color"].default_value = (0.70, 0.78, 0.88, 1)
    vol.inputs["Anisotropy"].default_value = 0.55
    # Thicker near the ground: density falls off with height.
    coord = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = -0.5
    mr.inputs["From Max"].default_value = -0.2
    mr.inputs["To Min"].default_value = 0.0032
    mr.inputs["To Max"].default_value = 0.0012
    nt.links.new(coord.outputs["Object"], sep.inputs["Vector"])
    nt.links.new(sep.outputs["Z"], mr.inputs["Value"])
    nt.links.new(mr.outputs["Result"], vol.inputs["Density"])
    nt.links.new(vol.outputs["Volume"], out.inputs["Volume"])
    fog.data.materials.append(fm)
    return rev


def setup_render(scene):
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = SAMPLES
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 4
    scene.cycles.volume_bounces = 1
    scene.cycles.volume_step_rate = 4.0
    scene.render.resolution_x = RES_X
    scene.render.resolution_y = RES_Y
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Base Contrast"
    scene.view_settings.exposure = 0.35
    scene.render.image_settings.file_format = "PNG"


# --------------------------------------------------------------------------
# Export
# --------------------------------------------------------------------------


def export_fbx(obj, path):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.fbx(
        filepath=path,
        use_selection=True,
        object_types={"MESH"},
        axis_forward="-Z",
        axis_up="Y",
        global_scale=1.0,
        apply_unit_scale=True,
        apply_scale_options="FBX_SCALE_NONE",
        use_mesh_modifiers=True,
        mesh_smooth_type="FACE",
        add_leaf_bones=False,
        bake_anim=False,
        path_mode="STRIP",
    )


def main():
    for d in (REVIEW_DIR, EXPORT_DIR, SOURCE_DIR):
        os.makedirs(d, exist_ok=True)
    scene = reset_scene()
    M = make_materials()
    kit_coll = bpy.data.collections.new("District_Kit_v2")
    scene.collection.children.link(kit_coll)

    kit = {
        "house_a": house("AOT_House_A_TwoStorey", M, kit_coll, 28, 22, 2, 11, 45, M["plaster_cream"], M["roof_red"], stone_ground=True, seed=11),
        "house_b": house("AOT_House_B_Jettied", M, kit_coll, 26, 18, 3, 10, 50, M["plaster_ochre"], M["roof_brown"], jetty=1.4, seed=12),
        "house_c": house("AOT_House_C_GableFront", M, kit_coll, 28, 20, 3, 10.5, 55, M["plaster_pale"], M["roof_red"], chimney=(-0.25, 0.28), gable_front=True, seed=13),
        "wall": wall_segment(M, kit_coll),
        "tree": giant_tree(M, kit_coll),
    }

    report = []
    for key, obj in kit.items():
        tris = tri_count(obj)
        dims = obj.dimensions
        report.append((obj.name, tris, tuple(round(v, 1) for v in dims)))
        if tris >= TRI_BUDGET:
            raise SystemExit(f"{obj.name} has {tris} triangles (budget {TRI_BUDGET})")

    for key, obj in kit.items():
        export_fbx(obj, os.path.join(EXPORT_DIR, obj.name + ".fbx"))

    # Kit originals sit at the origin; keep them out of the review render.
    for obj in kit.values():
        obj.hide_render = True
        obj.hide_viewport = True
    build_review(scene, M, kit)
    setup_render(scene)

    if "--no-render" not in sys.argv:
        scene.render.filepath = os.path.join(REVIEW_DIR, "district_kit_v2.png")
        bpy.ops.render.render(write_still=True)

    bpy.context.preferences.filepaths.save_version = 0  # no .blend1 backups in the repo
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SOURCE_DIR, "district_kit_v2.blend"))
    for name, tris, dims in report:
        print(f"{name:28s} {tris:6d} tris  size (x, y, z) = {dims}")


if __name__ == "__main__":
    main()
