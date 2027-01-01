# Makes the things of mission 1 that the yard does not have: the ladder, the mooring chain, hanging
# nets, weed, the hut door, padlock, loudspeaker, crane release and load, lamp house, pump, flare,
# church tower, beacon and the dark low light. Also shrinks the scanned office props.
# Material names say what the game paints them with (game/story/levels/level1/kit.gd).
# Run from the repo root:
#   blender -b --factory-startup -t 2 -P art/story/level1/build.py -- downloads/polyhaven/models game/art/story/level1
import bpy, bmesh, sys, os, re, math, random
from mathutils import Vector, Matrix

src, out = sys.argv[sys.argv.index("--") + 1:][:2]
os.makedirs(out, exist_ok=True)
random.seed(1994)
MATS = {}


def mat(name):
    if name not in MATS or MATS[name].name not in bpy.data.materials:
        MATS[name] = bpy.data.materials.new(name)
    return MATS[name]


def P(x, y, z):
    """Game axes (y up, -z north) to Blender's."""
    return Vector((x, -z, y))


class Build:
    """One .glb: faces are collected per material and written as one object."""

    def __init__(self):
        self.parts = {}

    def bm(self, material):
        if material not in self.parts:
            self.parts[material] = bmesh.new()
        return self.parts[material]

    def face(self, material, points):
        bm = self.bm(material)
        verts = [bm.verts.new(P(*p)) for p in points]
        bm.faces.new(verts)

    def box(self, material, at, size, turn=0.0, tilt=None, bevel=0.0):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            v.co = Vector((v.co.x * size[0], v.co.y * size[2], v.co.z * size[1]))
        if bevel > 0.0:
            bmesh.ops.bevel(bm, geom=bm.edges[:] + bm.verts[:], offset=bevel, segments=1, affect="EDGES", profile=0.5)
        m = Matrix.Translation(P(*at)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
        if tilt:
            m = m @ Matrix.Rotation(math.radians(tilt[1]), 4, tilt[0])
        self.join(material, bm, m)

    def join(self, material, bm, matrix):
        bm.transform(matrix)
        me = bpy.data.meshes.new("t")
        bm.to_mesh(me)
        bm.free()
        self.bm(material).from_mesh(me)
        bpy.data.meshes.remove(me)

    def tube(self, material, a, b, radius, sides=8, top=None, caps=True):
        a, b = P(*a), P(*b)
        way = b - a
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=caps, segments=sides, radius1=radius,
                              radius2=radius if top is None else top, depth=way.length)
        m = Matrix.Translation((a + b) * 0.5) @ way.to_track_quat("Z", "Y").to_matrix().to_4x4()
        self.join(material, bm, m)

    def torus(self, material, at, major, minor, rot, seg=10, sides=6, stretch=1.0, arc=1.0):
        bm = bmesh.new()
        rings = []
        n = int(seg * arc) + (1 if arc < 1.0 else 0)
        for i in range(n):
            a = math.tau * i / seg
            c = Vector((math.cos(a) * major * stretch, math.sin(a) * major, 0))
            d = Vector((math.cos(a), math.sin(a), 0))
            rings.append([bm.verts.new(c + d * math.cos(math.tau * k / sides) * minor + Vector((0, 0, math.sin(math.tau * k / sides) * minor)))
                          for k in range(sides)])
        for i in range(n if arc >= 1.0 else n - 1):
            r, s = rings[i], rings[(i + 1) % n]
            for k in range(sides):
                bm.faces.new((r[k], s[k], s[(k + 1) % sides], r[(k + 1) % sides]))
        self.join(material, bm, Matrix.Translation(P(*at)) @ rot)

    def write(self, name, smooth=45.0):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        MATS.clear()
        me = bpy.data.meshes.new(name)
        whole = bmesh.new()
        order = list(self.parts.keys())
        for index, material in enumerate(order):
            bm = self.parts[material]
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            temp = bpy.data.meshes.new("t")
            bm.to_mesh(temp)
            bm.free()
            before = len(whole.faces)
            whole.from_mesh(temp)
            whole.faces.ensure_lookup_table()
            for f in whole.faces[before:]:
                f.material_index = index
            bpy.data.meshes.remove(temp)
            me.materials.append(mat(material))
        whole.to_mesh(me)
        whole.free()
        o = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(o)
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        for p in me.polygons:
            p.use_smooth = True
        me.set_sharp_from_angle(angle=math.radians(smooth))
        bpy.ops.export_scene.gltf(filepath=os.path.abspath(f"{out}/{name}.glb"), export_format="GLB",
                                  export_yup=True, export_texcoords=False, export_normals=True)
        print("made", name, len(me.polygons))


