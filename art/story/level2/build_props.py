# The hand props of mission 2: a loaf torn in two (Poly Haven's scanned bun, CC0, baked longer and with
# a crumb inside), a demolition charge, and the monitor rolls of the unmarked van on their pallet, in
# ambientCG's papers (CC0).
# Run from the repo root:
#   blender -b --factory-startup -t 2 -P art/story/level2/build_props.py -- game/art/story/level2 <downloads>
import bpy, bmesh, sys, os, math, random
from mathutils import Vector

out, downloads = [os.path.abspath(a) for a in sys.argv[sys.argv.index("--") + 1:][:2]]


def fresh():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, colour=(0.5, 0.5, 0.5), rough=0.6, metal=0.0, picture=None, emit=None):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    p = nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = (*colour, 1)
    p.inputs["Roughness"].default_value = rough
    p.inputs["Metallic"].default_value = metal
    if picture:
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = picture
        mat.node_tree.links.new(tex.outputs["Color"], p.inputs["Base Color"])
    if emit:
        p.inputs["Emission Color"].default_value = (*emit, 1)
        p.inputs["Emission Strength"].default_value = 3.0
    return mat


def picture(path, size=512, tint=(1, 1, 1)):
    image = bpy.data.images.load(path)
    image.scale(size, size)
    px = list(image.pixels)
    for i in range(0, len(px), 4):
        for k in range(3):
            px[i + k] *= tint[k]
    image.pixels = px
    image.pack()
    return image


def save(name):
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), export_format="GLB", export_yup=True,
                              export_image_format="JPEG", export_image_quality=88)


def add(mesh_name, verts, faces, mat, uvs=None, smooth=False):
    me = bpy.data.meshes.new(mesh_name)
    me.from_pydata(verts, [], faces)
    if uvs:
        layer = me.uv_layers.new()
        i = 0
        for f in uvs:
            for uv in f:
                layer.data[i].uv = uv
                i += 1
    for poly in me.polygons:
        poly.use_smooth = smooth
    me.materials.append(mat)
    ob = bpy.data.objects.new(mesh_name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def block(name, size, at, mat, bevel=0.0, turn=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at, rotation=(0, 0, turn))
    ob = bpy.context.object
    ob.name = name
    ob.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        mod = ob.modifiers.new("b", "BEVEL")
        mod.width, mod.segments = bevel, 2
        bpy.ops.object.modifier_apply(modifier="b")
    ob.data.materials.append(mat)
    return ob


def rod(a, b, r, mat, sides=8):
    a, b = Vector(a), Vector(b)
    d = b - a
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=d.length, vertices=sides, location=(a + b) / 2)
    ob = bpy.context.object
    ob.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    ob.data.materials.append(mat)
    return ob


# ------------------------------------------------------------ the loaf

