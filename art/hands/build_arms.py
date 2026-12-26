# Builds the two arms: gloves from the CC0 "Hand  - Realistic" mesh, jacket sleeves, cuff strap
# and watch, skinned to a small skeleton. Writes arm_right.glb and arm_left.glb into the game and
# the unwrapped triangles into a work folder for paint.py. Run from the project root:
#   tools/blender/.../blender.exe -b --factory-startup -t 3 -P art/hands/build_arms.py -- <game dir> <work dir>
import bpy, bmesh, sys, os, math
import numpy as np
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import common as C

GAME, WORK = sys.argv[-2], sys.argv[-1]
os.makedirs(WORK, exist_ok=True)
# The joints and skin that solver.py needs are kept in the project.
DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "data")
os.makedirs(DATA, exist_ok=True)
SOURCE = "C:/projects/BattleGrounds/downloads/human-meshes/human_base_meshes_bundle.blend"
OUT = os.path.join(GAME, "weapons/viewmodel/hands/model")
os.makedirs(OUT, exist_ok=True)

# Part numbers, read again by paint.py.
GLOVE, STRAP, METAL, SLEEVE, CUFF, TAB, BUTTON, CASE, DIAL, BAND = range(10)


def b(p):
    """Game frame to the Blender frame that the glTF exporter turns back into it."""
    return (float(p[0]), float(-p[2]), float(p[1]))


def source_hand():
    """The base hand with one level of its sculpted detail, in the game's wrist frame."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with bpy.data.libraries.load(SOURCE) as (src, dst):
        dst.objects = ["Hand  - Realistic"]
    o = dst.objects[0]
    bpy.context.scene.collection.objects.link(o)
    for m in o.modifiers:
        if m.type == 'MULTIRES':
            m.levels = 1
    mesh = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bm = bmesh.new()
    bm.from_mesh(mesh)
    # Cut the arm stub short; the sleeve takes over from here.
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0.042),
                           plane_no=(0, 0, 1), clear_outer=True)
    bm.normal_update()
    verts = np.array([(-v.co.x, -v.co.y, v.co.z) for v in bm.verts])
    bm.verts.index_update()
    faces = [[v.index for v in f.verts] for f in bm.faces]
    bm.free()
    bpy.data.objects.remove(o)
    return verts, faces


def normals_of(verts, faces):
    n = np.zeros_like(verts)
    for f in faces:
        p = verts[f]
        fn = np.cross(p - p.mean(0), np.roll(p, -1, 0) - p.mean(0)).sum(0)
        n[f] += fn
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)


def smooth01(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def thicken(verts, faces):
    """Leather over skin: push out, and raise the knuckle panel on the back."""
    n = normals_of(verts, faces)
    joints = C.joints_from(verts)
    out = verts + n * 0.0011
    back = smooth01(n[:, 1], 0.35, 0.8)
    for name in C.FINGERS:
        k = joints[name][0]
        d = np.linalg.norm((verts - k)[:, [0, 2]] / [1.0, 1.25], axis=1)
        out += n * (back * (1 - smooth01(d, 0.006, 0.0125)) * 0.0019)[:, None]
    # Padded fingertips.
    for name in C.FINGERS + ["thumb"]:
        d = np.linalg.norm(verts - joints[name][3], axis=1)
        out += n * ((1 - smooth01(d, 0.012, 0.026)) * 0.0006)[:, None]
    return out


class Part:
    """Vertices and faces being gathered, with a part number for each face."""

    def __init__(self):
        self.v, self.f, self.p, self.uv = [], [], [], []

    def add(self, verts, faces, part, uvs=None):
        base = len(self.v)
        self.v.extend(np.asarray(v, float) for v in verts)
        for i, face in enumerate(faces):
            self.f.append([base + k for k in face])
            self.p.append(part)
            self.uv.append(uvs[i] if uvs else [(0.0, 0.0)] * len(face))

    def mirror(self):
        out = Part()
        out.v = [v * [-1, 1, 1] for v in self.v]
        out.f = [f[::-1] for f in self.f]
        out.p = list(self.p)
        out.uv = [u[::-1] for u in self.uv]
        return out


def grid(rings, closed=True):
    """Faces joining rings of equal length."""
    n = len(rings[0])
    faces = []
    for r in range(len(rings) - 1):
        for i in range(n if closed else n - 1):
            a, c = r * n + i, r * n + (i + 1) % n
            faces.append([a, c, c + n, a + n])
    return faces


def outward(verts, faces, centre):
    """Wind the faces so they point away from the centre line."""
    total = 0.0
    for f in faces:
        p = np.array([verts[k] for k in f])
        fn = np.cross(p[1] - p[0], p[2] - p[0])
        mid = p.mean(0)
        total += np.dot(fn, mid - centre(mid))
    return faces if total > 0 else [f[::-1] for f in faces]


class Surface:
    """Finds the glove's skin by casting inwards towards the wrist's centre line."""

    def __init__(self, verts, faces):
        self.tree = BVHTree.FromPolygons([Vector(v) for v in verts], faces)
        self.verts = verts

    def centre(self, z):
        near = np.abs(self.verts[:, 2] - z) < 0.007
        p = self.verts[near]
        return np.array([(p[:, 0].min() + p[:, 0].max()) / 2, (p[:, 1].min() + p[:, 1].max()) / 2, z])

    def radius(self, z, a):
        c = self.centre(z)
        d = np.array([math.cos(a), math.sin(a), 0.0])
        hit = self.tree.ray_cast(Vector(c + d * 0.09), Vector(-d), 0.09)
        return 0.09 - hit[3] if hit[0] else 0.03


def band(out, skin, z0, width, lift, thick, part, around=36):
    """A strap round the wrist with rounded edges, following the skin under it."""
    profile = [(0.0, lift - thick * 0.6), (0.06, lift + thick * 0.55), (0.18, lift + thick), (0.82, lift + thick),
               (0.94, lift + thick * 0.55), (1.0, lift - thick * 0.6)]
    rings = []
    for s, h in profile:
        z = z0 + width * s
        c = skin.centre(z0 + width * 0.5)
        ring = []
        for i in range(around):
            a = math.tau * i / around
            r = skin.radius(z, a) + h
            ring.append(np.array([c[0] + math.cos(a) * r, c[1] + math.sin(a) * r, z]))
        rings.append(ring)
    verts = [v for ring in rings for v in ring]
    c = skin.centre(z0 + width * 0.5)
    out.add(verts, outward(verts, grid(rings), lambda m: np.array([c[0], c[1], m[2]])), part)


def rounded_box(out, at, ax, ay, az, size, bevel, part):
    """A bevelled block; ax, ay, az are its directions."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=2, affect='EDGES', profile=0.7)
    bm.verts.index_update()
    M = np.array([ax, ay, az]).T
    if np.linalg.det(M) < 0:
        M[:, 0] *= -1
    verts = [at + M @ np.array(v.co) for v in bm.verts]
    out.add(verts, [[v.index for v in f.verts] for f in bm.faces], part)
    bm.free()