def rx(a):
    return Matrix.Rotation(math.radians(a), 4, "X")


def ry(a):
    return Matrix.Rotation(math.radians(a), 4, "Y")


def rz(a):
    return Matrix.Rotation(math.radians(a), 4, "Z")


def ladder():
    """A rusty quay ladder, 1.3 m, with hand hoops over the top; faces +z."""
    b = Build()
    for x in (-0.24, 0.24):
        b.box("rust", (x, 0.66, 0), (0.035, 1.32, 0.06), bevel=0.006)
        for i in range(8):
            a0, a1 = math.pi * i / 8, math.pi * (i + 1) / 8
            b.tube("rust", (x, 1.32 + math.sin(a0) * 0.45, -0.18 + math.cos(a0) * 0.18),
                   (x, 1.32 + math.sin(a1) * 0.45, -0.18 + math.cos(a1) * 0.18), 0.022, 7)
        b.tube("rust", (x, 1.32, -0.36), (x, 1.2, -0.36), 0.022, 7)
        for y in (0.2, 1.1):
            b.box("iron", (x, y, -0.05), (0.07, 0.05, 0.14))
    for i in range(5):
        y = 0.18 + i * 0.27
        b.tube("rust", (-0.24, y, 0), (0.24, y, 0), 0.018, 7)
    b.write("ladder")


def chain_run(b, points, pitch, r, material="rust", seg=10, sides=6):
    """Links laid along a path of game points, every other one turned."""
    lengths = [0.0]
    for i in range(1, len(points)):
        lengths.append(lengths[-1] + (Vector(points[i]) - Vector(points[i - 1])).length)
    count = int(lengths[-1] / pitch)
    for n in range(count):
        at = (n + 0.5) * lengths[-1] / count
        i = 1
        while lengths[i] < at:
            i += 1
        a, c = Vector(points[i - 1]), Vector(points[i])
        t = (at - lengths[i - 1]) / (lengths[i] - lengths[i - 1])
        where = a.lerp(c, t)
        way = P(*(c - a)).normalized()
        turn = way.to_track_quat("X", "Z").to_matrix().to_4x4() @ rx(45 if n % 2 else -45)
        b.torus(material, tuple(where), pitch * 0.5, r, turn, seg, sides, stretch=1.35)


def chain():
    """The mooring chain across the lane: heavy links sagging between two bollards at x = +-1.55."""
    b = Build()
    pts = [(x, 1.02 - 0.16 * (1.0 - (x / 1.45) ** 2), 0.0) for x in [-1.45 + 2.9 * i / 24 for i in range(25)]]
    chain_run(b, pts, 0.13, 0.024)
    for x in (-1.55, 1.55):
        b.tube("iron", (x, 0.0, 0), (x, 0.92, 0), 0.11, 14, top=0.09)
        b.tube("iron", (x, 0.92, 0), (x, 1.12, 0), 0.15, 14)
        b.tube("iron", (x, 1.12, 0), (x, 1.17, 0), 0.15, 14, top=0.08)
        b.tube("iron", (x, 0.0, 0), (x, 0.05, 0), 0.19, 14)
    # A tail of it lies on the ground.
    chain_run(b, [(1.45, 0.9, 0.05), (1.5, 0.05, 0.25), (1.0, 0.03, 0.5), (0.45, 0.03, 0.42)], 0.13, 0.024)
    b.write("chain")


