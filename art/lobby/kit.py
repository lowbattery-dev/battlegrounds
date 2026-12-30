"""Building blocks for the boathouse (hall.py): materials by name, simple shapes, tubes, scans.

Everything is given in the game's coordinates (x right, y up, z toward the camera); to_b() turns them
into Blender's. A material is a row in MATERIALS: the surface's pictures, how large one repeat is, its
tint, and the few things the game's shader needs to know about it."""
import math
import os
import random

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector, noise as Noise

ROOT = r"C:/projects/BattleGrounds"
DOWN = ROOT + "/downloads"
PH = DOWN + "/polyhaven"

random.seed(7)


def to_b(x, y=None, z=None):
    if y is None:
        x, y, z = x
    return Vector((x, -z, y))


def surface(name, short=""):
    """The three pictures of a downloaded surface, whatever it is called."""
    folder = PH + "/textures/" + name
    if not os.path.isdir(folder):
        folder = DOWN + "/ambientcg/" + name
    files = os.listdir(folder)

    def find(*keys):
        for key in keys:
            for f in files:
                if key in f.lower() and f.lower().endswith(".jpg"):
                    return folder + "/" + f
        return ""

    return {"albedo": find("_diff", "_color"), "normal": find("_nor_gl", "_nor", "_normalgl"),
            "orm": find("_arm"), "rough_map": find("_roughness")}


MATERIALS = {}


def material(name, pictures=None, tile=1.0, tint=(1, 1, 1), rough=1.0, metal=0.0, emit=0.0, **extra):
    row = {"tile": tile, "tint": list(tint), "rough": rough, "metal": metal, "emit": emit}
    row.update(pictures or {})
    row.update(extra)
    MATERIALS[name] = row


def average(path):
    img = bpy.data.images.load(path, check_existing=True)
    w, h = img.size
    small = img.copy()
    small.scale(32, 32)
    px = np.array(small.pixels[:], dtype=np.float32).reshape(-1, 4)
    bpy.data.images.remove(small)
    c = px[:, :3].mean(axis=0)
    # sRGB to linear.
    return [float(v) ** 2.2 for v in c]