def disc(out, at, normal, side, profile, part, sides=28, cap=True, cap_part=None):
    """A turned shape: profile is a list of (radius, height) along the normal."""
    n = C.unit(normal)
    u = C.unit(side - n * np.dot(side, n))
    w = np.cross(n, u)
    rings = [[at + n * h + (u * math.cos(math.tau * i / sides) + w * math.sin(math.tau * i / sides)) * r
              for i in range(sides)] for r, h in profile]
    verts = [v for ring in rings for v in ring]
    out.add(verts, grid(rings), part)
    if cap:
        out.add(rings[-1], [list(range(sides))], part if cap_part is None else cap_part)


def glove_extras(out, skin, left):
    if left:
        band(out, skin, -0.009, 0.011, 0.0012, 0.0012, STRAP)
        return
    band(out, skin, -0.008, 0.019, 0.0014, 0.0014, STRAP)
    # A tongue of the strap with its snap, on the back of the wrist.
    c = skin.centre(0.0015)
    a = math.radians(118)
    n = np.array([math.cos(a), math.sin(a), 0.0])
    t = np.array([-math.sin(a), math.cos(a), 0.0])
    top = c + n * (skin.radius(0.0015, a) + 0.0036)
    rounded_box(out, top, t, n, np.array([0, 0, 1.0]), (0.024, 0.0028, 0.015), 0.0012, STRAP)
    disc(out, top + n * 0.0014 + t * 0.006, n, t, [(0.0048, 0.0), (0.0046, 0.0012), (0.0032, 0.0022)], METAL, 16)