def strip(b, material, a, c, width, up=Vector((0, 0, 1))):
    """A flat two-sided ribbon from a to c (game points)."""
    a, c = Vector(a), Vector(c)
    side = (c - a).cross(up)
    if side.length < 1e-5:
        side = (c - a).cross(Vector((1, 0, 0)))
    side = side.normalized() * width * 0.5
    b.face(material, [tuple(a - side), tuple(c - side), tuple(c + side), tuple(a + side)])


def net():
    """A net hung on two poles to dry, 2.4 m wide: a diamond mesh that bellies and gathers."""
    b = Build()
    wide, top, low = 2.2, 2.25, 0.25
    cell = 0.11

    def spot(u, v):
        # u across 0..1, v down 0..1
        sag = math.sin(math.pi * u) * 0.14 * (1.0 - v * 0.3)
        fold = math.sin(u * 23.0 + v * 2.0) * 0.07 * (0.3 + v) + math.sin(u * 9.0 - v * 5.0) * 0.05
        y = top - sag - v * (top - low - 0.18 * math.sin(u * 7.0) ** 2)
        return (-wide / 2 + wide * u + math.sin(v * 5.0 + u * 11.0) * 0.03, y, fold)

    nu, nv = int(wide / cell), int((top - low) / cell)
    for i in range(-nv, nu + 1):
        for way in (1, -1):
            for j in range(nv):
                u0 = (i + (j if way > 0 else nv - j)) / nu
                u1 = (i + (j + 1 if way > 0 else nv - j - 1)) / nu
                if not (0.0 <= u0 <= 1.0 and 0.0 <= u1 <= 1.0):
                    continue
                strip(b, "net", spot(u0, j / nv), spot(u1, (j + 1) / nv), 0.009)
    for i in range(24):
        b.tube("rope", spot(i / 24, 0), spot((i + 1) / 24, 0), 0.016, 6)
        b.tube("rope", spot(i / 24, 1), spot((i + 1) / 24, 1), 0.012, 5)
    for i in range(1, 12):
        x, y, z = spot(i / 12, 0)
        b.tube("cork", (x - 0.055, y, z), (x + 0.055, y, z), 0.045, 9)
        x, y, z = spot(i / 12, 1)
        b.tube("iron", (x - 0.02, y, z), (x + 0.02, y, z), 0.024, 7)
    for x in (-wide / 2 - 0.08, wide / 2 + 0.08):
        b.tube("pole", (x, 0.0, 0), (x + random.uniform(-0.03, 0.03), top + 0.16, 0), 0.055, 9, top=0.045)
        b.tube("pole", (x, 0.55, 0), (x, 0.0, 0.4), 0.03, 6)
        b.tube("pole", (x, 0.55, 0), (x, 0.0, -0.4), 0.03, 6)
    # A heap of net not yet hung.
    for i in range(140):
        cx, cz = random.gauss(0.55, 0.2), random.gauss(0.32, 0.09)
        h = max(0.02, 0.2 - (cx - 0.55) ** 2 * 1.2 - (cz - 0.32) ** 2 * 4.0)
        a = random.uniform(0, math.tau)
        strip(b, "net", (cx, random.uniform(0.01, h), cz), (cx + math.cos(a) * 0.2, random.uniform(0.01, h), cz + math.sin(a) * 0.12), 0.012)
    for i in range(3):
        b.torus("cork", (0.4 + i * 0.16, 0.14, 0.3 + (i % 2) * 0.1), 0.05, 0.028, rx(70), 10, 6)
    b.write("net")


def weed():
    """A patch of bladder wrack left by the tide, 1 m across, lying flat."""
    b = Build()
    for clump in range(9):
        cx, cz = random.uniform(-0.45, 0.45), random.uniform(-0.45, 0.45)
        head = random.uniform(0, math.tau)
        for frond in range(random.randint(5, 9)):
            a = head + random.uniform(-0.9, 0.9)
            x, z, y = cx, cz, random.uniform(0.012, 0.03)
            width = random.uniform(0.018, 0.034)
            for s in range(5):
                a += random.uniform(-0.45, 0.45)
                nx, nz = x + math.cos(a) * 0.05, z + math.sin(a) * 0.05
                ny = max(0.004, y + random.uniform(-0.012, 0.006))
                strip(b, "weed", (x, y, z), (nx, ny, nz), width * (1.0 - s * 0.12), Vector((0, 1, 0)))
                x, z, y = nx, nz, ny
                if s in (2, 4) and random.random() < 0.6:
                    b.tube("weed_bladder", (x - 0.008, y + 0.004, z), (x + 0.008, y + 0.004, z), 0.009, 6, top=0.004)
    b.write("weed", 80.0)