def bpy_material(name):
    """The Blender stand-in: a flat colour of the right brightness, so bounced light has its colour."""
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    row = MATERIALS[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    base = average(row["albedo"]) if row.get("albedo") else [1, 1, 1]
    colour = [base[i] * row["tint"][i] for i in range(3)]
    bsdf.inputs["Base Color"].default_value = (*colour, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.8
    bsdf.inputs["Specular IOR Level"].default_value = 0.0
    return mat


def link(obj, group):
    bpy.context.scene.collection.objects.link(obj)
    obj["group"] = group
    return obj


def mesh_object(name, verts, faces, mat, group, smooth=False, uvs=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([to_b(v) for v in verts], [], faces)
    me.update()
    me.materials.append(bpy_material(mat))
    obj = link(bpy.data.objects.new(name, me), group)
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
    if uvs:
        layer = me.uv_layers.new(name="UVMap")
        for p in me.polygons:
            for li in p.loop_indices:
                layer.data[li].uv = uvs[me.loops[li].vertex_index]
    else:
        box_uv(obj, MATERIALS[mat]["tile"])
    return obj


def box_uv(obj, tile):
    """Texture coordinates from the world, by the side each face looks to."""
    me = obj.data
    layer = me.uv_layers.get("UVMap") or me.uv_layers.new(name="UVMap")
    mw = obj.matrix_world
    turn = mw.to_3x3()
    for p in me.polygons:
        n = turn @ p.normal
        axis = max(range(3), key=lambda i: abs(n[i]))
        for li in p.loop_indices:
            co = mw @ me.vertices[me.loops[li].vertex_index].co
            if axis == 2:
                uv = (co.x, co.y)
            elif axis == 1:
                uv = (co.x, co.z)
            else:
                uv = (co.y, co.z)
            layer.data[li].uv = (uv[0] / tile, uv[1] / tile)


def grid(name, origin, across, up, nx, ny, mat, group, bump=0.0, smooth=False):
    """A flat sheet from "origin", spanned by two edges; bump pushes it in and out like old stone."""
    o, a, b = Vector(origin), Vector(across), Vector(up)
    n = a.cross(b).normalized()
    verts = []
    for j in range(ny + 1):
        for i in range(nx + 1):
            p = o + a * (i / nx) + b * (j / ny)
            if bump and 0 < i < nx and 0 < j < ny:
                p += n * Noise.noise(p * 2.1) * bump
            verts.append(tuple(p))
    faces = []
    for j in range(ny):
        for i in range(nx):
            k = j * (nx + 1) + i
            faces.append((k, k + 1, k + nx + 2, k + nx + 1))
    return mesh_object(name, verts, faces, mat, group, smooth)


def box(name, centre, size, mat, group, bevel=0.0, turn=0.0, tilt=(0.0, 0.0), cut=0.0):
    """A block. "turn" is about the upright, "cut" splits faces longer than this (for vertex light)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= size[0]
        v.co.y *= size[2]
        v.co.z *= size[1]
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=2, affect="EDGES", profile=0.5)
    if cut:
        for _ in range(5):
            long = [e for e in bm.edges if e.calc_length() > cut]
            if not long:
                break
            bmesh.ops.subdivide_edges(bm, edges=long, cuts=1, use_grid_fill=True)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(bpy_material(mat))
    obj = link(bpy.data.objects.new(name, me), group)
    obj.location = to_b(centre)
    obj.rotation_euler = (tilt[0], -tilt[1], turn)
    bpy.context.view_layer.update()
    box_uv(obj, MATERIALS[mat]["tile"])
    return obj


def tube(name, points, radius, mat, group, sides=8, closed=False, radii=None, caps=True):
    """A round bar along a line of points: pipes, rails, ropes, cables."""
    pts = [Vector(p) for p in points]
    n = len(pts)
    verts, faces, uvs = [], [], []
    normal = None
    length = 0.0
    tile = MATERIALS[mat]["tile"]
    for i in range(n):
        ahead = pts[(i + 1) % n] - pts[i] if (closed or i < n - 1) else pts[i] - pts[i - 1]
        behind = pts[i] - pts[i - 1] if (closed or i > 0) else ahead
        tangent = (ahead.normalized() + behind.normalized()).normalized()
        if normal is None:
            normal = tangent.orthogonal().normalized()
        normal = (normal - tangent * normal.dot(tangent)).normalized()
        side = tangent.cross(normal)
        if i:
            length += (pts[i] - pts[i - 1]).length
        r = radii[i] if radii else radius
        for k in range(sides + 1):
            a = k / sides * math.tau
            verts.append(tuple(pts[i] + (normal * math.cos(a) + side * math.sin(a)) * r))
            uvs.append((k / sides * math.tau * radius / tile, length / tile))
    rings = n if closed else n - 1
    for i in range(rings):
        j = (i + 1) % n
        for k in range(sides):
            a, b = i * (sides + 1) + k, j * (sides + 1) + k
            faces.append((a, a + 1, b + 1, b))
    if caps and not closed:
        faces.append(tuple(range(sides))[::-1])
        faces.append(tuple((n - 1) * (sides + 1) + k for k in range(sides)))
    return mesh_object(name, verts, faces, mat, group, True, uvs)


def arc(centre, radius, a0, a1, count, plane="xz"):
    out = []
    for i in range(count + 1):
        a = a0 + (a1 - a0) * i / count
        c, s = math.cos(a) * radius, math.sin(a) * radius
        d = {"xz": (c, 0, s), "xy": (c, s, 0), "yz": (0, c, s)}[plane]
        out.append(tuple(Vector(centre) + Vector(d)))
    return out


def rope_coil(name, at, radius, turns, thick, mat="rope", group="props", upright=False):
    """A coil of laid rope: three strands twisted round the coil's line."""
    steps = int(turns * 64)
    line = []
    for i in range(steps + 1):
        t = i / steps
        a = t * turns * math.tau
        r = radius * (1.0 - 0.18 * t) + Noise.noise(Vector((a * 0.7, 0.3, 0))) * thick
        rise = t * turns * thick * 0.55 + Noise.noise(Vector((0.1, a * 0.9, 0))) * thick * 0.6
        if upright:
            line.append(Vector(at) + Vector((math.cos(a) * r, math.sin(a) * r * 1.25, rise)))
        else:
            line.append(Vector(at) + Vector((math.cos(a) * r, thick + rise, math.sin(a) * r)))
    rope(name, line, thick, mat, group)


def rope(name, line, thick, mat="rope", group="props"):
    line = [Vector(p) for p in line]
    # Finer steps, so the lay of the strands stays round.
    fine = []
    for i in range(len(line) - 1):
        count = max(int((line[i + 1] - line[i]).length / (thick * 0.9)), 1)
        for k in range(count):
            fine.append(line[i].lerp(line[i + 1], k / count))
    fine.append(line[-1])
    for strand in range(3):
        pts, length = [], 0.0
        for i, p in enumerate(fine):
            if i:
                length += (p - fine[i - 1]).length
            ahead = (fine[min(i + 1, len(fine) - 1)] - fine[max(i - 1, 0)]).normalized()
            side = ahead.orthogonal().normalized()
            up = ahead.cross(side)
            a = length / (thick * 7.0) * math.tau + strand * math.tau / 3
            pts.append(p + (side * math.cos(a) + up * math.sin(a)) * thick * 0.48)
        tube(name, pts, thick * 0.6, mat, group, sides=5, caps=False)


def chain(name, line, link_len, mat="chain", group="props"):
    pts = [Vector(p) for p in line]
    walked, i, seg = 0.0, 0, 0
    while seg < len(pts) - 1:
        d = pts[seg + 1] - pts[seg]
        if walked > d.length:
            walked -= d.length
            seg += 1
            continue
        t = d.normalized()
        c = pts[seg] + t * walked
        side = t.orthogonal().normalized()
        if i % 2:
            side = t.cross(side).normalized()
        ring = []
        for k in range(10):
            a = k / 10 * math.tau
            ring.append(c + t * math.cos(a) * link_len * 0.62 + side * math.sin(a) * link_len * 0.36)
        tube(name, ring, link_len * 0.13, mat, group, sides=5, closed=True)
        walked += link_len * 0.82
        i += 1


def revolve(name, centre, profile, mat, group, sides=24, smooth=True):
    """A turned shape: profile is (radius, height) from the bottom up."""
    verts, faces = [], []
    for r, y in profile:
        for k in range(sides):
            a = k / sides * math.tau
            verts.append((centre[0] + math.cos(a) * r, centre[1] + y, centre[2] + math.sin(a) * r))
    for i in range(len(profile) - 1):
        for k in range(sides):
            a = i * sides + k
            b = i * sides + (k + 1) % sides
            faces.append((a, a + sides, b + sides, b))
    return mesh_object(name, verts, faces, mat, group, smooth)


def scan(model, at, turn=0.0, scale=1.0, group="props", keep=5000, tilt=(0.0, 0.0), only=None):
    """A photographed object from Poly Haven, stood with its own foot on "at"."""
    folder = PH + "/models/" + model
    path = folder + "/" + next(f for f in os.listdir(folder) if f.endswith(".gltf"))
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    bpy.context.view_layer.update()
    parts = [o for o in new if o.type == "MESH" and (only is None or any(s in o.name for s in only))]
    for o in parts:
        world = o.matrix_world.copy()
        o.parent = None
        o.data = o.data.copy()
        o.data.transform(world)
        o.matrix_world = Matrix.Identity(4)
    for o in new:
        if o not in parts:
            bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    if len(parts) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj["group"] = group
    me = obj.data
    if me.uv_layers:
        me.uv_layers[0].name = "UVMap"
        while len(me.uv_layers) > 1:
            me.uv_layers.remove(me.uv_layers[1])
    while me.color_attributes:
        me.color_attributes.remove(me.color_attributes[0])
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    if tris > keep:
        mod = obj.modifiers.new("less", "DECIMATE")
        mod.ratio = keep / tris
        bpy.ops.object.modifier_apply(modifier="less")
        me = obj.data
    for i, slot in enumerate(me.materials):
        name = slot.name.split(".")[0]
        if name not in MATERIALS:
            _scan_material(name, folder + "/textures")
        me.materials[i] = bpy_material(name)
    co = np.array([v.co[:] for v in me.vertices])
    low = co.min(axis=0)
    mid = (co.max(axis=0) + low) / 2
    me.transform(Matrix.Translation((-mid[0], -mid[1], -low[2])))
    obj.location = to_b(at)
    obj.rotation_euler = (tilt[0], tilt[1], turn)
    obj.scale = (scale, scale, scale)
    bpy.context.view_layer.update()
    return obj


def _scan_material(name, folder):
    files = os.listdir(folder)

    def find(stem, *keys):
        for key in keys:
            for f in files:
                if f.startswith(stem + "_" + key):
                    return folder + "/" + f
        return ""

    stem = name
    if not find(stem, "diff"):
        stem = os.path.commonprefix(files).rstrip("_")
    pictures = {"albedo": find(stem, "diff"), "normal": find(stem, "nor_gl"), "orm": find(stem, "arm"),
                "rough_map": find(stem, "rough"), "glow": find(stem, "emissive")}
    emit = 0.0
    if pictures["glow"]:
        emit = 3.0
    if name.endswith("_glass") or name.endswith("_light"):
        material(name, pictures, emit=2.2 if "lamp" in name or "light" in name else 0.0, rough=0.25,
                 tint=(1.0, 0.82, 0.55) if "lamp" in name or "light" in name else (0.5, 0.55, 0.6))
    else:
        material(name, pictures, emit=emit)