def sleeve(out, skin, left):
    """The jacket sleeve from over the glove's cuff to past the elbow, with cloth folds."""
    rng = np.random.default_rng(31 if left else 12)
    z0 = 0.034 if left else 0.021
    wrist = skin.centre(0.03)
    rx = 0.5 * (skin.radius(0.03, 0) + skin.radius(0.03, math.pi))
    ry = 0.5 * (skin.radius(0.03, math.pi / 2) + skin.radius(0.03, -math.pi / 2))
    around = 60
    zs = [z0 + s for s in [0.0, 0.0016, 0.004, 0.01, 0.018, 0.026, 0.0295, 0.0315, 0.034]]
    z = z0 + 0.0375
    while z < 0.40:
        zs.append(z)
        z += 0.0048 if z < 0.17 else (0.008 if z < 0.24 else 0.02)
    zs.append(0.42)
    # Creases where the cloth bunches above the cuff: place, width, height, slant, side.
    creases = []
    at = z0 + 0.045
    while at < 0.19:
        creases.append((at + rng.uniform(-0.004, 0.004), rng.uniform(0.0042, 0.0075),
                        rng.uniform(0.0028, 0.0058) * (1.2 - at * 2.5), rng.uniform(-0.016, 0.016),
                        rng.uniform(0, math.tau), rng.uniform(0.25, 1.0)))
        at += rng.uniform(0.014, 0.022)
    for k in range(5):
        creases.append((rng.uniform(0.2, 0.36), rng.uniform(0.008, 0.014), rng.uniform(0.003, 0.006),
                        rng.uniform(-0.04, 0.04), rng.uniform(0, math.tau), 1.0))

    def shape(z, a):
        s = z - z0
        grow = smooth01(np.array(z), 0.03, 0.27)
        ax = rx + 0.0062 + (0.051 - rx - 0.0062) * grow + max(z - 0.27, 0) * 0.07
        ay = ry + 0.0062 + (0.047 - ry - 0.0062) * grow + max(z - 0.27, 0) * 0.07
        lift = 0.0
        if s < 0.0325:
            # The stitched cuff: tight, with a rolled edge and a step where it ends.
            lift = -0.0016 * (s < 0.0012) + 0.0012 * math.exp(-((s - 0.004) / 0.003) ** 2)
            lift += 0.0014 * float(smooth01(np.array(s), 0.02, 0.03))
        else:
            lift += 0.0048 * math.exp(-((s - 0.05) / 0.015) ** 2) + 0.0014
            for cz, w, h, slant, phase, one_side in creases:
                d = (z - cz - slant * math.sin(a + phase) - 0.004 * math.sin(2 * a + phase * 2)) / w
                if abs(d) < 3:
                    fade = 1 - one_side * (0.5 - 0.5 * math.cos(a - phase))
                    lift += h * fade * (math.exp(-d * d) - 0.55 * math.exp(-(d - 1.35) ** 2))
            lift += 0.0032 * noise.noise(Vector((math.cos(a) * 1.7, math.sin(a) * 1.7, z * 22 + (7 if left else 0))))
        # Cloth hangs below the arm and lies close above it.
        lift += max(-math.sin(a), 0) * 0.006 * float(smooth01(np.array(s), 0.03, 0.12))
        cx, cy = wrist[0] * (1 - grow), wrist[1] * (1 - grow)
        return np.array([cx + math.cos(a) * (ax + lift), cy + math.sin(a) * (ay + lift), z])

    # The seam of the tube (and of its picture) runs underneath.
    angles = [-math.pi / 2 + math.tau * i / around for i in range(around + 1)]
    rings = [[shape(z, a) for a in angles] for z in zs]
    # Turn the edge in, so the opening has depth.
    lip = [shape(z0, a) for a in angles]
    for inset, dz in [(0.0022, -0.0008), (0.0045, 0.002), (0.005, 0.016)]:
        ring = []
        for a, p in zip(angles, lip):
            d = np.array([math.cos(a), math.sin(a), 0.0])
            ring.append(p - d * inset + np.array([0, 0, dz]))
        rings.insert(0, ring)
        zs.insert(0, z0 - 0.001)
    verts = [v for ring in rings for v in ring]
    n = around + 1
    faces, uvs, parts = [], [], []
    for r in range(len(rings) - 1):
        for i in range(around):
            a = r * n + i
            faces.append([a, a + 1, a + 1 + n, a + n])
            v0 = 0.02 + 0.82 * (zs[r] - z0) / (0.42 - z0) - (0.004 * (3 - r) if r < 3 else 0)
            v1 = 0.02 + 0.82 * (zs[r + 1] - z0) / (0.42 - z0) - (0.004 * (2 - r) if r < 2 else 0)
            u0, u1 = i / around, (i + 1) / around
            uvs.append([(u0, v0), (u1, v0), (u1, v1), (u0, v1)])
            parts.append(CUFF if zs[r] < z0 + 0.031 else SLEEVE)
    if outward(verts, faces, lambda m: np.array([0, 0, m[2]])) is not faces:
        faces, uvs = [f[::-1] for f in faces], [u[::-1] for u in uvs]
    base = len(out.v)
    out.v.extend(verts)
    for f, u, p in zip(faces, uvs, parts):
        out.f.append([base + k for k in f])
        out.uv.append(u)
        out.p.append(p)

    # A buttoned tab across the cuff, on the back towards the thumb.
    a = math.radians(125 if not left else 112)
    at = shape(z0 + 0.018, a)
    nrm = np.array([math.cos(a), math.sin(a), 0.0])
    t = np.array([-math.sin(a), math.cos(a), 0.0])
    rounded_box(out, at + nrm * 0.0018, t, nrm, np.array([0, 0, 1.0]), (0.036, 0.0032, 0.017), 0.0012, TAB)
    disc(out, at + nrm * 0.0034 - t * 0.009, nrm, t, [(0.0056, 0.0), (0.0056, 0.0016), (0.0038, 0.0024)], BUTTON, 18)