def door():
    """The fuel hut's door, 1.28 x 2.18, planked, with straps, hasp and staple; faces +z."""
    b = Build()
    x = -0.64
    while x < 0.635:
        w = min(random.uniform(0.15, 0.2), 0.64 - x)
        b.box("door", (x + w / 2, 1.09, random.uniform(-0.004, 0.004)), (w - 0.008, 2.17, 0.05), bevel=0.006)
        x += w
    for y in (0.32, 1.86):
        b.box("iron", (-0.06, y, 0.035), (1.14, 0.085, 0.014), bevel=0.003)
        b.tube("iron", (-0.66, y - 0.07, 0.035), (-0.66, y + 0.07, 0.035), 0.022, 8)
        for i in range(6):
            b.tube("iron", (-0.55 + i * 0.2, y, 0.04), (-0.55 + i * 0.2, y, 0.052), 0.012, 6)
    b.box("iron", (0.55, 1.12, 0.034), (0.17, 0.05, 0.012))
    b.torus("iron", (0.63, 1.12, 0.05), 0.022, 0.007, rx(0), 12, 6)
    b.write("door", 30.0)


def padlock():
    """A heavy padlock hanging with its shackle up, about 14 cm tall; its top at the origin."""
    b = Build()
    b.box("brass", (0, -0.105, 0), (0.095, 0.085, 0.038), bevel=0.012)
    b.torus("steel", (0, -0.04, 0), 0.03, 0.008, rx(90), 16, 8, arc=0.5)
    for x in (-0.03, 0.03):
        b.tube("steel", (x, -0.04, 0), (x, -0.075, 0), 0.008, 8)
    b.tube("black", (0, -0.11, 0.019), (0, -0.11, 0.022), 0.012, 10)
    b.write("padlock")


def horn():
    """A loudspeaker horn on a post, its mouth towards +z, at 3.3 m."""
    b = Build()
    b.tube("pole_steel", (0, 0, -0.1), (0, 3.25, -0.1), 0.045, 10)
    b.tube("iron", (0, 0, -0.1), (0, 0.04, -0.1), 0.14, 12)
    y = 3.3
    profile = [(0.0, 0.055), (0.12, 0.075), (0.24, 0.12), (0.33, 0.19), (0.38, 0.27)]
    for (z0, r0), (z1, r1) in zip(profile, profile[1:]):
        b.tube("horn", (0, y, z0), (0, y, z1), r0, 20, top=r1, caps=False)
        b.tube("black", (0, y, z0 + 0.004), (0, y, z1 - 0.004), r0 - 0.008, 20, top=r1 - 0.01, caps=False)
    b.torus("horn", (0, y, 0.38), 0.27, 0.014, rx(90), 24, 8)
    b.tube("horn", (0, y, -0.16), (0, y, 0.01), 0.085, 16)
    b.tube("black", (0, y, -0.2), (0, y, -0.16), 0.055, 12)
    for x in (-0.1, 0.1):
        b.box("iron", (x, y, -0.06), (0.02, 0.05, 0.16))
    b.box("iron", (0, y - 0.09, -0.08), (0.22, 0.03, 0.08))
    for i in range(10):
        b.tube("black", (0.02, 3.2 - i * 0.3, -0.06), (0.035 * (-1) ** i, 2.9 - i * 0.3, -0.055), 0.008, 5)
    b.write("horn")


