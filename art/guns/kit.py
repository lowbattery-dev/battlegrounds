"""The gun kit: what every gun script in this folder is built from.

Gun space in Blender: x right, y towards the muzzle, z up, in metres. The origin is where the trigger finger rests.
Shapes are made with the functions below, given a material, and put into named parts (body, magazine, bolt ...).
finish() unwraps everything into one texture, bakes colour, normal and roughness from photo materials with worn
edges and dirt in the corners, and writes the model for the game.

Run a gun:  blender -b --factory-startup -t 3 -P art/guns/ak47.py -- [--preview only] [--size 2048]
"""
import bpy, bmesh, math, os, sys, json, time
import numpy as np
from bpy_extras.mesh_utils import mesh_linked_uv_islands
from mathutils import Vector, Matrix, Quaternion

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SOURCES = os.path.join(ROOT, "downloads")
# The game folder to write into. Helpers who work on a copy of the game set GAME to theirs.
GAME = os.environ.get("GAME", os.path.join(ROOT, "game"))
OUT = os.path.join(GAME, "weapons", "models")
WORK = os.path.join(GAME, "..", "build", "guns")
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if "--calm" in ARGS and os.name == "nt":
    # A long queue of bakes gives way to whatever else the PC is doing.
    import ctypes
    ctypes.windll.kernel32.GetCurrentProcess.restype = ctypes.c_void_p
    ctypes.windll.kernel32.SetPriorityClass(ctypes.c_void_p(ctypes.windll.kernel32.GetCurrentProcess()), 0x00004000)


def option(name, default=None):
    return ARGS[ARGS.index(name) + 1] if name in ARGS else default


# ------------------------------------------------------------------ shapes

def _object(name, bm):
    mesh = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    return bpy.data.objects.new(name, mesh)


def prism(profile, half, x=0.0, name="prism"):
    """A side profile of (y, z) points, given thickness along x."""
    bm = bmesh.new()
    left = [bm.verts.new((x - half, y, z)) for y, z in profile]
    right = [bm.verts.new((x + half, y, z)) for y, z in profile]
    bm.faces.new(left)
    bm.faces.new(right)
    for i in range(len(profile)):
        j = (i + 1) % len(profile)
        bm.faces.new((left[i], left[j], right[j], right[i]))
    return _object(name, bm)