def watch(out, skin):
    """A plain steel watch with a dark dial, on the back of the left wrist."""
    z = 0.0165
    band(out, skin, z - 0.009, 0.018, 0.0015, 0.0013, BAND)
    c = skin.centre(z)
    a = math.radians(80)
    n = np.array([math.cos(a), math.sin(a), 0.0])
    t = np.array([-math.sin(a), math.cos(a), 0.0])
    at = c + n * (skin.radius(z, a) + 0.0026)
    disc(out, at, n, t, [(r * 0.9, h) for r, h in [(0.0176, 0.0), (0.019, 0.0022), (0.019, 0.0058),
                         (0.0178, 0.0078), (0.0158, 0.0084), (0.0148, 0.0068)]], CASE, 32, True, DIAL)
    for dz in (-0.0158, 0.0158):
        for dx in (-0.0095, 0.0095):
            rounded_box(out, at + np.array([0, 0, dz]) + t * dx + n * 0.002, t, n, np.array([0, 0, 1.0]),
                        (0.0036, 0.0036, 0.008), 0.0012, CASE)
    disc(out, at + t * 0.0172 + n * 0.0042, t, n, [(0.0026, 0.0), (0.0028, 0.0034), (0.0018, 0.0042)], CASE, 12)
    np.save(os.path.join(WORK, "watch.npy"), np.array([at + n * 0.0068, n, t]))


def make_object(name, part):
    me = bpy.data.meshes.new(name)
    me.from_pydata([b(v) for v in part.v], [], part.f)
    me.update()
    uv = me.uv_layers.new(name="UVMap")
    k = 0
    for face_uv in part.uv:
        for u in face_uv:
            uv.data[k].uv = u
            k += 1
    attr = me.attributes.new("part", 'INT', 'FACE')
    attr.data.foreach_set("value", np.array(part.p, np.int32))
    for p in me.polygons:
        p.use_smooth = True
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    # Tangents need triangles and quads only.
    bm0 = bmesh.new()
    bm0.from_mesh(me)
    bmesh.ops.triangulate(bm0, faces=[f for f in bm0.faces if len(f.verts) > 4])
    bm0.to_mesh(me)
    bm0.free()
    # Hard edges stay hard only on the small metal and leather pieces.
    bm = bmesh.new()
    bm.from_mesh(me)
    layer = bm.faces.layers.int["part"]
    for e in bm.edges:
        if len(e.link_faces) == 2 and e.link_faces[0][layer] in (METAL, BUTTON, CASE, DIAL, TAB):
            e.smooth = e.calc_face_angle(0) < math.radians(48)
    bm.to_mesh(me)
    bm.free()
    return o


def select(objects):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]