def release():
    """The yellow quick release the load hangs from: a shackle, a hook and its lever. Origin at its pin."""
    b = Build()
    b.torus("yellow", (0, 0.19, 0), 0.08, 0.024, rx(90), 16, 8)
    b.box("yellow", (0, 0.04, 0), (0.17, 0.2, 0.07), bevel=0.02)
    for z in (-0.045, 0.045):
        b.box("yellow", (0, 0.02, z), (0.13, 0.15, 0.015), bevel=0.004)
    b.torus("steel", (0, -0.14, 0), 0.075, 0.026, rx(90), 16, 8, arc=0.82)
    b.tube("steel", (-0.11, 0.02, 0.06), (0.11, 0.02, 0.06), 0.014, 8)
    b.tube("red", (0.08, 0.07, 0.04), (0.3, 0.2, 0.04), 0.018, 8)
    b.tube("red", (0.3, 0.2, 0.04), (0.36, 0.23, 0.04), 0.032, 8)
    b.write("release")


def chain_load():
    """A skip of anchor chain in four slings to one ring 2.4 m up; its underside at the origin."""
    b = Build()
    for z in (-0.72, 0.72):
        b.box("skip", (0, 0.3, z), (2.1, 0.5, 0.06), bevel=0.01)
        b.box("iron", (0, 0.57, z), (2.16, 0.07, 0.1))
    for x in (-1.05, 1.05):
        b.box("skip", (x, 0.3, 0), (0.06, 0.5, 1.44), bevel=0.01)
        b.box("iron", (x, 0.57, 0), (0.1, 0.07, 1.5))
    for x in (-0.8, -0.27, 0.27, 0.8):
        b.box("iron", (x, 0.03, 0), (0.09, 0.09, 1.56))
    b.box("skip", (0, 0.1, 0), (2.08, 0.05, 1.42))
    for layer in range(5):
        y = 0.18 + layer * 0.11
        reach = 0.92 - layer * 0.1
        pts = []
        for row in range(5):
            z = -0.55 + 1.1 * row / 4 * (1 - layer * 0.08) + random.uniform(-0.06, 0.06)
            ends = [(-reach, y + random.uniform(-0.03, 0.04), z), (reach, y + random.uniform(-0.03, 0.04), z + random.uniform(-0.1, 0.1))]
            pts += ends if row % 2 == 0 else ends[::-1]
        chain_run(b, pts, 0.15, 0.028, "rust", 8, 5)
    chain_run(b, [(0.9, 0.66, 0.4), (1.14, 0.62, 0.45), (1.18, 0.02, 0.5)], 0.15, 0.028, "rust", 8, 5)
    for x in (-1.02, 1.02):
        for z in (-0.7, 0.7):
            b.tube("steel", (x, 0.55, z), (0, 2.34, 0), 0.016, 6)
            b.torus("steel", (x, 0.6, z), 0.05, 0.015, rx(90), 10, 6)
    b.torus("steel", (0, 2.4, 0), 0.09, 0.024, rx(90), 14, 7)
    b.write("chain_load", 40.0)