def loft(rings, caps=True, name="loft"):
    """Skin a row of rings that all have the same number of points."""
    bm = bmesh.new()
    rows = [[bm.verts.new(p) for p in ring] for ring in rings]
    n = len(rows[0])
    for a, b in zip(rows, rows[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if caps:
        bm.faces.new(rows[0])
        bm.faces.new(rows[-1])
    return _object(name, bm)


def oval(centre, half_x, half_z, y=None, n=24, power=2.0, tilt=0.0):
    """A ring across the gun: round at power 2, towards a rounded box at 4 and more. tilt leans it back, in degrees."""
    cx, cy, cz = centre
    points = []
    for i in range(n):
        a = math.tau * i / n
        c, s = math.cos(a), math.sin(a)
        px = half_x * math.copysign(abs(c) ** (2.0 / power), c)
        pz = half_z * math.copysign(abs(s) ** (2.0 / power), s)
        t = math.radians(tilt)
        points.append((cx + px, cy - pz * math.sin(t), cz + pz * math.cos(t)))
    return points


def box(centre, size, turn=(0, 0, 0), name="box"):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    obj = _object(name, bm)
    obj.matrix_world = Matrix.Translation(centre) @ Matrix.Rotation(math.radians(turn[0]), 4, "X") @ Matrix.Rotation(math.radians(turn[1]), 4, "Y") @ Matrix.Rotation(math.radians(turn[2]), 4, "Z")
    return _bake_place(obj)


def lathe(axis_from, axis_to, profile, n=28, name="lathe"):
    """Turned on a lathe: profile is (distance along the axis in metres, radius) pairs."""
    a, b = Vector(axis_from), Vector(axis_to)
    along = (b - a).normalized()
    u = along.orthogonal().normalized()
    v = along.cross(u)
    rings = []
    for d, r in profile:
        c = a + along * d
        r = max(r, 0.00005)
        rings.append([tuple(c + (u * math.cos(math.tau * i / n) + v * math.sin(math.tau * i / n)) * r) for i in range(n)])
    return loft(rings, name=name)


def rod(a, b, r, r2=None, n=24, name="rod"):
    length = (Vector(b) - Vector(a)).length
    return lathe(a, b, [(0, r), (length, r2 if r2 is not None else r)], n, name)


def pipe(a, b, outer, inner, n=28, depth=None, name="pipe"):
    """A tube with a hole in the far end, like a muzzle."""
    length = (Vector(b) - Vector(a)).length
    depth = depth or length * 0.6
    return lathe(a, b, [(0, outer), (length, outer), (length, inner), (length - depth, inner)], n, name)


def sweep(path, section, up=(1, 0, 0), name="sweep", closed_ends=True):
    """Push a flat section of (side, height) points along a path. "up" is the direction "side" points."""
    pts = [Vector(p) for p in path]
    rings = []
    side = Vector(up).normalized()
    for i, p in enumerate(pts):
        along = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        s = (side - along * side.dot(along)).normalized()
        h = s.cross(along)
        rings.append([tuple(p + s * a + h * b) for a, b in section])
    return loft(rings, caps=closed_ends, name=name)


def arc(centre, radius, start, end, n=12):
    """Points of a circle in the side view (y, z), angles in degrees from forward, counting up."""
    return [(centre[0] + radius * math.cos(math.radians(start + (end - start) * i / (n - 1))),
             centre[1] + radius * math.sin(math.radians(start + (end - start) * i / (n - 1)))) for i in range(n)]


def smooth_path(points, steps=6):
    """A soft curve through (y, z) or (x, y, z) points."""
    pts = [Vector(p) for p in points]
    out = []
    for i in range(len(pts) - 1):
        p0, p1, p2, p3 = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for s in range(steps):
            t = s / steps
            out.append(tuple(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3)))
    out.append(tuple(pts[-1]))
    return out


def ears(centre, radius, thick, wide, start, end, n=22, name="ears"):
    """A band bent round the sight line: sight hoods and ears. Angles in degrees, 90 is up."""
    cx, cy, cz = centre
    path = [(cx + radius * math.cos(math.radians(start + (end - start) * i / (n - 1))), cy, cz + radius * math.sin(math.radians(start + (end - start) * i / (n - 1)))) for i in range(n)]
    return sweep(path, [(-wide / 2, -thick / 2), (wide / 2, -thick / 2), (wide / 2, thick / 2), (-wide / 2, thick / 2)], up=(0, 1, 0), name=name)


def text(words, at, height, facing=(-1, 0, 0), along=(0, 1, 0), depth=0.0002, name="text"):
    """Letters lying on a surface: stamped or painted markings."""
    curve = bpy.data.curves.new(name, "FONT")
    curve.body = words
    curve.size = height
    curve.align_x, curve.align_y = "CENTER", "CENTER"
    # Only the front faces: the letters are thinner than a hair, and their sides would cost hundreds of triangles.
    curve.dimensions, curve.fill_mode = "2D", "FRONT"
    curve.resolution_u = 1
    letters = bpy.data.objects.new(name, curve)
    x, z = Vector(along).normalized(), Vector(facing).normalized()
    obj = bpy.data.objects.new(name, _worked(letters))
    bpy.data.objects.remove(letters)
    obj.data.transform(Matrix.Translation(Vector(at) + z * depth) @ Matrix((x, z.cross(x), z)).transposed().to_4x4())
    return obj


def spring(a, b, radius, wire, turns, name="spring"):
    a, b = Vector(a), Vector(b)
    along = b - a
    u = along.orthogonal().normalized()
    v = along.normalized().cross(u)
    path = [tuple(a + along * t + (u * math.cos(math.tau * turns * t) + v * math.sin(math.tau * turns * t)) * radius) for t in np.linspace(0, 1, int(turns * 12) + 1)]
    return sweep(path, [(wire * math.cos(math.tau * i / 6), wire * math.sin(math.tau * i / 6)) for i in range(6)], up=tuple(u), name=name)


# ------------------------------------------------------------------ working on shapes

def _only(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def _bake_place(obj):
    obj.data.transform(obj.matrix_world)
    obj.matrix_world = Matrix.Identity(4)
    return obj


def _worked(obj, helpers=()):
    """The mesh of obj after its modifiers. Done on a bench of its own: in the full scene Blender would
    look over every other object each time, which made long scripts crawl."""
    bench = bpy.data.scenes.get("bench") or bpy.data.scenes.new("bench")
    for one in (obj, *helpers):
        bench.collection.objects.link(one)
    layer = bench.view_layers[0]
    layer.update()
    graph = layer.depsgraph
    graph.update()
    mesh = bpy.data.meshes.new_from_object(obj.evaluated_get(graph))
    for one in (obj, *helpers):
        bench.collection.objects.unlink(one)
    return mesh


def _swap(obj, mesh):
    old = obj.data
    obj.modifiers.clear()
    obj.data = mesh
    if old.users == 0 and isinstance(old, bpy.types.Mesh):
        bpy.data.meshes.remove(old)
    return obj


def move(obj, by):
    obj.data.transform(Matrix.Translation(by))
    return obj


def turn(obj, degrees, axis="X", about=(0, 0, 0)):
    c = Vector(about)
    obj.data.transform(Matrix.Translation(c) @ Matrix.Rotation(math.radians(degrees), 4, axis) @ Matrix.Translation(-c))
    return obj


def mirror(obj):
    """A copy on the other side of the gun."""
    copy = obj.copy()
    copy.data = obj.data.copy()
    copy.data.transform(Matrix.Scale(-1, 4, (1, 0, 0)))
    copy.data.flip_normals()
    return copy


def _combine(obj, others, operation):
    before = len(obj.data.vertices)
    for solver in ("MANIFOLD", "EXACT"):
        for other in others:
            m = obj.modifiers.new("combine", "BOOLEAN")
            m.operation, m.object, m.solver = operation, other, solver
        mesh = _worked(obj, others)
        obj.modifiers.clear()
        # The quick solver gives up on shapes that are not watertight; the thorough one copes.
        if len(mesh.vertices) > 0 and (len(mesh.vertices) != before or operation == "UNION"):
            break
    _swap(obj, mesh)
    for other in others:
        bpy.data.objects.remove(other)
    return obj


def cut(obj, *cutters):
    """Take shapes away. The cutters are used up."""
    return _combine(obj, cutters, "DIFFERENCE")


def merge(obj, *others):
    """Weld shapes into one skin, so bevels run round the joint."""
    return _combine(obj, others, "UNION")


def bevel(obj, width=0.0006, segments=2, angle=32):
    """Break the edges. Real metal has no perfectly sharp corner, and the bevel is what catches the light."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    # Cuts leave stray points along straight edges, which would stop the bevel short.
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00002)
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(0.4), verts=bm.verts, edges=bm.edges)
    limit = math.radians(angle)
    sharp = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > limit]
    if sharp:
        bmesh.ops.bevel(bm, geom=sharp, offset=width, offset_type="OFFSET", segments=segments, profile=0.5, affect="EDGES", clamp_overlap=True)
    bm.to_mesh(obj.data)
    bm.free()
    return obj


# ------------------------------------------------------------------ materials

def _photo(folder, name, kind, colour=True):
    if folder == "ph":
        path = os.path.join(SOURCES, "polyhaven", "textures", name, f"{name}_{kind}.jpg")
    else:
        path = os.path.join(SOURCES, "ambientcg", name, f"{name}_1K-JPG_{kind}.jpg")
    image = bpy.data.images.load(path, check_existing=True)
    image.colorspace_settings.name = "sRGB" if colour else "Non-Color"
    return image


# name: photo colour, photo normal, photo roughness, metres per tile, base colour, how much of the photo's own colour,
# metal, roughness low/high, worn colour, worn metal, worn roughness, how much wears, normal strength, grain runs along the gun
SURFACES = {
    "steel": dict(photo="Metal009", metres=0.12, base=(0.128, 0.132, 0.140), own=0.18, metal=0.9, rough=(0.30, 0.56), worn=(0.52, 0.52, 0.53), worn_metal=1.0, worn_rough=0.28, wear=1.0, bump=0.25),
    "steel_grey": dict(photo="Metal009", metres=0.12, base=(0.21, 0.215, 0.225), own=0.2, metal=0.95, rough=(0.30, 0.54), worn=(0.58, 0.58, 0.58), worn_metal=1.0, worn_rough=0.26, wear=0.9, bump=0.25),
    "bright": dict(photo="Metal009", metres=0.10, base=(0.42, 0.42, 0.42), own=0.4, metal=1.0, rough=(0.22, 0.42), worn=(0.6, 0.6, 0.6), worn_metal=1.0, worn_rough=0.2, wear=0.5, bump=0.3),
    "paint_black": dict(photo="Plastic012A", metres=0.16, base=(0.042, 0.043, 0.046), own=0.15, metal=0.0, rough=(0.38, 0.58), worn=(0.33, 0.33, 0.34), worn_metal=1.0, worn_rough=0.32, wear=1.1, bump=0.12),
    "paint_olive": dict(photo="Plastic012A", metres=0.16, base=(0.115, 0.125, 0.07), own=0.1, metal=0.0, rough=(0.5, 0.7), worn=(0.3, 0.3, 0.29), worn_metal=1.0, worn_rough=0.35, wear=1.1, bump=0.12),
    "polymer": dict(photo="Plastic012A", metres=0.09, base=(0.040, 0.041, 0.044), own=0.15, metal=0.0, rough=(0.44, 0.66), worn=(0.13, 0.13, 0.135), worn_metal=0.0, worn_rough=0.42, wear=0.8, bump=0.5),
    "polymer_green": dict(photo="Plastic012A", metres=0.09, base=(0.085, 0.1, 0.06), own=0.1, metal=0.0, rough=(0.5, 0.72), worn=(0.19, 0.2, 0.14), worn_metal=0.0, worn_rough=0.42, wear=0.8, bump=0.5),
    "polymer_tan": dict(photo="Plastic012A", metres=0.09, base=(0.36, 0.27, 0.165), own=0.1, metal=0.0, rough=(0.5, 0.72), worn=(0.5, 0.42, 0.3), worn_metal=0.0, worn_rough=0.42, wear=0.8, bump=0.5),
    "bakelite": dict(photo="Plastic012A", metres=0.14, base=(0.2, 0.045, 0.018), own=0.05, metal=0.0, rough=(0.22, 0.42), worn=(0.33, 0.12, 0.05), worn_metal=0.0, worn_rough=0.3, wear=0.7, bump=0.1),
    "wood": dict(photo="Wood026", metres=0.30, base=(0.62, 0.42, 0.27), own=1.0, metal=0.0, rough=(0.36, 0.6), worn=(0.5, 0.33, 0.2), worn_metal=0.0, worn_rough=0.5, wear=0.7, bump=0.6, grain=True),
    "wood_dark": dict(photo="Wood027", metres=0.30, base=(0.75, 0.66, 0.58), own=1.0, metal=0.0, rough=(0.34, 0.58), worn=(0.3, 0.18, 0.1), worn_metal=0.0, worn_rough=0.5, wear=0.7, bump=0.6, grain=True),
    "wood_grip": dict(photo="Wood027", metres=0.30, base=(0.75, 0.66, 0.58), own=1.0, metal=0.0, rough=(0.34, 0.58), worn=(0.3, 0.18, 0.1), worn_metal=0.0, worn_rough=0.5, wear=0.7, bump=0.6, grain="down"),
    "rubber": dict(photo="Plastic012A", metres=0.06, base=(0.02, 0.02, 0.02), own=0.05, metal=0.0, rough=(0.75, 0.9), worn=(0.07, 0.07, 0.07), worn_metal=0.0, worn_rough=0.8, wear=0.6, bump=0.7),
    "brass": dict(photo="Metal048B", metres=0.10, base=(0.72, 0.5, 0.2), own=0.3, metal=1.0, rough=(0.2, 0.4), worn=(0.85, 0.68, 0.36), worn_metal=1.0, worn_rough=0.2, wear=0.4, bump=0.1),
    "copper": dict(photo="Metal048B", metres=0.10, base=(0.62, 0.27, 0.13), own=0.2, metal=1.0, rough=(0.25, 0.45), worn=(0.8, 0.45, 0.28), worn_metal=1.0, worn_rough=0.25, wear=0.4, bump=0.1),
    "cloth": dict(photo="Fabric066", metres=0.10, base=(0.26, 0.24, 0.15), own=0.5, metal=0.0, rough=(0.85, 0.98), worn=(0.4, 0.37, 0.26), worn_metal=0.0, worn_rough=0.95, wear=0.5, bump=1.0),
    "dark": dict(photo="Plastic012A", metres=0.1, base=(0.006, 0.006, 0.007), own=0.0, metal=0.0, rough=(0.85, 0.95), worn=(0.01, 0.01, 0.01), worn_metal=0.0, worn_rough=0.9, wear=0.0, bump=0.0),
    "white_paint": dict(photo="Plastic012A", metres=0.1, base=(0.62, 0.61, 0.57), own=0.1, metal=0.0, rough=(0.5, 0.7), worn=(0.3, 0.3, 0.29), worn_metal=0.0, worn_rough=0.6, wear=0.3, bump=0.0),
    "red_paint": dict(photo="Plastic012A", metres=0.1, base=(0.45, 0.035, 0.025), own=0.1, metal=0.0, rough=(0.45, 0.65), worn=(0.3, 0.1, 0.08), worn_metal=0.0, worn_rough=0.6, wear=0.3, bump=0.0),
    "glass": dict(photo="Fingerprints006", metres=0.08, base=(0.02, 0.035, 0.05), own=0.0, metal=0.6, rough=(0.04, 0.16), worn=(0.1, 0.12, 0.14), worn_metal=0.5, worn_rough=0.1, wear=0.0, bump=0.0),
}


# The same surfaces with a pattern cut or moulded into them, for grips and knobs. Pitch in metres.
for _name in ("polymer", "polymer_green", "polymer_tan", "wood", "wood_dark", "wood_grip", "bakelite", "rubber", "steel", "steel_grey"):
    SURFACES[_name + "_checker"] = dict(SURFACES[_name], pattern="checker", pitch=0.0019)
    SURFACES[_name + "_stipple"] = dict(SURFACES[_name], pattern="stipple", pitch=0.0011)
    SURFACES[_name + "_ribs"] = dict(SURFACES[_name], pattern="ribs", pitch=0.0030)


class _Nodes:
    """Short names for wiring a material together."""
    def __init__(self, tree):
        self.tree = tree

    def new(self, kind, **settings):
        node = self.tree.nodes.new(kind)
        for key, value in settings.items():
            setattr(node, key, value)
        return node

    def link(self, a, b):
        self.tree.links.new(a, b)

    def math(self, op, a, b=None, clamp=True):
        node = self.new("ShaderNodeMath", operation=op, use_clamp=clamp)
        for socket, value in zip(node.inputs, (a, b)):
            if value is None:
                continue
            if isinstance(value, (int, float)):
                socket.default_value = value
            else:
                self.link(value, socket)
        return node.outputs[0]

    def mix(self, kind, amount, a, b, blend="MIX"):
        node = self.new("ShaderNodeMix", data_type=kind, clamp_factor=True)
        if kind == "RGBA":
            node.blend_type = blend
        first = {"RGBA": 6, "FLOAT": 2, "VECTOR": 4}[kind]
        for index, value in ((0, amount), (first, a), (first + 1, b)):
            if isinstance(value, (int, float)):
                node.inputs[index].default_value = value
            elif isinstance(value, tuple):
                node.inputs[index].default_value = value + (1.0,) if len(value) == 3 and kind == "RGBA" else value
            else:
                self.link(value, node.inputs[index])
        return node.outputs[{"RGBA": 2, "FLOAT": 0, "VECTOR": 1}[kind]]

    def ramp(self, value, low, high):
        node = self.new("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP")
        self.link(value, node.inputs[0])
        node.inputs[1].default_value, node.inputs[2].default_value = low, high
        return node.outputs[0]

    def noise(self, where, scale, detail=6.0, rough=0.6, stretch=None):
        if stretch:
            mapping = self.new("ShaderNodeMapping")
            mapping.inputs["Scale"].default_value = stretch
            self.link(where, mapping.inputs[0])
            where = mapping.outputs[0]
        node = self.new("ShaderNodeTexNoise")
        self.link(where, node.inputs["Vector"])
        node.inputs["Scale"].default_value = scale
        node.inputs["Detail"].default_value = detail
        node.inputs["Roughness"].default_value = rough
        return node.outputs[0]


def _pattern(n, where, kind, pitch):
    """The height of a moulded pattern, seen from the side of the gun."""
    if kind == "stipple":
        return n.ramp(n.noise(where, 1.0 / pitch, 1.0, 0.5), 0.42, 0.62)
    split = n.new("ShaderNodeSeparateXYZ")
    n.link(where, split.inputs[0])
    x, y, z = split.outputs
    def wave(value):
        # A row of roofs: 0 in the groove, 1 on the ridge.
        return n.math("PINGPONG", n.math("MULTIPLY", value, 2.0 / pitch, False), 1.0)
    if kind == "ribs":
        return n.ramp(wave(z), 0.25, 0.6)
    # Diamonds, on the sides and also round the front and back.
    around = n.math("ADD", y, x, False)
    return n.math("MINIMUM", wave(n.math("ADD", around, z, False)), wave(n.math("SUBTRACT", around, z, False)))


def material(name):
    found = bpy.data.materials.get(name)
    if found:
        return found
    s = SURFACES[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n = _Nodes(m.node_tree)
    m.node_tree.nodes.clear()
    where = n.new("ShaderNodeTexCoord").outputs["Object"]
    mapping = n.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (1.0 / s["metres"],) * 3
    if s.get("grain"):
        # The photo's grain already runs along the barrel; stretch it a little. "down" is for grips.
        mapping.inputs["Scale"].default_value = (1.0 / s["metres"], 0.55 / s["metres"], 1.0 / s["metres"])
        if s["grain"] == "down":
            mapping.inputs["Rotation"].default_value = (math.radians(70), 0.0, 0.0)
    n.link(where, mapping.inputs[0])

    def photo(kind, colour):
        node = n.new("ShaderNodeTexImage", projection="BOX", projection_blend=0.25)
        node.image = _photo("ac", s["photo"], kind, colour)
        n.link(mapping.outputs[0], node.inputs[0])
        return node.outputs[0]

    normal = n.new("ShaderNodeNewGeometry").outputs["Normal"]
    # Edges: where a softened normal disagrees with the true one.
    soft = n.new("ShaderNodeBevel", samples=4)
    soft.inputs[0].default_value = 0.0019
    dot = n.new("ShaderNodeVectorMath", operation="DOT_PRODUCT")
    n.link(soft.outputs[0], dot.inputs[0])
    n.link(normal, dot.inputs[1])
    edge = n.ramp(n.math("SUBTRACT", 1.0, dot.outputs["Value"]), 0.004, 0.10)
    patches = n.noise(where, 26.0, 5.0, 0.68)
    fine = n.noise(where, 190.0, 2.0, 0.6)
    # Long hairline scratches, mostly along the gun.
    lines = n.ramp(n.noise(where, 60.0, 2.0, 0.7, stretch=(6.0, 0.35, 6.0)), 0.665, 0.70)
    cross = n.ramp(n.noise(where, 45.0, 2.0, 0.7, stretch=(5.0, 5.0, 0.5)), 0.69, 0.72)
    scratches = n.math("MULTIPLY", n.math("MAXIMUM", lines, cross), n.ramp(patches, 0.42, 0.62))
    worn = n.math("MULTIPLY", edge, n.ramp(n.math("ADD", patches, n.math("MULTIPLY", fine, 0.35), False), 0.50, 0.72))
    worn = n.math("MAXIMUM", worn, n.math("MULTIPLY", scratches, 0.55))
    worn = n.math("MULTIPLY", worn, s["wear"])
    # Dirt: thick in the corners, a little everywhere.
    corner = n.new("ShaderNodeAmbientOcclusion", samples=5, only_local=False)
    corner.inputs["Distance"].default_value = 0.012
    dirt = n.math("MULTIPLY", n.ramp(n.math("SUBTRACT", 1.0, corner.outputs["AO"]), 0.25, 0.85), n.ramp(patches, 0.25, 0.6))

    own = photo("Color", True)
    if s["own"] < 0.99:
        grey = n.new("ShaderNodeRGBToBW")
        n.link(own, grey.inputs[0])
        # Keep only how light and dark the photo is, around its own middle.
        light = n.new("ShaderNodeMapRange")
        n.link(grey.outputs[0], light.inputs[0])
        light.inputs[1].default_value, light.inputs[2].default_value = 0.0, 1.0
        light.inputs[3].default_value, light.inputs[4].default_value = 1.0 - s["own"], 1.0 + s["own"]
        shade = n.new("ShaderNodeCombineColor")
        for i in range(3):
            n.link(light.outputs[0], shade.inputs[i])
        base = n.mix("RGBA", 1.0, s["base"], shade.outputs[0], "MULTIPLY")
    else:
        base = n.mix("RGBA", 1.0, own, s["base"], "MULTIPLY")
    # Broad, quiet changes of tone, so no surface is one flat colour.
    tone = n.new("ShaderNodeMapRange")
    n.link(n.noise(where, 9.0, 5.0, 0.6), tone.inputs[0])
    tone.inputs[1].default_value, tone.inputs[2].default_value, tone.inputs[3].default_value, tone.inputs[4].default_value = 0.3, 0.7, 0.78, 1.18
    toned = n.new("ShaderNodeCombineColor")
    for i in range(3):
        n.link(tone.outputs[0], toned.inputs[i])
    base = n.mix("RGBA", 1.0, base, toned.outputs[0], "MULTIPLY")
    colour = n.mix("RGBA", worn, base, s["worn"])
    colour = n.mix("RGBA", n.math("MULTIPLY", dirt, 0.75), colour, (0.035, 0.028, 0.02))

    smudge = n.new("ShaderNodeTexImage", projection="BOX", projection_blend=0.3)
    smudge.image = _photo("ac", "Fingerprints002", "Roughness", False)
    smudge_map = n.new("ShaderNodeMapping")
    smudge_map.inputs["Scale"].default_value = (6.0,) * 3
    n.link(where, smudge_map.inputs[0])
    n.link(smudge_map.outputs[0], smudge.inputs[0])
    smudged = n.new("ShaderNodeRGBToBW")
    n.link(smudge.outputs[0], smudged.inputs[0])
    varied = n.math("ADD", n.math("MULTIPLY", smudged.outputs[0], 0.55), n.math("MULTIPLY", patches, 0.45))
    rough = n.mix("FLOAT", varied, s["rough"][0], s["rough"][1])
    rough = n.mix("FLOAT", worn, rough, s["worn_rough"])
    rough = n.mix("FLOAT", dirt, rough, 0.9)
    metal = n.mix("FLOAT", worn, s["metal"], s["worn_metal"])
    metal = n.mix("FLOAT", dirt, metal, 0.0)

    bump = n.new("ShaderNodeNormalMap")
    bump.inputs["Strength"].default_value = s["bump"]
    n.link(photo("NormalGL", False), bump.inputs["Color"])
    dents = n.new("ShaderNodeBump")
    dents.inputs["Strength"].default_value = 0.12
    dents.inputs["Distance"].default_value = 0.0004
    # A bump reads its height three times over, so it gets a cheap noise of its own.
    height = n.noise(where, 26.0, 2.0, 0.6)
    if s.get("pattern"):
        height = _pattern(n, where, s["pattern"], s["pitch"])
        dents.inputs["Strength"].default_value = 0.85
        dents.inputs["Distance"].default_value = s["pitch"] * 0.32
    n.link(height, dents.inputs["Height"])
    n.link(soft.outputs[0], dents.inputs["Normal"])
    blend = n.new("ShaderNodeVectorMath", operation="ADD")
    # The photo's normal is built on the box projection, so only its small tilt is added to the shape's own normal.
    tilt = n.new("ShaderNodeVectorMath", operation="SUBTRACT")
    n.link(bump.outputs[0], tilt.inputs[0])
    n.link(normal, tilt.inputs[1])
    scale = n.new("ShaderNodeVectorMath", operation="SCALE")
    n.link(tilt.outputs[0], scale.inputs[0])
    scale.inputs["Scale"].default_value = 0.6 if s["bump"] > 0 else 0.0
    n.link(dents.outputs[0], blend.inputs[0])
    n.link(scale.outputs[0], blend.inputs[1])
    unit = n.new("ShaderNodeVectorMath", operation="NORMALIZE")
    n.link(blend.outputs[0], unit.inputs[0])

    shader = n.new("ShaderNodeBsdfPrincipled", name="surface")
    n.link(colour, shader.inputs["Base Color"])
    n.link(rough, shader.inputs["Roughness"])
    n.link(metal, shader.inputs["Metallic"])
    n.link(unit.outputs[0], shader.inputs["Normal"])
    out = n.new("ShaderNodeOutputMaterial", name="out")
    n.link(shader.outputs[0], out.inputs[0])
    n.new("ShaderNodeEmission", name="glow")
    # Shade, roughness and metal together, so one bake gives all three.
    wide = n.new("ShaderNodeAmbientOcclusion", samples=8, only_local=False)
    wide.inputs["Distance"].default_value = 0.07
    packed = n.new("ShaderNodeCombineColor", name="packed")
    n.link(wide.outputs["AO"], packed.inputs[0])
    n.link(rough, packed.inputs[1])
    n.link(metal, packed.inputs[2])
    return m


# ------------------------------------------------------------------ a gun

def _flat(things):
    """Lists inside lists of shapes, laid out in one row."""
    for thing in things:
        if isinstance(thing, (list, tuple)):
            yield from _flat(thing)
        else:
            yield thing


class Gun:
    def __init__(self, name):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.name = name
        self.parts = {}
        self.points = {}

    def add(self, part, surface, *objects):
        """Give shapes a surface and put them in a part."""
        for obj in _flat(objects):
            obj.data.materials.clear()
            obj.data.materials.append(material(surface))
            self.parts.setdefault(part, []).append(obj)
        return objects[0]

    def point(self, name, at):
        """A named place the game needs: muzzle, port, sight_rear, sight_front, grip, guard, hinge_..."""
        self.points[name] = tuple(at)

    def finish(self, size=2048, **about):
        size = int(option("--size", size))
        loose = self.parts.pop("round", []) if option("--preview") else []
        for obj in loose:
            bpy.data.objects.remove(obj)
        whole = self._join()
        print("triangles", sum(len(p.vertices) - 2 for p in whole.data.polygons))
        if option("--preview") == "shape":
            render(self.name, whole, quick=True)
            return
        self._unwrap(whole)
        self._spread(whole.data, 1)
        maps = bake(self.name, whole, size)
        self._spread(whole.data, -1)
        dressed = simple_material(self.name, maps)
        whole.data.materials.clear()
        whole.data.materials.append(dressed)
        for polygon in whole.data.polygons:
            polygon.material_index = 0
        self._export(whole, about)
        self._hide(whole, "round")
        render(self.name, whole)

    def _join(self):
        # One mesh for the whole gun, remembering which part and which surface everything was.
        surfaces, bm = [], bmesh.new()
        owner = bm.verts.layers.int.new("part")
        self.names = list(self.parts)
        for index, objects in enumerate(self.parts.values()):
            for obj in objects:
                surface = obj.data.materials[0]
                if surface not in surfaces:
                    surfaces.append(surface)
                verts, faces = len(bm.verts), len(bm.faces)
                bm.from_mesh(obj.data)
                bm.verts.ensure_lookup_table()
                bm.faces.ensure_lookup_table()
                for v in bm.verts[verts:]:
                    v[owner] = index
                for f in bm.faces[faces:]:
                    f.material_index = surfaces.index(surface)
                    f.smooth = True
        mesh = bpy.data.meshes.new(self.name)
        bm.to_mesh(mesh)
        bm.free()
        for surface in surfaces:
            mesh.materials.append(surface)
        whole = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(whole)
        _only(whole)
        # Anything sharper than this stays a crisp edge; the bevels take care of the rest.
        whole.data.set_sharp_from_angle(angle=math.radians(50))
        weigh = whole.modifiers.new("weigh", "WEIGHTED_NORMAL")
        weigh.keep_sharp, weigh.weight = True, 100
        bpy.ops.object.modifier_apply(modifier=weigh.name)
        return whole

    def _hide(self, whole, part):
        if part not in self.names:
            return
        bm = bmesh.new()
        bm.from_mesh(whole.data)
        layer = bm.verts.layers.int["part"]
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v[layer] == self.names.index(part)], context="VERTS")
        bm.to_mesh(whole.data)
        bm.free()

    def _spread(self, mesh, way):
        """Hold every moving part clear of the gun while the textures are made: a magazine or a loose round baked
        in its place would come out black with the shade of what surrounds it. Then put it back."""
        owner = np.empty(len(mesh.vertices), np.int32)
        mesh.attributes["part"].data.foreach_get("value", owner)
        spots = np.empty(len(mesh.vertices) * 3, np.float32)
        mesh.vertices.foreach_get("co", spots)
        spots = spots.reshape(-1, 3)
        for index, part in enumerate(self.names):
            if part not in ("body", "trigger"):
                spots[owner == index, 2] -= 1.5 * (index + 1) * way
        mesh.vertices.foreach_set("co", spots.ravel())
        mesh.update()

    def _unwrap(self, whole):
        _only(whole)
        while whole.data.uv_layers:
            whole.data.uv_layers.remove(whole.data.uv_layers[0])
        whole.data.uv_layers.new(name="UVMap")
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0015, area_weight=0.0, correct_aspect=True, scale_to_bounds=False)
        bpy.ops.object.mode_set(mode="OBJECT")
        self._favour(whole.data)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.select_all(action="SELECT")
        bpy.ops.uv.pack_islands(margin=0.0018, rotate=True, shape_method="AABB")
        bpy.ops.object.mode_set(mode="OBJECT")

    def _favour(self, mesh):
        """Give the faces the player looks at more of the texture, and hidden ones less."""
        eye = Vector((-0.12, -0.40, 0.22))
        uv = mesh.uv_layers.active.uv
        spots = np.empty(len(uv) * 2, np.float32)
        uv.foreach_get("vector", spots)
        spots = spots.reshape(-1, 2)
        plain = {i for i, m in enumerate(mesh.materials) if m.name == "dark"}
        loose = self.names.index("round") if "round" in self.names else -1
        part = mesh.attributes["part"].data
        for island in mesh_linked_uv_islands(mesh):
            faces = [mesh.polygons[i] for i in island]
            area = sum(f.area for f in faces) or 1e-12
            normal = sum((f.normal * f.area for f in faces), Vector()) / area
            middle = sum((f.center * f.area for f in faces), Vector()) / area
            seen = normal.dot((eye - middle).normalized())
            size = 0.62 + 0.38 * min(max(seen * 1.6 + 0.35, 0.0), 1.0)
            if middle.y > 0.30:
                size *= 0.8
            if part[mesh.loops[faces[0].loop_start].vertex_index].value == loose:
                size *= 0.7
            if faces[0].material_index in plain:
                size = 0.12
            loops = np.concatenate([np.arange(f.loop_start, f.loop_start + f.loop_total) for f in faces])
            centre = spots[loops].mean(0)
            spots[loops] = centre + (spots[loops] - centre) * size
        uv.foreach_set("vector", spots.ravel())

    def _export(self, whole, about):
        folder = os.path.join(WORK, self.name)
        os.makedirs(folder, exist_ok=True)
        pieces = []
        for index, part in enumerate(self.names):
            copy = whole.copy()
            copy.data = whole.data.copy()
            copy.name = copy.data.name = part
            bpy.context.scene.collection.objects.link(copy)
            bm = bmesh.new()
            bm.from_mesh(copy.data)
            layer = bm.verts.layers.int["part"]
            gone = [v for v in bm.verts if v[layer] != index]
            bmesh.ops.delete(bm, geom=gone, context="VERTS")
            bm.to_mesh(copy.data)
            bm.free()
            pieces.append(copy)
        bpy.ops.object.select_all(action="DESELECT")
        for piece in pieces:
            piece.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(folder, "model.glb"), use_selection=True, export_format="GLB",
            export_materials="PLACEHOLDER", export_normals=True, export_tangents=True, export_yup=True, export_apply=False)
        # Points in the game's space: x right, y up, -z towards the muzzle.
        def turned(v):
            return [round(v[0], 5), round(v[2], 5), round(-v[1], 5)]
        points = {k: turned(v) for k, v in self.points.items()}
        about = {k: turned(v) if isinstance(v, (tuple, list)) else v for k, v in about.items()}
        with open(os.path.join(folder, "gun.json"), "w") as f:
            json.dump({"points": points, **about}, f, indent=1)
        print("written", folder, {p.name: sum(len(f.vertices) - 2 for f in p.data.polygons) for p in pieces})


# ------------------------------------------------------------------ baking

def _cycles(samples):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.render.bake.margin = 8
    scene.render.bake.use_clear = True


def _show(m, what):
    """Send one thing (colour, roughness, metal) to the material's output as plain light."""
    tree = m.node_tree
    shader, glow, out = tree.nodes["surface"], tree.nodes["glow"], tree.nodes["out"]
    if what == "surface":
        tree.links.new(shader.outputs[0], out.inputs[0])
        return
    source = tree.nodes["packed"].outputs[0] if what == "packed" else shader.inputs[what].links[0].from_socket
    tree.links.new(source, glow.inputs[0])
    tree.links.new(glow.outputs[0], out.inputs[0])


class _Oven:
    """Only one bake at a time on this PC: several at once would each take several times as long."""
    path = os.path.join(ROOT, "build", "oven.lock")

    def __enter__(self):
        os.makedirs(os.path.dirname(self.path), exist_ok=True)
        while True:
            try:
                os.close(os.open(self.path, os.O_CREAT | os.O_EXCL))
                return
            except (FileExistsError, PermissionError):
                try:
                    if time.time() - os.path.getmtime(self.path) > 600:
                        os.remove(self.path)
                except OSError:
                    pass
                time.sleep(1.0)

    def __exit__(self, *_):
        os.remove(self.path)


def bake(name, obj, size):
    """Colour, normal and shade/roughness/metal pictures for the whole gun."""
    with _Oven():
        return _bake(name, obj, size)


def _bake(name, obj, size):
    folder = os.path.join(OUT, name)
    os.makedirs(folder, exist_ok=True)
    _only(obj)
    materials = [m for m in obj.data.materials if m]

    def one(what, kind, samples, colour, scale=1.0):
        image = bpy.data.images.new(what, int(size * scale), int(size * scale), alpha=False, float_buffer=not colour)
        image.colorspace_settings.name = "sRGB" if colour else "Non-Color"
        for m in materials:
            node = m.node_tree.nodes.get("target") or m.node_tree.nodes.new("ShaderNodeTexImage")
            node.name = "target"
            node.image = image
            m.node_tree.nodes.active = node
            if kind == "EMIT":
                _show(m, what)
            else:
                _show(m, "surface")
        _cycles(samples)
        began = time.time()
        bpy.ops.object.bake(type=kind)
        print("pass", what, round(time.time() - began, 1), "s")
        pixels = np.empty(image.size[0] * image.size[1] * 4, dtype=np.float32)
        image.pixels.foreach_get(pixels)
        return pixels.reshape(image.size[1], image.size[0], 4)

    if bpy.context.scene.world is None:
        bpy.context.scene.world = bpy.data.worlds.new("w")
    colour = one("Base Color", "EMIT", 4, True)
    normal = one("Normal", "NORMAL", 3, False)
    orm = one("packed", "EMIT", 6, False, 0.5)
    ao = np.clip(orm[..., 0], 0, 1)
    big = np.repeat(np.repeat(ao, 2, 0), 2, 1)[: colour.shape[0], : colour.shape[1]]
    # A little of the corner shading goes into the colour itself: small lamps ignore the shade picture.
    colour[..., :3] *= (0.55 + 0.45 * big)[..., None]
    paths = {}
    for key, data, srgb in (("colour", colour, True), ("normal", normal, False), ("orm", orm, False)):
        image = bpy.data.images.new("save_" + key, data.shape[1], data.shape[0], alpha=False)
        image.colorspace_settings.name = "sRGB" if srgb else "Non-Color"
        data[..., 3] = 1.0
        image.pixels.foreach_set(data.astype(np.float32).ravel())
        path = os.path.join(folder, key + ".webp")
        bpy.context.scene.render.image_settings.file_format = "WEBP"
        image.filepath_raw = path
        image.file_format = "WEBP"
        image.save(quality=92 if key != "orm" else 86)
        paths[key] = path
        _import_settings(path, key == "normal")
        print("baked", key, os.path.getsize(path) // 1024, "KB")
    return paths


def _import_settings(path, normal):
    """Tell Godot to keep the picture small on the graphics chip, with smaller copies for far away."""
    if os.path.exists(path + ".import"):
        return
    with open(path + ".import", "w", newline="\n") as f:
        f.write("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=false\n"
                f"compress/normal_map={1 if normal else 2}\nmipmaps/generate=true\nroughness/mode=1\ndetect_3d/compress_to=0\n")


def simple_material(name, maps):
    m = bpy.data.materials.new(name + "_dressed")
    m.use_nodes = True
    n = _Nodes(m.node_tree)
    shader = m.node_tree.nodes["Principled BSDF"]

    def picture(key, colour):
        node = n.new("ShaderNodeTexImage")
        node.image = bpy.data.images.load(maps[key])
        node.image.colorspace_settings.name = "sRGB" if colour else "Non-Color"
        return node.outputs[0]

    n.link(picture("colour", True), shader.inputs["Base Color"])
    split = n.new("ShaderNodeSeparateColor")
    n.link(picture("orm", False), split.inputs[0])
    n.link(split.outputs[1], shader.inputs["Roughness"])
    n.link(split.outputs[2], shader.inputs["Metallic"])
    bump = n.new("ShaderNodeNormalMap")
    n.link(picture("normal", False), bump.inputs["Color"])
    n.link(bump.outputs[0], shader.inputs["Normal"])
    return m


# ------------------------------------------------------------------ looking at it

def render(name, obj, quick=False):
    """Pictures for judging: the left side, the right side from the front, and over the shoulder as the player sees it."""
    folder = option("--out", os.path.join(ROOT, "downloads", "previews"))
    os.makedirs(folder, exist_ok=True)
    scene = bpy.context.scene
    world = scene.world or bpy.data.worlds.new("w")
    scene.world = world
    world.use_nodes = True
    tree = world.node_tree
    tree.nodes.clear()
    n = _Nodes(tree)
    sky = n.new("ShaderNodeTexEnvironment")
    sky.image = bpy.data.images.load(os.path.join(SOURCES, "polyhaven", "skies", "kloofendal_38d_partly_cloudy_puresky.hdr"), check_existing=True)
    background = n.new("ShaderNodeBackground")
    background.inputs[1].default_value = 0.9
    plain = n.new("ShaderNodeBackground")
    plain.inputs[0].default_value = (0.23, 0.25, 0.27, 1)
    path = n.new("ShaderNodeLightPath")
    mix = n.new("ShaderNodeMixShader")
    n.link(sky.outputs[0], background.inputs[0])
    n.link(path.outputs["Is Camera Ray"], mix.inputs[0])
    n.link(background.outputs[0], mix.inputs[1])
    n.link(plain.outputs[0], mix.inputs[2])
    n.link(mix.outputs[0], n.new("ShaderNodeOutputWorld").inputs[0])
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.data.angle, sun.data.color = 3.2, 0.03, (1.0, 0.9, 0.76)
    sun.rotation_euler = (math.radians(48), 0, math.radians(-125))
    scene.collection.objects.link(sun)
    corners = [Vector(c) for c in obj.bound_box]
    low = Vector((min(c[i] for c in corners) for i in range(3)))
    high = Vector((max(c[i] for c in corners) for i in range(3)))
    size = high - low
    middle, length = (low + high) / 2, max(size.x, size.y, size.z * 2.1)
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    views = {
        "left": (middle + Vector((-1.0, 0.0, 0.1)) * length * 1.9, middle, 34),
        "right": (middle + Vector((1.0, 0.75, 0.45)) * length * 1.35, middle, 34),
        "shoulder": (Vector((-0.13, -0.36, 0.2)), Vector((0.0, 0.22, 0.02)), 62),
        "top": (middle + Vector((-0.45, -0.75, 0.9)) * length * 1.2, middle, 34),
    }
    scene.render.engine = "BLENDER_WORKBENCH" if quick else "CYCLES"
    if quick:
        scene.display.shading.light = "STUDIO"
        scene.display.shading.show_cavity = True
        scene.display.shading.cavity_type = "BOTH"
        scene.display.shading.color_type = "MATERIAL"
    else:
        scene.cycles.samples = 28
        scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "AgX" if not quick else "Standard"
    scene.render.resolution_x, scene.render.resolution_y = 1280, 640
    scene.render.image_settings.file_format = "PNG"
    for view, (eye, target, angle) in views.items():
        if option("--view") and view not in option("--view").split(","):
            continue
        camera.location = eye
        camera.rotation_euler = (target - eye).to_track_quat("-Z", "Y").to_euler()
        camera.data.angle = math.radians(angle)
        camera.data.clip_start = 0.01
        scene.render.filepath = os.path.join(folder, f"{name}_{view}.png")
        bpy.ops.render.render(write_still=True)
        print("picture", scene.render.filepath)