def unwrap(objects, rect, only=None):
    """Unwrap faces (all, or those of the parts in only) and pack them into rect."""
    select(objects)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.context.tool_settings.mesh_select_mode = (False, False, True)
    for o in objects:
        bm = bmesh.from_edit_mesh(o.data)
        layer = bm.faces.layers.int["part"]
        for f in bm.faces:
            f.select_set(only is None or f[layer] in only)
        bmesh.update_edit_mesh(o.data)
    bpy.ops.uv.smart_project(angle_limit=math.radians(72), island_margin=0.006, area_weight=0.0)
    bpy.ops.object.mode_set(mode='OBJECT')
    lo, hi = np.array([9.0, 9.0]), np.array([-9.0, -9.0])
    loops = []
    for o in objects:
        parts = np.zeros(len(o.data.polygons), np.int32)
        o.data.attributes["part"].data.foreach_get("value", parts)
        for p in o.data.polygons:
            if only is None or parts[p.index] in only:
                for li in p.loop_indices:
                    u = o.data.uv_layers[0].data[li].uv
                    loops.append((o, li))
                    lo = np.minimum(lo, u)
                    hi = np.maximum(hi, u)
    scale = min((rect[2] - rect[0]) / (hi[0] - lo[0]), (rect[3] - rect[1]) / (hi[1] - lo[1]))
    for o, li in loops:
        d = o.data.uv_layers[0].data[li]
        d.uv = (rect[0] + (d.uv[0] - lo[0]) * scale, rect[1] + (d.uv[1] - lo[1]) * scale)


def smooth_weights(W, faces, rounds):
    edges = {tuple(sorted((f[i], f[(i + 1) % len(f)]))) for f in faces for i in range(len(f))}
    e = np.array(list(edges))
    for _ in range(rounds):
        total = np.zeros_like(W)
        count = np.zeros(len(W))
        for a, c in ((0, 1), (1, 0)):
            np.add.at(total, e[:, a], W[e[:, c]])
            np.add.at(count, e[:, a], 1)
        W = 0.5 * W + 0.5 * total / np.maximum(count, 1)[:, None]
    return W


def weights(verts, faces, joints, names):
    """How much each bone carries each point of the glove."""
    index = {n: i for i, n in enumerate(names)}
    W = np.zeros((len(verts), len(names)))
    reach = []
    for name in C.FINGERS + ["thumb"]:
        J = joints[name]
        dist = np.full(len(verts), 9.0)
        along = np.zeros(len(verts))
        start = 0.0
        for i in range(3):
            d = J[i + 1] - J[i]
            L = np.linalg.norm(d)
            d = d / L
            t = (verts - J[i]) @ d
            tc = np.clip(t, -0.012 if i == 0 else 0.0, L)
            dd = np.linalg.norm(verts - J[i] - d * tc[:, None], axis=1)
            take = dd < dist
            free = t if i == 0 else (np.maximum(t, 0) if i == 1 else np.maximum(t, 0))
            along[take] = start + free[take]
            dist[take] = dd[take]
            start += L
        reach.append((dist, along))
    dists = np.array([r[0] for r in reach])
    # The thumb's fat heel reaches further into the palm than a finger does.
    score = dists.copy()
    score[4] *= 0.72
    owner = np.argmin(score, axis=0)
    for f, name in enumerate(C.FINGERS + ["thumb"]):
        J = joints[name]
        dist, s = reach[f]
        L1 = np.linalg.norm(J[1] - J[0])
        L2 = np.linalg.norm(J[2] - J[1])
        mine = owner == f
        if name == "thumb":
            root = smooth01(s, -0.004, 0.038) * (1 - smooth01(dist, 0.017, 0.032))
            j2, j3 = smooth01(s, L1 - 0.009, L1 + 0.009), smooth01(s, L1 + L2 - 0.007, L1 + L2 + 0.007)
        else:
            root = smooth01(s, -0.011, 0.011) * (1 - smooth01(dist, 0.015, 0.024))
            j2, j3 = smooth01(s, L1 - 0.008, L1 + 0.008), smooth01(s, L1 + L2 - 0.006, L1 + L2 + 0.006)
        root = np.where(mine, root, 0.0)
        W[:, index[name + "1"]] = root * (1 - j2)
        W[:, index[name + "2"]] = root * j2 * (1 - j3)
        W[:, index[name + "3"]] = root * j2 * j3
    rest = 1 - W.sum(1)
    x = verts[:, 0]
    down = smooth01(-verts[:, 2], 0.035, 0.08)
    pinky = smooth01(x, 0.012, 0.03) * down
    ring = smooth01(x, -0.004, 0.012) * (1 - smooth01(x, 0.012, 0.03)) * down
    W[:, index["palm_pinky"]] = rest * pinky
    W[:, index["palm_ring"]] = rest * ring
    W[:, index["hand"]] = rest * (1 - pinky - ring)
    W = smooth_weights(W, faces, 2)
    fore = smooth01(verts[:, 2], -0.016, 0.022)
    W *= (1 - fore)[:, None]
    W[:, index["forearm"]] += fore
    # Keep the four strongest.
    order = np.argsort(-W, axis=1)
    np.put_along_axis(W, order[:, 4:], 0.0, axis=1)
    return W / W.sum(1, keepdims=True)