def lamp_house():
    """The lantern room: a low stone drum, eight brass mullions, a copper cap with a vent. 2.1 across."""
    b = Build()
    n = 8
    r = 1.02
    pts = [(math.cos(math.tau * (i + 0.5) / n) * r, math.sin(math.tau * (i + 0.5) / n) * r) for i in range(n)]
    for i in range(n):
        (x0, z0), (x1, z1) = pts[i], pts[(i + 1) % n]
        mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
        turn = math.degrees(math.atan2(mx, mz))
        length = math.hypot(x1 - x0, z1 - z0)
        door_side = i == 1
        if not door_side:
            b.box("stone", (mx, 0.42, mz), (length + 0.07, 0.84, 0.14), turn, bevel=0.012)
            b.box("sill", (mx, 0.87, mz), (length + 0.12, 0.07, 0.22), turn, bevel=0.015)
            b.box("brass", (mx, 1.45, mz), (length, 0.028, 0.03), turn)
        b.box("brass", (mx, 2.05, mz), (length + 0.05, 0.09, 0.09), turn)
        b.tube("brass", (x0, 0.0, z0), (x0, 2.08, z0), 0.035, 8)
        # The roof: a segment of the cap and its ridge.
        k = 1.22
        b.face("copper", [(x0 * k, 2.1, z0 * k), (x1 * k, 2.1, z1 * k), (x1 * 0.28, 2.72, z1 * 0.28), (x0 * 0.28, 2.72, z0 * 0.28)])
        b.face("copper", [(x0 * k, 2.1, z0 * k), (x0 * 0.28, 2.06, z0 * 0.28), (x1 * 0.28, 2.06, z1 * 0.28), (x1 * k, 2.1, z1 * k)])
        b.tube("copper", (x0 * k, 2.11, z0 * k), (x0 * 0.28, 2.73, z0 * 0.28), 0.025, 6)
        b.tube("copper", (x0 * k, 2.1, z0 * k), (x1 * k, 2.1, z1 * k), 0.035, 6)
    b.tube("copper", (0, 2.7, 0), (0, 2.9, 0), 0.3, 16, top=0.2)
    b.torus("copper", (0, 2.98, 0), 0.13, 0.085, rx(0), 16, 10)
    b.tube("copper", (0, 3.0, 0), (0, 3.14, 0), 0.12, 12, top=0.02)
    b.tube("iron", (0, 3.1, 0), (0, 3.45, 0), 0.012, 6)
    # The lamp's table and its brass reservoir.
    b.tube("iron", (0, 0.0, 0), (0, 0.8, 0), 0.09, 10)
    b.tube("brass", (0, 0.8, 0), (0, 0.86, 0), 0.36, 20)
    b.tube("brass", (0, 0.86, 0), (0, 1.08, 0), 0.19, 18, top=0.14)
    b.tube("brass", (0, 1.08, 0), (0, 1.16, 0), 0.06, 12)
    for i in range(3):
        a = math.tau * i / 3 + 0.4
        b.tube("brass", (math.cos(a) * 0.14, 1.05, math.sin(a) * 0.14), (math.cos(a) * 0.1, 1.75, math.sin(a) * 0.1), 0.012, 6)
    b.tube("brass", (0, 1.74, 0), (0, 1.84, 0), 0.14, 16, top=0.06)
    b.write("lamp_house", 35.0)


def lens():
    """The ribbed lens over the flame: rings of glass that will glow."""
    b = Build()
    for i in range(7):
        y = 1.2 + i * 0.072
        r = 0.135 * math.sin(math.pi * (i + 1) / 8) ** 0.5
        b.torus("lens", (0, y, 0), r, 0.021, rx(0), 20, 6)
    b.tube("lens", (0, 1.18, 0), (0, 1.68, 0), 0.05, 12)
    b.write("lens")


def lantern_glass():
    b = Build()
    n, r = 8, 1.0
    pts = [(math.cos(math.tau * (i + 0.5) / n) * r, math.sin(math.tau * (i + 0.5) / n) * r) for i in range(n)]
    for i in range(n):
        if i == 1:
            continue
        (x0, z0), (x1, z1) = pts[i], pts[(i + 1) % n]
        b.face("glass", [(x0, 0.9, z0), (x1, 0.9, z1), (x1, 2.02, z1), (x0, 2.02, z0)])
    b.write("lantern_glass")


def pump():
    """A brass hand pump on its oil tank with a pressure gauge; the handle is its own model."""
    b = Build()
    b.tube("brass", (-0.3, 0.3, 0), (0.3, 0.3, 0), 0.2, 20)
    for x in (-0.3, 0.3):
        b.tube("brass", (x - 0.02, 0.3, 0), (x + 0.02, 0.3, 0), 0.215, 20)
        b.box("iron", (x * 0.7, 0.07, 0), (0.07, 0.14, 0.36))
    b.tube("brass", (-0.12, 0.45, 0), (-0.12, 0.82, 0), 0.055, 14)
    b.tube("iron", (-0.12, 0.82, 0), (-0.12, 0.86, 0), 0.07, 14)
    b.tube("copper", (0.18, 0.48, 0), (0.18, 0.66, 0), 0.016, 8)
    b.tube("copper", (0.18, 0.66, 0), (0.42, 0.9, -0.1), 0.016, 8)
    b.tube("brass", (0.18, 0.66, 0.0), (0.18, 0.66, 0.06), 0.075, 20)
    b.tube("dial", (0.18, 0.66, 0.06), (0.18, 0.66, 0.064), 0.062, 20)
    b.tube("black", (0.18, 0.66, 0.066), (0.215, 0.69, 0.066), 0.004, 5)
    b.write("pump")
    h = Build()
    h.tube("steel", (0, -0.1, 0), (0, 0.22, 0), 0.016, 8)
    h.tube("steel", (-0.13, 0.22, 0), (0.13, 0.22, 0), 0.016, 8)
    for x in (-0.13, 0.13):
        h.tube("wood", (x - 0.045, 0.22, 0), (x + 0.045, 0.22, 0), 0.03, 10)
    h.write("pump_handle")