def loaf():
    """Two halves of a country loaf, 24 cm long; each is its own model so that they can be pulled apart."""
    for side, name in ((-1, "loaf_a"), (1, "loaf_b")):
        fresh()
        bpy.ops.import_scene.gltf(filepath=os.path.join(downloads, "polyhaven", "models", "hamburger_buns", "hamburger_buns_1k.gltf"))
        buns = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        buns.sort(key=lambda o: -max(o.dimensions))
        bun = buns[0]
        for o in buns[1:]:
            bpy.data.objects.remove(o)
        bpy.context.view_layer.objects.active = bun
        bun.select_set(True)
        bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        pts = [v.co.copy() for v in bun.data.vertices]
        lo = Vector([min(p[i] for p in pts) for i in range(3)])
        hi = Vector([max(p[i] for p in pts) for i in range(3)])
        mid, size = (lo + hi) / 2, hi - lo
        for v in bun.data.vertices:
            p = v.co - mid
            v.co = Vector((p.x / size.x * 0.25, p.y / size.y * 0.15, p.z / size.z * 0.105))
        # Three slashes across the crust, as a baker cuts them.
        for v in bun.data.vertices:
            if v.co.z > 0:
                for x in (-0.07, 0.0, 0.07):
                    near = abs(v.co.x - x - v.co.y * 0.45)
                    if near < 0.012:
                        v.co.z -= (0.012 - near) * 0.55
        random.seed(3)
        bm = bmesh.new()
        bm.from_mesh(bun.data)
        cut = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0), plane_no=(1, 0, 0),
                                     clear_inner=side > 0, clear_outer=side < 0)
        edges = [e for e in cut["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        filled = bmesh.ops.edgeloop_fill(bm, edges=edges)["faces"]
        inside = bmesh.ops.poke(bm, faces=filled)
        # Torn, not sliced: the crumb stands in and out.
        for v in inside["verts"]:
            v.co.x += -side * 0.008
        parts = bmesh.ops.subdivide_edges(bm, edges=list({e for f in inside["faces"] for e in f.edges}), cuts=3, use_grid_fill=True)
        crumb_faces = [f for f in bm.faces if all(abs(v.co.x) < 0.016 for v in f.verts)]
        for f in crumb_faces:
            for v in f.verts:
                if not any(abs(e.other_vert(v).co.x) > 0.02 for e in v.link_edges):
                    v.co.x += random.uniform(-0.006, 0.006)
        crumb = material("crumb", (0.62, 0.47, 0.27), 0.95)
        bun.data.materials.append(crumb)
        for f in crumb_faces:
            f.material_index = len(bun.data.materials) - 1
        bm.to_mesh(bun.data)
        bm.free()
        # A darker bake than a soft bun's.
        for node in bun.data.materials[0].node_tree.nodes:
            if node.type == "TEX_IMAGE" and "diff" in node.image.name:
                px = list(node.image.pixels)
                for i in range(0, len(px), 4):
                    px[i] *= 0.82
                    px[i + 1] *= 0.66
                    px[i + 2] *= 0.5
                node.image.pixels = px
                node.image.pack()
        save(name)


# ------------------------------------------------------------ the charge

def charge():
    """Four blocks in olive waxed paper taped in a pack, a clockwork timer, a red lamp and two leads."""
    fresh()
    paper = material("wrap", picture=picture(os.path.join(downloads, "ambientcg", "Paper004", "Paper004_1K-JPG_Color.jpg"), 256, (0.46, 0.5, 0.27)), rough=0.75)
    tape = material("tape", (0.045, 0.05, 0.04), 0.4)
    steel = material("steel", (0.25, 0.25, 0.24), 0.35, 1.0)
    dial = material("dial", (0.7, 0.68, 0.6), 0.5)
    lamp = material("lamp", (0.4, 0.01, 0.0), 0.3, emit=(1.0, 0.05, 0.02))
    wires = [material("red", (0.35, 0.02, 0.01), 0.4), material("black", (0.01, 0.01, 0.01), 0.4)]
    ochre = material("print", (0.35, 0.25, 0.05), 0.7)
    for i in range(2):
        for j in range(2):
            x, z = (i - 0.5) * 0.105, (j - 0.5) * 0.058
            block("bar", (0.1, 0.055, 0.053), (0, x * 0 + (j - 0.5) * 0.058, (i - 0.5) * 0.105), paper, 0.006)
    for o in list(bpy.context.scene.objects):
        o.scale = (2.5, 1, 1)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.transform_apply(scale=True)
    for x in (-0.075, 0.075):
        block("band", (0.03, 0.121, 0.218), (x, 0, 0), tape, 0.004)
        block("mark", (0.026, 0.002, 0.03), (x * 0.35, -0.0585, 0.055), ochre)
    block("case", (0.085, 0.035, 0.085), (0, -0.075, 0.0), steel, 0.006)
    rod((0, -0.094, 0.0), (0, -0.098, 0.0), 0.031, dial, 24)
    rod((0, -0.098, 0.0), (0.012, -0.099, 0.018), 0.0022, wires[1])
    rod((0, -0.098, 0.0), (-0.017, -0.099, 0.002), 0.0018, wires[1])
    rod((0.03, -0.093, 0.032), (0.03, -0.101, 0.032), 0.006, lamp, 12)
    for k, mat in enumerate(wires):
        side = -1 if k == 0 else 1
        path = [(side * 0.04, -0.08, 0.02), (side * 0.085, -0.095, 0.06), (side * 0.12, -0.075, 0.03), (side * 0.11, -0.06, -0.03)]
        for a, b in zip(path, path[1:]):
            rod(a, b, 0.0045, mat)
    save("charge")


# ------------------------------------------------------------ the monitor rolls

def roll(at, turn, radius, long, outer, ends, core):
    """A roll lying on its side: the wrapper round it, the wound paper showing at both ends, the card core."""
    sides = 40
    xf = lambda p: Vector((p[0] * math.cos(turn) - p[1] * math.sin(turn), p[0] * math.sin(turn) + p[1] * math.cos(turn), p[2])) + Vector(at)
    verts, faces, uvs = [], [], []
    for i in range(sides + 1):
        a = i / sides * math.tau
        for x in (-long / 2, long / 2):
            verts.append(xf((x, math.cos(a) * radius, math.sin(a) * radius)))
    for i in range(sides):
        k = i * 2
        faces.append((k, k + 2, k + 3, k + 1))
        u0, u1 = i / sides * 3, (i + 1) / sides * 3
        uvs.append([(u0, 0), (u1, 0), (u1, 1), (u0, 1)])
    add("wrap", verts, faces, outer, uvs, True)
    for end in (-1, 1):
        x = end * long / 2
        rings = [radius, radius * 0.93, radius * 0.6, radius * 0.22, radius * 0.16]
        verts, faces = [], []
        for r_index, r in enumerate(rings):
            off = [0.0, -0.012, -0.008, -0.014, -0.05][r_index]
            for i in range(sides):
                a = i / sides * math.tau
                verts.append(xf((x + end * off, math.cos(a) * r, math.sin(a) * r)))
        for r_index in range(len(rings) - 1):
            for i in range(sides):
                a = r_index * sides + i
                b = r_index * sides + (i + 1) % sides
                f = (a, b, b + sides, a + sides)
                faces.append(f if end > 0 else f[::-1])
        add("end", verts, faces, ends)
        # The layers of the winding.
        for k in range(14):
            r = radius * (0.26 + 0.64 * k / 14 + random.uniform(-0.01, 0.01))
            ring = [xf((x + end * (-0.0115 + random.uniform(0, 0.004)), math.cos(i / sides * math.tau) * r, math.sin(i / sides * math.tau) * r)) for i in range(sides)]
            ring2 = [xf((x + end * -0.011, math.cos(i / sides * math.tau) * (r + 0.006), math.sin(i / sides * math.tau) * (r + 0.006))) for i in range(sides)]
            faces = [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)]
            add("layer", ring + ring2, faces if end > 0 else [f[::-1] for f in faces], core)


def rolls():
    fresh()
    random.seed(8)
    kraft = material("kraft", picture=picture(os.path.join(downloads, "ambientcg", "Paper004", "Paper004_1K-JPG_Color.jpg")), rough=0.8)
    white = material("paper", picture=picture(os.path.join(downloads, "ambientcg", "Paper003", "Paper003_1K-JPG_Color.jpg")), rough=0.85)
    ring = material("winding", (0.36, 0.33, 0.27), 0.9)
    wood = material("wood", picture=picture(os.path.join(downloads, "ambientcg", "Wood027", "Wood027_1K-JPG_Color.jpg"), 256), rough=0.85)
    # The pallet.
    for y in (-0.55, -0.27, 0.0, 0.27, 0.55):
        block("plank", (1.5, 0.14, 0.025), (0, y, 0.135), wood, 0.004, random.uniform(-0.015, 0.015))
    for x in (-0.66, 0.0, 0.66):
        block("bearer", (0.1, 1.24, 0.09), (x, 0, 0.075), wood, 0.006)
        block("foot", (0.14, 1.24, 0.025), (x, 0, 0.017), wood, 0.004)
    base = 0.148
    for k, (y, outer) in enumerate(((-0.4, kraft), (0.03, white), (0.45, kraft))):
        roll((random.uniform(-0.04, 0.04), y, base + 0.21), random.uniform(-0.04, 0.04), 0.21, 1.15, outer, white, ring)
    for y, outer in ((-0.19, white), (0.24, kraft)):
        roll((random.uniform(-0.08, 0.08), y, base + 0.575), random.uniform(-0.06, 0.06), 0.21, 1.1, outer, white, ring)
    save("rolls")


loaf()
charge()
rolls()