def rig(side, joints):
    """The skeleton. The wrist is its root, so placing the root places the hand."""
    heads = C.palm_heads(joints)
    bones = [("wrist", None, (0, 0, 0), (0, 0.03, 0)), ("forearm", "wrist", (0, 0, 0), (0, 0, 0.25)),
             ("hand", "wrist", (0, 0, 0), (0, 0, -0.05))]
    for name in ("ring", "pinky"):
        bones.append(("palm_" + name, "hand", heads[name], joints[name][0]))
    for name in C.FINGERS + ["thumb"]:
        parent = "palm_" + name if name in heads else "hand"
        for i in range(3):
            bones.append(("%s%d" % (name, i + 1), parent, joints[name][i], joints[name][i + 1]))
            parent = "%s%d" % (name, i + 1)
    arm = bpy.data.armatures.new("Rig_" + side)
    ob = bpy.data.objects.new("Rig", arm)
    bpy.context.scene.collection.objects.link(ob)
    select([ob])
    bpy.ops.object.mode_set(mode='EDIT')
    for name, parent, head, tail in bones:
        e = arm.edit_bones.new(name)
        e.head, e.tail = b(head), b(tail)
        if parent:
            e.parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    return ob, [bn[0] for bn in bones]


def skin_to(o, armature, names, W):
    for i, name in enumerate(names):
        g = o.vertex_groups.new(name=name)
        for v in np.nonzero(W[:, i] > 0.001)[0]:
            g.add([int(v)], float(W[v, i]), 'REPLACE')
    o.parent = armature
    o.modifiers.new("skin", 'ARMATURE').object = armature


def occlusion(objects):
    """How open each vertex is to the sky around it, 0 to 1."""
    verts, faces = [], []
    for o in objects:
        base = len(verts)
        verts += [v.co.copy() for v in o.data.vertices]
        faces += [[base + i for i in p.vertices] for p in o.data.polygons]
    tree = BVHTree.FromPolygons(verts, faces)
    rng = np.random.default_rng(5)
    dirs = rng.normal(size=(48, 3))
    dirs /= np.linalg.norm(dirs, axis=1, keepdims=True)
    out = []
    for o in objects:
        ao = np.ones(len(o.data.vertices))
        for i, v in enumerate(o.data.vertices):
            n = np.array(v.normal)
            hits = 0.0
            for d in dirs:
                d = d + n
                length = np.linalg.norm(d)
                if length < 0.2:
                    continue
                hit = tree.ray_cast(v.co + v.normal * 0.0004, Vector(d / length), 0.035)
                if hit[0]:
                    hits += 1 - hit[3] / 0.035 * 0.6
            ao[i] = 1 - hits / len(dirs)
        out.append(ao)
    return out


def dump(path, objects, aos):
    """Every triangle with what paint.py needs, positions back in the game's frame."""
    keys = {k: [] for k in ("uv", "pos", "nrm", "tan", "sign", "ao", "part", "side")}
    for side, (o, ao) in enumerate(zip(objects, aos)):
        me = o.data
        me.calc_tangents()
        me.calc_loop_triangles()
        parts = np.zeros(len(me.polygons), np.int32)
        me.attributes["part"].data.foreach_get("value", parts)
        def g(v):
            return (v[0], v[2], -v[1])
        for t in me.loop_triangles:
            keys["uv"].append([tuple(me.uv_layers[0].data[i].uv) for i in t.loops])
            keys["pos"].append([g(me.vertices[i].co) for i in t.vertices])
            keys["nrm"].append([g(me.corner_normals[i].vector) for i in t.loops])
            keys["tan"].append([g(me.loops[i].tangent) for i in t.loops])
            keys["sign"].append(me.loops[t.loops[0]].bitangent_sign)
            keys["ao"].append([ao[i] for i in t.vertices])
            keys["part"].append(parts[t.polygon_index])
            keys["side"].append(side % 2)
    np.savez(path, **{k: np.array(v) for k, v in keys.items()})