def flare():
    """A road flare, held upright; the flame sits at its top, 0.26."""
    b = Build()
    b.tube("red", (0, 0, 0), (0, 0.22, 0), 0.018, 10)
    b.tube("black", (0, -0.02, 0), (0, 0.04, 0), 0.021, 10)
    b.tube("black", (0, 0.22, 0), (0, 0.26, 0), 0.02, 10, top=0.012)
    b.write("flare")


def tower():
    """The church tower to take a bearing on, 16 m of stone under an 8 m slate spire."""
    b = Build()
    w = 2.3
    b.box("stone", (0, 7.0, 0), (w * 2, 14.0, w * 2), bevel=0.05)
    for y, over in ((0.4, 0.22), (6.4, 0.14), (10.6, 0.14), (14.0, 0.3)):
        b.box("sill", (0, y, 0), (w * 2 + over * 2, 0.3, w * 2 + over * 2), bevel=0.05)
    for x in (-w, w):
        for z in (-w, w):
            b.box("stone", (x, 5.0, z), (0.8, 10.0, 0.8), bevel=0.06)
            b.box("sill", (x, 10.2, z), (0.9, 0.3, 0.9), bevel=0.08)
            b.tube("sill", (x * 0.98, 14.0, z * 0.98), (x * 0.98, 15.6, z * 0.98), 0.22, 6, top=0.0)
    for turn in (0, 90, 180, 270):
        m = math.radians(turn)

        def at(u, y, d):
            return (u * math.cos(m) + d * math.sin(m), y, -u * math.sin(m) + d * math.cos(m))
        for u in (-0.75, 0.75):
            b.box("black", at(u, 12.2, w), (0.8, 2.0, 0.06), turn)
            b.tube("black", at(u, 13.2, w - 0.03), at(u, 13.2, w + 0.03), 0.4, 12)
            for i in range(6):
                b.box("louvre", at(u, 11.4 + i * 0.3, w + 0.05), (0.74, 0.05, 0.12), turn, tilt=("X", 25))
            b.torus("sill", at(u, 13.2, w + 0.04), 0.46, 0.07, rz(turn) @ rx(90), 14, 6, arc=0.5)
        b.box("sill", at(0, 12.2, w + 0.03), (0.22, 2.3, 0.14), turn)
        b.tube("clock", at(0, 8.6, w), at(0, 8.6, w + 0.06), 0.85, 28)
        b.torus("sill", at(0, 8.6, w + 0.07), 0.92, 0.09, rz(turn) @ rx(90), 28, 6)
        b.box("black", at(0, 8.88, w + 0.09), (0.07, 0.62, 0.02), turn)
        b.box("black", at(0.2, 8.6, w + 0.09), (0.45, 0.07, 0.02), turn)
        for i in range(12):
            a = math.tau * i / 12
            b.box("black", at(math.sin(a) * 0.68, 8.6 + math.cos(a) * 0.68, w + 0.075), (0.07, 0.07, 0.02), turn)
        b.box("black", at(0, 3.6, w + 0.02), (0.5, 1.4, 0.05), turn)
    # The spire, eight sided.
    n = 8
    ring = [(math.cos(math.tau * (i + 0.5) / n) * 2.35, math.sin(math.tau * (i + 0.5) / n) * 2.35) for i in range(n)]
    for i in range(n):
        (x0, z0), (x1, z1) = ring[i], ring[(i + 1) % n]
        b.face("slate", [(x0, 14.1, z0), (x1, 14.1, z1), (0, 23.0, 0)])
        b.tube("sill", (x0, 14.1, z0), (0, 23.0, 0), 0.06, 5)
    b.tube("iron", (0, 22.8, 0), (0, 24.3, 0), 0.04, 6)
    b.box("iron", (0, 23.9, 0), (0.8, 0.05, 0.05))
    b.box("iron", (0.25, 24.2, 0), (0.45, 0.22, 0.02))
    b.write("tower", 35.0)