hand_verts, hand_faces = source_hand()
hand_verts = thicken(hand_verts, hand_faces)
joints = C.joints_from(hand_verts)
skin = Surface(hand_verts, hand_faces)
np.savez(os.path.join(DATA, "hand.npz"), verts=hand_verts, **{"j_" + k: v for k, v in joints.items()})

gloves, sleeves = {}, {}
for side in ("right", "left"):
    left = side == "left"
    # Both sides are built as right arms and then mirrored, except where they differ.
    g = Part()
    g.add(hand_verts, hand_faces, GLOVE)
    s = Part()
    mirrored_skin = skin
    glove_extras(g, skin, left)
    sleeve(s, skin, left)
    if left:
        watch(s, skin)
        g, s = g.mirror(), s.mirror()
        w = np.load(os.path.join(WORK, "watch.npy"))
        np.save(os.path.join(WORK, "watch.npy"), w * [-1, 1, 1])
    gloves[side] = make_object("Glove_" + side, g)
    sleeves[side] = make_object("Sleeve_" + side, s)
    sleeves[side]["skin_count"] = len(s.v)

unwrap([gloves["right"], gloves["left"]], (0.004, 0.004, 0.996, 0.996))
# Sleeves already have tidy tube unwraps: give each half of the picture, small pieces above.
for i, side in enumerate(("right", "left")):
    o = sleeves[side]
    parts = np.zeros(len(o.data.polygons), np.int32)
    o.data.attributes["part"].data.foreach_get("value", parts)
    for p in o.data.polygons:
        if parts[p.index] in (SLEEVE, CUFF):
            for li in p.loop_indices:
                d = o.data.uv_layers[0].data[li].uv
                o.data.uv_layers[0].data[li].uv = (0.003 + i * 0.5 + d[0] * 0.494, d[1])
unwrap([sleeves["right"], sleeves["left"]], (0.004, 0.864, 0.85, 0.996), only={TAB, BUTTON, CASE, BAND})
unwrap([sleeves["left"]], (0.862, 0.864, 0.994, 0.996), only={DIAL})

aos = []
for side in ("right", "left"):
    aos.append(occlusion([gloves[side], sleeves[side]]))
dump(os.path.join(WORK, "glove.npz"), [gloves["right"], gloves["left"]], [aos[0][0], aos[1][0]])
dump(os.path.join(WORK, "sleeve.npz"), [sleeves["right"], sleeves["left"]], [aos[0][1], aos[1][1]])

for side in ("right", "left"):
    mirror = np.array([-1.0, 1, 1]) if side == "left" else np.ones(3)
    J = {k: v * mirror for k, v in joints.items()}
    armature, names = rig(side, J)
    glove, slv = gloves[side], sleeves[side]
    verts = np.array([(v.co.x, v.co.z, -v.co.y) for v in glove.data.vertices])
    faces = [list(p.vertices) for p in glove.data.polygons]
    # Weights are worked out on a right hand, then carried over by the names.
    W = weights(verts * mirror, faces, joints, names)
    skin_to(glove, armature, names, W)
    Ws = np.zeros((len(slv.data.vertices), len(names)))
    Ws[:, names.index("forearm")] = 1
    skin_to(slv, armature, names, Ws)
    glove.name, slv.name = "Glove", "Sleeve"
    select([armature, glove, slv])
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "arm_%s.glb" % side), export_format='GLB',
                              use_selection=True, export_materials='NONE', export_tangents=True,
                              export_animations=False, export_skins=True, export_yup=True,
                              export_def_bones=False, export_attributes=False, export_extras=False)
    np.savez(os.path.join(DATA if side == "right" else WORK, "skin_%s.npz" % side), verts=verts, W=W, names=np.array(names))
    tris = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
    print("TRIANGLES", side, "glove", tris(glove), "sleeve", tris(slv))
    bpy.data.objects.remove(glove)
    bpy.data.objects.remove(slv)
    bpy.data.objects.remove(armature)