def beacon():
    """The green beacon on the slip's sea side: a banded post, a caged lamp 5 m up."""
    b = Build()
    b.tube("iron", (0, 0, 0), (0, 0.3, 0), 0.45, 14, top=0.3)
    for i in range(8):
        b.tube("beacon_green" if i % 2 else "white", (0, 0.3 + i * 0.6, 0), (0, 0.9 + i * 0.6, 0), 0.16 - i * 0.006, 12)
    b.tube("iron", (0, 5.1, 0), (0, 5.2, 0), 0.34, 14)
    for i in range(8):
        a = math.tau * i / 8
        b.tube("iron", (math.cos(a) * 0.3, 5.2, math.sin(a) * 0.3), (math.cos(a) * 0.3, 5.85, math.sin(a) * 0.3), 0.012, 5)
    b.torus("iron", (0, 5.85, 0), 0.3, 0.018, rx(90 * 0), 16, 6)
    b.tube("iron", (0, 5.9, 0), (0, 6.1, 0), 0.26, 14, top=0.06)
    for x in (-0.12, 0.12):
        b.tube("iron", (x, 0.3, 0.19), (x, 5.1, 0.14), 0.012, 5)
    for i in range(16):
        b.tube("iron", (-0.12, 0.6 + i * 0.29, 0.19 - i * 0.003), (0.12, 0.6 + i * 0.29, 0.19 - i * 0.003), 0.009, 5)
    b.write("beacon")


def scanned(name, model, triangles, size, keep="."):
    """A scanned CC0 prop, thinned, with small textures, standing on the origin."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(f"{src}/{model}/{model}_1k.gltf"))
    parts = [o for o in bpy.context.scene.objects if o.type == "MESH" and re.search(keep, o.name)]
    for o in bpy.context.scene.objects:
        o.select_set(o in parts)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.make_single_user(object=True, obdata=True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(parts) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    for other in list(bpy.context.scene.objects):
        if other != o:
            bpy.data.objects.remove(other)
    count = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if count > triangles:
        mod = o.modifiers.new("thin", "DECIMATE")
        mod.ratio = triangles / count
        bpy.ops.object.modifier_apply(modifier="thin")
    pts = [o.matrix_world @ v.co for v in o.data.vertices]
    low = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    high = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    o.data.transform(Matrix.Translation(Vector((-(low.x + high.x) / 2, -(low.y + high.y) / 2, -low.z))))
    for image in bpy.data.images:
        if image.size[0] > size:
            image.scale(size, size)
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(f"{out}/{name}.glb"), export_format="GLB",
                              export_yup=True, export_image_format="JPEG", export_jpeg_quality=85)
    print("made", name, count, "->", triangles, tuple(round(v, 2) for v in (high - low)))


ALL = [ladder, chain, net, weed, door, padlock, horn, release, chain_load, lamp_house, lens, lantern_glass, pump, flare, tower, beacon]
SCANS = [("chair", "SchoolChair_01", 1400, 512), ("kettle", "vintage_electric_kettle", 1600, 512),
         ("tidebook", "binder_notebook", 600, 512), ("radio", "vintage_radio_transceiver", 1800, 512),
         ("tyre", "old_tyre", 1100, 512), ("lifebuoy", "lifebuoy", 700, 512)]
only = sys.argv[sys.argv.index("--") + 3:]
for make in ALL:
    if not only or make.__name__ in only:
        make()
for row in SCANS:
    if not only or row[0] in only:
        scanned(*row)
