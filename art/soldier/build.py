"""Builds the two soldiers from the CC0 realistic male body: clothes them, adds boots, gloves, vest, belt kit
and headgear, gives every point its bone weights, unwraps everything into one picture, bakes the corner
shading, makes three levels of detail and writes the raw model for import_soldier.gd and paint.py.

Run from the project root:
  blender -b --factory-startup -t 3 -P art/soldier/build.py -- <game dir> <work dir>
"""
import bpy, bmesh, json, math, os, sys
import numpy as np
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from shapes import *

ROOT = os.environ.get("ROOT", os.path.abspath(os.path.join(HERE, "..", "..")))
sys.path.insert(1, os.path.join(ROOT, "art", "hands"))
import common as HandFacts

GAME, WORK = sys.argv[-2], sys.argv[-1]
os.makedirs(WORK, exist_ok=True)
SOURCE = os.path.join(ROOT, "downloads", "human-meshes", "human_base_meshes_bundle.blend")

# What each surface is made of; paint.py reads the same list.
CODES = ["jacket", "trousers", "vest", "pouch", "webbing", "belt", "boot", "sole", "glove", "skin", "knit",
         "scarf", "helmet", "lens", "plastic", "metal", "holster", "cap", "pack", "flash", "glove_palm"]
C = {n: i for i, n in enumerate(CODES)}
ATLAS = 1024
# Triangles for each group of parts at each level of detail.
BUDGET = {"body": (7000, 2250, 700), "head": (2000, 700, 200), "pack": (460, 150, 60)}


class Part:
    """One thing worn: its shape, what it is made of and what carries it."""

    def __init__(self, name, group, shape, code, bone="skin", minor=False, share=1.0, gain=1.0):
        verts, faces = shape
        self.name, self.group, self.bone, self.minor = name, group, bone, minor
        self.verts, self.faces = np.asarray(verts, float), faces
        self.codes = [C[code]] * len(faces) if isinstance(code, str) else list(code)
        # share: how much of the triangle budget it asks for; gain: how much of the texture.
        self.share, self.gain = share, gain
        self.lods = []


PARTS = []


def add(*args, **kwargs):
    part = Part(*args, **kwargs)
    PARTS.append(part)
    return part


# ------------------------------------------------------------------ the body underneath

def base_body():
    with bpy.data.libraries.load(SOURCE) as (src, dst):
        dst.objects = ["GEO-body_male_realistic"]
    o = dst.objects[0]
    bpy.context.scene.collection.objects.link(o)
    o.modifiers.clear()
    verts = np.array([v_.co for v_ in o.data.vertices], float)
    # It faces -y; our soldiers face +y.
    verts[:, :2] *= -1
    faces = [list(p.vertices) for p in o.data.polygons]
    bpy.data.objects.remove(o)
    return verts, faces


def normals_of(verts, faces):
    n = np.zeros_like(verts)
    for f in faces:
        p = verts[f]
        fn = np.cross(p - p.mean(0), np.roll(p, -1, 0) - p.mean(0)).sum(0)
        n[f] += fn
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
    if np.mean(np.sum(n * (verts - verts.mean(0)), 1)) < 0:
        n = -n
    return n


def edge_list(faces):
    edges = {tuple(sorted((f[i], f[(i + 1) % len(f)]))) for f in faces for i in range(len(f))}
    return np.array(sorted(edges))


def relax(verts, edges, rounds, amount=0.6):
    out = verts.copy()
    count = np.zeros(len(out))
    np.add.at(count, edges[:, 0], 1)
    np.add.at(count, edges[:, 1], 1)
    for _ in range(rounds):
        total = np.zeros_like(out)
        np.add.at(total, edges[:, 0], out[edges[:, 1]])
        np.add.at(total, edges[:, 1], out[edges[:, 0]])
        out += (total / np.maximum(count, 1)[:, None] - out) * amount
    return out


def sub_mesh(verts, faces, keep):
    """The faces whose flag is set, with only the points they use."""
    chosen = [f for f, k in zip(faces, keep) if k]
    used = sorted({i for f in chosen for i in f})
    new = {old: i for i, old in enumerate(used)}
    return verts[used], [[new[i] for i in f] for f in chosen]


def segment(p, a, b):
    """Distance from points to a segment, and how far along it they are, in metres."""
    ab = b - a
    length = np.linalg.norm(ab)
    d = ab / length
    t = (p - a) @ d
    return np.linalg.norm(p - a - d * np.clip(t, 0, length)[:, None], axis=1), t


def arm_facts(p):
    """For each point: is it on an arm, how far down the upper arm and past the elbow."""
    side = np.where(p[:, 0] >= 0, 1.0, -1.0)
    q = p * np.stack([side, np.ones(len(p)), np.ones(len(p))], 1)
    sh, el, wr = JOINTS["upperarm_r"], JOINTS["lowerarm_r"], JOINTS["hand_r"]
    d1, s1 = segment(q, sh, el)
    d2, s2 = segment(q, el, wr + (wr - el) * 0.45)
    arm = ((q[:, 0] > 0.215) & (q[:, 2] > 0.75) & (q[:, 2] < 1.5)) | ((np.minimum(d1, d2) < 0.075) & (q[:, 0] > 0.182) & (q[:, 2] < 1.40))
    return arm, s1, s2, d1, d2


def wrinkle(p, scale, seed):
    return np.array([noise.noise(Vector(x * scale + seed)) for x in p])


def under_vest(p):
    """1 where the plate carrier covers the shirt, easing to 0 at its edges."""
    x, z = np.abs(p[:, 0]), p[:, 2]
    return smooth(z, 1.065, 1.11) * smooth(z, 1.40, 1.34) * smooth(x, 0.165, 0.13)


def clothing(verts, faces):
    """Jacket and trousers: the body smoothed, pushed out, and creased where cloth bunches."""
    centre = np.array([verts[f].mean(0) for f in faces])
    arm, s1, s2, _, _ = arm_facts(centre)
    fore = np.linalg.norm(JOINTS["hand_r"] - JOINTS["lowerarm_r"])
    keep = ~(arm & (s2 > fore - 0.025)) & (centre[:, 2] < 1.525) & ((centre[:, 2] > 0.175) | arm)
    verts, faces = sub_mesh(verts, faces, keep)
    edges = edge_list(faces)
    count = {}
    for f in faces:
        for i in range(len(f)):
            e = tuple(sorted((f[i], f[(i + 1) % len(f)])))
            count[e] = count.get(e, 0) + 1
    rim = np.zeros(len(verts), bool)
    for e, n in count.items():
        if n == 1:
            rim[list(e)] = True
    smooth_v = relax(verts, edges, 14)
    # The openings must not creep while the rest is smoothed.
    smooth_v[rim] = verts[rim]
    p = smooth_v
    n = normals_of(p, faces)
    arm, s1, s2, d1, d2 = arm_facts(p)
    z = p[:, 2]
    upper = np.linalg.norm(JOINTS["lowerarm_r"] - JOINTS["upperarm_r"])
    thick = np.full(len(p), 0.022)
    torso = ~arm & (z > 0.985)
    thick[torso] = 0.021 + 0.008 * smooth(z[torso], 1.22, 1.04)
    legs = ~arm & (z <= 0.985)
    thick[legs] = np.interp(z[legs], [0.17, 0.215, 0.27, 0.33, 0.46, 0.52, 0.62, 0.80, 0.90, 0.985],
                            [0.008, 0.013, 0.046, 0.028, 0.022, 0.021, 0.026, 0.027, 0.018, 0.016])
    # The crotch hangs low and loose, but the inner thighs must not grow into each other.
    inner = legs & (np.abs(p[:, 0]) < 0.075) & (z < 0.86)
    thick[inner] *= 0.45
    thick[arm] = np.where(s1[arm] < upper, 0.019, np.interp(s2[arm], [0.0, 0.10, 0.20, fore - 0.05, fore], [0.019, 0.021, 0.019, 0.016, 0.01]))
    # Close round the neck, inside the collar.
    thick[~arm] *= 1.0 - 0.6 * smooth(z[~arm], 1.455, 1.51)
    # Flat under the plate carrier, so that no bend of the back can push it through.
    thick -= 0.018 * under_vest(p) * ~arm
    out = p + n * thick[:, None]
    # A jacket hem that overlaps the trousers.
    hem = ~arm & (z > 0.945) & (z < 0.99)
    out[hem] += n[hem] * 0.007
    # Folds.
    fold = np.zeros(len(p))
    wob = wrinkle(out, 14.0, 3.1)
    wob2 = wrinkle(out, 7.0, 8.7)
    elbow = s1 - upper
    near = arm & (np.abs(elbow) < 0.14)
    fold[near] += 0.0075 * np.exp(-(elbow[near] / 0.065) ** 2) * np.sin(elbow[near] * 120 + wob[near] * 5)
    fold[arm] += 0.0045 * wob[arm] * smooth(s2[arm], 0.02, 0.12)
    pit = arm & (s1 < 0.12)
    fold[pit] += 0.004 * np.sin((s1[pit] + p[pit, 2]) * 110 + wob[pit] * 4)
    waist = ~arm & (np.abs(z - 1.07) < 0.09)
    fold[waist] += 0.0055 * np.exp(-((z[waist] - 1.07) / 0.05) ** 2) * np.sin(z[waist] * 150 + wob[waist] * 5 + p[waist, 0] * 14)
    hip = legs & (z > 0.72)
    fold[hip] += 0.006 * np.sin((z[hip] - np.abs(p[hip, 0]) * 0.8) * 105 + wob[hip] * 4) * smooth(z[hip], 0.72, 0.84) * smooth(p[hip, 1], -0.06, 0.05)
    knee = legs & (np.abs(z - 0.50) < 0.12)
    fold[knee] += 0.008 * np.exp(-((z[knee] - 0.49) / 0.055) ** 2) * np.sin(z[knee] * 135 + wob[knee] * 5) * smooth(-n[knee, 1], -0.2, 0.6)
    blouse = legs & (z < 0.40)
    fold[blouse] += 0.011 * np.exp(-((z[blouse] - 0.265) / 0.05) ** 2) * np.sin(wob[blouse] * 9 + np.arctan2(p[blouse, 1], np.abs(p[blouse, 0]) - 0.11) * 5)
    fold += 0.004 * wob2
    fold *= 1.0 - under_vest(p) * ~arm
    fold[rim] = 0.0
    out += n * fold[:, None]
    codes = []
    for f in faces:
        c = verts[f].mean(0)
        is_arm = arm_facts(c[None])[0][0]
        codes.append(C["jacket"] if is_arm or c[2] > 0.965 else C["trousers"])
    add("cloth", "body", (out, faces), codes, share=3.3)
    return out, faces, arm


class Skin:
    """Finds a surface by casting inwards towards a point on the soldier's middle line."""

    def __init__(self, verts, faces):
        self.tree = BVHTree.FromPolygons([Vector(x) for x in verts], faces)

    def hit(self, centre, way, far=0.45):
        way = unit(way)
        found = self.tree.ray_cast(Vector(centre + way * far), Vector(-way), far)
        return np.array(found[0]) if found[0] is not None else None

    def radius(self, centre, way, default=0.15):
        p = self.hit(centre, way)
        return float(np.linalg.norm(p - centre)) if p is not None else default

    def near(self, point):
        found = self.tree.find_nearest(Vector(point))
        return np.array(found[0]), np.array(found[1])


# ------------------------------------------------------------------ boots and gloves

def boots():
    for side in ("r", "l"):
        s = 1.0 if side == "r" else -1.0
        ankle, ball = JOINTS["foot_" + side], JOINTS["ball_" + side]
        ahead = unit(v(ball[0] - ankle[0], ball[1] - ankle[1], 0))
        right = np.cross(ahead, v(0, 0, 1))
        base = v(ankle[0], ankle[1], 0.0)
        # The shaft: rings up the ankle.
        rings = []
        for z, rx, ry, fwd in ((0.085, 0.056, 0.074, 0.004), (0.13, 0.055, 0.063, -0.004), (0.185, 0.059, 0.066, -0.006),
                               (0.235, 0.064, 0.072, -0.008), (0.248, 0.060, 0.068, -0.008)):
            rings.append(superring(base + ahead * fwd + v(0, 0, z), right, ahead, rx, ry, 14, 2.2))
        add("boot_shaft_" + side, "body", loft(rings, cap_end=True), "boot", "boot_" + side, share=0.18)
        # The foot: rings from heel to toe. Each is (along, half width, height, centre lean).
        rows = ((-0.078, 0.030, 0.070), (-0.068, 0.048, 0.105), (-0.04, 0.055, 0.125), (0.0, 0.055, 0.128),
                (0.045, 0.057, 0.105), (0.095, 0.061, 0.082), (0.14, 0.058, 0.070), (0.175, 0.047, 0.060), (0.192, 0.028, 0.048))
        rings, soles = [], []
        for along, half, high in rows:
            c = base + ahead * along
            lift = 0.010 * smooth(along, 0.11, 0.19)
            ring = []
            for i in range(12):
                a = math.tau * i / 12
                x, y = math.cos(a), math.sin(a)
                px = half * math.copysign(abs(x) ** 0.75, x)
                pz = 0.030 + (high - 0.030) * (abs(y) ** 0.8 if y > 0 else 0.0) - (0.008 if y < 0 else 0.0) * abs(y)
                ring.append(c + right * px + v(0, 0, pz + lift))
            rings.append(ring)
            w = half + 0.006
            soles.append([c + right * x + v(0, 0, z + lift) for x, z in
                          ((w, 0.004), (w, 0.030), (w * 0.6, 0.033), (-w * 0.6, 0.033), (-w, 0.030), (-w, 0.004), (-w * 0.8, 0.0), (w * 0.8, 0.0))])
        add("boot_foot_" + side, "body", loft(rings, cap_start=True, cap_end=True), "boot", "boot_" + side, share=0.24)
        add("boot_sole_" + side, "body", loft(soles, cap_start=True, cap_end=True), "sole", "boot_" + side, share=0.16)
        # The tongue up the front, laced across.
        line = [base + ahead * a + v(0, 0, z) for a, z in ((0.098, 0.088), (0.072, 0.112), (0.060, 0.150), (0.060, 0.195), (0.063, 0.240))]
        add("tongue_" + side, "body", strap(line, 0.038, 0.010, [ahead + v(0, 0, 0.6)] * 5), "boot", "boot_" + side, share=0.05, minor=True)
        for k, (a, z) in enumerate(((0.087, 0.107), (0.070, 0.135), (0.066, 0.170), (0.067, 0.206))):
            c = base + ahead * a + v(0, 0, z)
            add("lace%d_%s" % (k, side), "body", tube([c - right * 0.028 - ahead * 0.007, c + ahead * 0.004, c + right * 0.028 - ahead * 0.007], 0.0042, 4), "webbing", "boot_" + side, share=0.02, minor=True)


def gloves():
    """The view model's finished glove, curled: the right round a grip, the left under a handguard."""
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "game", "weapons", "viewmodel", "hands", "model", "arm_right.glb"))
    o = next(x for x in bpy.data.objects if x.type == "MESH" and x.name.startswith("Glove"))
    names = [g.name for g in o.vertex_groups]
    co = np.array([o.matrix_world @ x.co for x in o.data.vertices], float)
    game = co[:, [0, 2, 1]] * [1, 1, -1]
    W = np.zeros((len(co), len(names)))
    for i, vert in enumerate(o.data.vertices):
        for g in vert.groups:
            W[i, g.group] = g.weight
    faces = [list(p.vertices) for p in o.data.polygons]
    for x in [x for x in bpy.data.objects if x.type in ("MESH", "ARMATURE")]:
        bpy.data.objects.remove(x)
    data = np.load(os.path.join(ROOT, "art", "hands", "data", "hand.npz"))
    joints = {n: data["j_" + n] for n in HandFacts.FINGERS + ["thumb"]}
    axes = HandFacts.bone_axes(joints)
    poses = json.load(open(os.path.join(ROOT, "game", "weapons", "viewmodel", "hands", "poses.json")))["poses"]
    keep = [all(game[i, 2] < 0.035 for i in f) for f in faces]
    for side, pose in (("r", "trigger"), ("l", "guard")):
        moved = game.copy()
        total = np.zeros(len(game))
        add_up = np.zeros_like(game)
        for digit in HandFacts.FINGERS + ["thumb"]:
            for bone, (R, rest, at) in HandFacts.transforms(joints, axes, poses[pose]["angles"], digit).items():
                w = W[:, names.index(bone)]
                add_up += w[:, None] * ((game - rest) @ R.T + at)
                total += w
        moved = add_up + (1 - total)[:, None] * game
        if side == "l":
            moved[:, 0] *= -1
        placed = JOINTS["hand_" + side] + moved @ hand_frame(side).T
        verts, chosen = sub_mesh(placed, faces, keep)
        if side == "l":
            chosen = [f[::-1] for f in chosen]
        palm_points = sub_mesh(game, faces, keep)[0]
        n = normals_of(sub_mesh(game, faces, keep)[0], sub_mesh(game, faces, keep)[1])
        codes = [C["glove_palm"] if n[f].mean(0)[1] < -0.45 and palm_points[f].mean(0)[2] < 0.0 else C["glove"] for f in chosen]
        add("glove_" + side, "body", (verts, chosen), codes, "glove_" + side, share=0.62, gain=1.3)


# ------------------------------------------------------------------ webbing and kit

def collar(skin):
    """The jacket's standing collar, which hides where it ends and the knit begins."""
    rings = []
    for z, lift, default in ((1.470, 0.012, 0.11), (1.505, 0.014, 0.085), (1.532, 0.016, 0.075), (1.528, 0.004, 0.075)):
        ring = ring_round(skin, z, -0.008, lift, 18, default=default)
        rings.append([v(min(max(p[0], -0.098), 0.098), min(max(p[1], -0.105), 0.085), p[2]) for p in ring])
    add("collar", "body", loft(rings), "jacket", "neck", share=0.22)


def torso_skin(verts, faces, arm):
    keep = [not arm[f].any() for f in faces]
    return Skin(*sub_mesh(verts, faces, keep))


def ring_round(skin, z, cy, lift, n, plate=None, default=0.16):
    """A ring about the body at height z, a set distance off the clothes."""
    centre = v(0, cy, z)
    ring = []
    radii = []
    for i in range(n):
        a = math.tau * i / n
        radii.append(skin.radius(centre, v(math.cos(a), math.sin(a), 0), default))
    for i in range(n):
        a = math.tau * i / n
        c, s = math.cos(a), math.sin(a)
        r = max(radii[i - 1] + radii[i] * 2 + radii[(i + 1) % n], 0) / 4 + lift
        if plate:
            rx, ry, power = plate
            flat = (abs(c / rx) ** power + abs(s / ry) ** power) ** (-1 / power)
            r = max(r, flat)
        ring.append(centre + v(c, s, 0) * r)
    return ring


def vest(skin):
    heights = (1.055, 1.075, 1.12, 1.18, 1.25, 1.31, 1.36, 1.39)
    rings = []
    for i, z in enumerate(heights):
        lift = 0.013 if i in (0, len(heights) - 1) else 0.022
        width = 0.166 + 0.004 * (z > 1.2) - 0.012 * (z > 1.35)
        depth = 0.152 if z < 1.33 else 0.140
        plate = (width, depth, 4.0) if 0 < i < len(heights) - 1 else None
        rings.append(ring_round(skin, z, -0.008, lift, 28, plate))
    add("vest", "body", loft(rings), "vest", "trunk", share=0.55, gain=1.15)
    # Rows of sewn webbing standing proud of the back and sides.
    for k, z in enumerate((1.125, 1.19, 1.255, 1.318)):
        arc = []
        for dz, lift in ((-0.014, 0.022), (-0.011, 0.031), (0.011, 0.031), (0.014, 0.022)):
            plate = (0.172 + lift - 0.022, (0.154 if z < 1.30 else 0.146) + lift - 0.022, 4.0)
            ring = ring_round(skin, z + dz, -0.008, lift, 28, plate)
            arc.append([ring[i % 28] for i in range(13, 30)])
        add("molle%d" % k, "body", loft(arc, closed=False), "webbing", "trunk", share=0.11, gain=1.1, minor=True)
    # A drag handle below the collar.
    top = [v(s * x, y, z) for s, x, y, z in ((-1, 0.05, -0.160, 1.365), (-1, 0.032, -0.176, 1.392), (1, 0.032, -0.176, 1.392), (1, 0.05, -0.160, 1.365))]
    add("drag", "body", strap(top, 0.022, 0.012, [v(0, -1, 0.3)] * 4), "webbing", "trunk", share=0.04, minor=True)
    # Shoulder straps from the front plate over to the back.
    for s in (1.0, -1.0):
        path, normals = [], []
        for y, z in ((0.14, 1.375), (0.115, 1.43), (0.06, 1.49), (0.0, 1.512), (-0.07, 1.49), (-0.125, 1.43), (-0.145, 1.375)):
            x = s * (0.098 if z < 1.47 else 0.105)
            point, normal = skin.near(v(x, y, z))
            path.append(point + normal * 0.009)
            normals.append(normal)
        add("vest_strap%d" % (s > 0), "body", strap(path, 0.058, 0.012, normals), "webbing", "shoulder", share=0.1)
        tilt = unit(path[1] - path[0])
        add("buckle%d" % (s > 0), "body", box(path[1] + normals[1] * 0.012, (0.05, 0.014, 0.032), (v(1, 0, 0), unit(np.cross(tilt, v(1, 0, 0))), tilt), bevel=0.004), "plastic", "shoulder", share=0.025, minor=True)


def front_of(skin, x, z, back=False, default=0.15):
    p = skin.hit(v(x, -0.008, z), v(0, -1 if back else 1, 0))
    return p[1] if p is not None else (-default if back else default)


def pouches(skin):
    plate = 0.158
    # Three rifle magazine pouches across the front, each with its flap and pull tab.
    for i, x in enumerate((-0.092, 0.0, 0.092)):
        y = max(front_of(skin, x, 1.14) + 0.03, plate) + 0.022
        add("mag%d" % i, "body", box(v(x, y, 1.135), (0.078, 0.046, 0.125), bevel=0.012), "pouch", "trunk", share=0.09, gain=1.2)
        add("flap%d" % i, "body", box(v(x, y + 0.006, 1.195), (0.084, 0.052, 0.038), bevel=0.012), "webbing", "trunk", share=0.04, gain=1.2)
    # An admin pouch high on the chest.
    y = max(front_of(skin, 0.0, 1.31) + 0.03, plate) + 0.012
    add("admin", "body", box(v(0.0, y, 1.295), (0.15, 0.03, 0.085), bevel=0.012), "pouch", "trunk", share=0.05, gain=1.2)
    # Side pouches on the cummerbund.
    for s, name in ((1.0, "side_r"), (-1.0, "side_l")):
        p = skin.hit(v(0, -0.008, 1.13), v(s, 0, 0))
        x = max(abs(p[0]) + 0.02, 0.172) if p is not None else 0.19
        add(name, "body", box(v(s * (x + 0.022), -0.015, 1.125), (0.048, 0.095, 0.105), bevel=0.016), "pouch", "trunk", share=0.05)


def belt(skin):
    rings = []
    for z, lift in ((0.962, 0.002), (0.968, 0.016), (1.012, 0.016), (1.018, 0.002)):
        rings.append(ring_round(skin, z, -0.008, lift, 24))
    add("belt", "body", loft(rings), "belt", "pelvis", share=0.16)
    y = front_of(skin, 0.0, 0.99) + 0.018
    add("buckle", "body", box(v(0, y, 0.99), (0.062, 0.016, 0.044), bevel=0.006), "metal", "pelvis", minor=True, share=0.02)
    for name, x, back, size in (("kit_a", 0.105, True, (0.11, 0.065, 0.11)), ("kit_b", -0.075, True, (0.085, 0.05, 0.09)),
                                ("kit_c", -0.15, False, (0.065, 0.045, 0.10))):
        y = front_of(skin, x, 0.97, back)
        d = -1 if back else 1
        add(name, "body", box(v(x, y + d * (size[1] / 2 + 0.012), 0.95), size, bevel=0.016), "pouch", "pelvis", share=0.05)
    # Dump pouch low on the left hip.
    p = skin.hit(v(0, -0.008, 0.93), v(-1, -0.45, 0))
    add("dump", "body", box(p + unit(v(-1, -0.45, 0)) * 0.035, (0.075, 0.07, 0.15), bevel=0.028, taper=1.12), "pouch", "hips_l", share=0.05)


def holster(skin):
    z = 0.80
    p = skin.hit(v(0.09, -0.008, z), v(1, 0.1, 0))
    x = (p[0] if p is not None else 0.18) + 0.026
    add("holster", "body", box(v(x, 0.012, z), (0.042, 0.075, 0.16), bevel=0.014, taper=1.35), "holster", "thigh_r", share=0.07)
    add("pistol_grip", "body", box(v(x + 0.004, -0.004, z + 0.10), (0.03, 0.045, 0.085), (v(1, 0, 0), unit(v(0, 1, 0.45)), unit(v(0, -0.45, 1))), bevel=0.01), "plastic", "thigh_r", share=0.03)
    for i, height in enumerate((0.84, 0.74)):
        ring = [ring_round_leg(skin, height + dz, lift) for dz, lift in ((-0.018, 0.006), (-0.014, 0.019), (0.014, 0.019), (0.018, 0.006))]
        add("leg_strap%d" % i, "body", loft(ring), "webbing", "thigh_r", share=0.11, minor=i > 0)
    top = v(x - 0.005, 0.0, z + 0.07)
    add("hanger", "body", tube([top, v(x - 0.014, 0.0, 0.90), v(x - 0.03, -0.005, 0.975)], 0.019, 4, 0.3), "webbing", "hips_r", share=0.02, minor=True)


def ring_round_leg(skin, z, lift, n=16):
    a_, b_ = JOINTS["thigh_r"], JOINTS["calf_r"]
    centre = a_ + (b_ - a_) * ((z - a_[2]) / (b_[2] - a_[2]))
    ring = []
    radii = []
    for i in range(n):
        a = math.tau * i / n
        way = v(math.cos(a), math.sin(a), 0)
        p = skin.tree.ray_cast(Vector(centre), Vector(way), 0.2)
        # A ray that runs on into the other leg is not this one.
        radii.append(min(np.linalg.norm(np.array(p[0]) - centre), 0.105) if p[0] is not None else 0.09)
    for i in range(n):
        a = math.tau * i / n
        r = (radii[i - 1] + 2 * radii[i] + radii[(i + 1) % n]) / 4
        ring.append(centre + v(math.cos(a), math.sin(a), 0) * (r + lift))
    return ring


def radio_and_wire(skin):
    """On the back left of the vest, with its aerial and the wire to the headset."""
    y = -0.198
    add("radio", "pack_0", box(v(-0.085, y, 1.27), (0.075, 0.045, 0.17), bevel=0.01), "plastic", "trunk", share=0.25, gain=1.3)
    add("radio_bag", "pack_0", box(v(-0.085, y + 0.006, 1.24), (0.09, 0.055, 0.12), bevel=0.012), "pouch", "trunk", share=0.25)
    add("aerial", "pack_0", tube([v(-0.105, y, 1.355), v(-0.112, y - 0.004, 1.50), v(-0.125, y - 0.02, 1.66)], [0.008, 0.006, 0.004], 5), "plastic", "trunk", minor=True, share=0.08)
    add("wire", "pack_0", tube([v(-0.062, y, 1.355), v(-0.045, y + 0.02, 1.43), v(-0.07, -0.11, 1.50), v(-0.085, -0.045, 1.565), v(-0.102, 0.004, 1.615)], 0.0048, 5, cap=False), "plastic", "wire", minor=True, share=0.12)
    add("water", "pack_0", box(v(0.07, -0.196, 1.20), (0.12, 0.055, 0.21), bevel=0.025), "pouch", "trunk", share=0.3)
    add("water_lid", "pack_0", box(v(0.07, -0.200, 1.30), (0.128, 0.060, 0.038), bevel=0.012), "webbing", "trunk", share=0.12)


def backpack():
    add("pack_bag", "pack_1", box(v(0, -0.215, 1.245), (0.27, 0.13, 0.34), bevel=0.045, taper=0.9), "pack", "trunk", share=0.42)
    add("pack_front", "pack_1", box(v(0, -0.288, 1.185), (0.20, 0.05, 0.17), bevel=0.022), "pack", "trunk", share=0.25)
    add("pack_lid", "pack_1", box(v(0, -0.222, 1.415), (0.235, 0.12, 0.05), bevel=0.02), "webbing", "trunk", share=0.18)
    for s in (1, -1):
        add("pack_strap%d" % (s > 0), "pack_1", tube([v(s * 0.09, -0.285, 1.34), v(s * 0.09, -0.29, 1.25), v(s * 0.085, -0.3, 1.11)], 0.014, 4, 0.3), "webbing", "trunk", share=0.07, minor=True)


def flashes(skin_all):
    """The side's colour on a cloth band round each upper arm: seen from any side and far off."""
    for side in ("r", "l"):
        sh, el = JOINTS["upperarm_" + side], JOINTS["lowerarm_" + side]
        along = unit(el - sh)
        out = v(1 if side == "r" else -1, 0, 0)
        out = unit(out - along * np.dot(out, along))
        ahead = np.cross(out, along)
        rings = []
        for t, lift in ((0.072, 0.003), (0.078, 0.013), (0.158, 0.013), (0.164, 0.003)):
            centre = sh + along * t
            ring = []
            for j in range(14):
                a = math.tau * j / 14
                way = out * math.cos(a) + ahead * math.sin(a)
                found = skin_all.tree.ray_cast(Vector(centre), Vector(way), 0.11)
                r = np.linalg.norm(np.array(found[0]) - centre) if found[0] is not None else 0.062
                ring.append(centre + way * (min(r, 0.09) + lift))
            rings.append(ring)
        add("flash_" + side, "body", loft(rings), "flash", "arm_" + side, share=0.13, gain=1.25)


# ------------------------------------------------------------------ the head

HEAD = v(0, 0.035, 1.695)


def head_cover(verts, faces, group, open_face, code="knit", lift=0.008, name="balaclava"):
    """Knit pulled over the head and neck. Where open_face says so, the skin shows instead."""
    keep = [verts[f].mean(0)[2] > 1.505 for f in faces]
    hv, hf = sub_mesh(verts, faces, keep)
    edges = edge_list(hf)
    # Drawn tight: the jaw, nose and lips still show through the knit.
    neck = smooth(hv[:, 2], 1.615, 1.575) * smooth(hv[:, 2], 1.50, 1.53)
    hv = hv.copy()
    hv[:, 0] *= 1.0 - 0.09 * neck
    hv[:, 1] = 0.0 + (hv[:, 1] - 0.0) * (1.0 - 0.07 * neck)
    soft = relax(hv, edges, 2, 0.5)
    n = normals_of(soft, hf)
    skin_faces = [open_face(hv[f].mean(0)) for f in hf]
    bare = np.zeros(len(hv), bool)
    for f, s in zip(hf, skin_faces):
        if s:
            bare[f] = True
    covered = np.zeros(len(hv), bool)
    for f, s in zip(hf, skin_faces):
        if not s:
            covered[f] = True
    # Where cloth meets skin the cloth stands proud of it.
    out = hv.copy()
    out[covered] = soft[covered] + n[covered] * lift
    ears = covered & (np.abs(hv[:, 0]) > 0.082)
    out[ears, 0] *= 0.94
    # An open face has its own bare skin, which must not be drawn in.
    codes = [C["skin"] if s else C[code] for s in skin_faces]
    add(name + "_" + group, group, (out, hf), codes, "head", share=1.3, gain=1.9)
    return Skin(out, hf)


def ellipsoid_cap(group, name, code, radii, low, centre=HEAD, rows=6, around=22, bone="Head", share=0.3, rim=0.006):
    """A helmet or cap crown. low(angle) is how far down it reaches at each side, as an elevation."""
    rings = []
    for r in range(rows + 1):
        ring = []
        for i in range(around):
            a = math.tau * i / around
            lo = low(a)
            e = lo + (math.pi / 2 - lo) * math.sin(r / (rows + 0.15) * math.pi / 2)
            c = math.cos(e)
            ring.append(centre + v(radii[0] * c * math.cos(a), radii[1] * c * math.sin(a), radii[2] * math.sin(e)))
        rings.append(ring)
    edge = [p + (p - centre) * -0.1 for p in rings[0]]
    proud = [p + unit(p - centre) * rim for p in rings[0]]
    add(name + "_" + group, group, loft([edge, proud] + rings[1:], cap_end=True), code, bone, share=share, gain=1.2)
    band = [[p + unit(p - centre) * d for p in ring] for ring, d in ((proud, 0.001), (rings[1], 0.0045))]
    add(name + "band_" + group, group, loft(band), "flash", bone, share=0.1, gain=1.2)


def helmet(group):
    def low(a):
        front, side = math.sin(a), abs(math.cos(a))
        return 0.02 + 0.17 * max(front, 0) - 0.14 * max(-front, 0) + 0.16 * side ** 4
    ellipsoid_cap(group, "helmet", "helmet", (0.112, 0.128, 0.122), low, HEAD + v(0, -0.004, 0.006), share=0.36)
    for s in (1, -1):
        add("rail%d_%s" % (s > 0, group), group, box(HEAD + v(s * 0.112, -0.004, 0.045), (0.012, 0.085, 0.022), bevel=0.004), "plastic", "Head", minor=True, share=0.03)
    add("mount_" + group, group, box(HEAD + v(0, 0.116, 0.06), (0.042, 0.016, 0.038), (v(1, 0, 0), unit(v(0, 1, 0.5)), unit(v(0, -0.5, 1))), bevel=0.005), "plastic", "Head", minor=True, share=0.02)


def watch_cap(group):
    low = lambda a: 0.10 + 0.16 * max(math.sin(a), 0) - 0.3 * max(-math.sin(a), 0)
    ellipsoid_cap(group, "watchcap", "cap", (0.094, 0.112, 0.116), low, HEAD + v(0, -0.004, 0.008), rows=7, share=0.3, rim=0.008)


def ball_cap(group):
    low = lambda a: 0.19 + 0.13 * max(math.sin(a), 0) - 0.14 * max(-math.sin(a), 0)
    ellipsoid_cap(group, "ballcap", "cap", (0.097, 0.114, 0.110), low, HEAD + v(0, -0.004, 0.008), share=0.3, rim=0.003)
    rows = []
    for i, (out, drop) in enumerate(((0.0, 0.0), (0.04, -0.004), (0.072, -0.012))):
        row = []
        for j in range(9):
            a = math.radians(48 + 84 * j / 8)
            base = HEAD + v(0.096 * math.cos(a), 0.108 * math.sin(a), 0.048)
            bend = 1 - ((j - 4) / 4.0) ** 2
            row.append(base + v(0, out * (0.45 + 0.55 * bend), drop - 0.01 * (1 - bend) * i / 2))
        rows.append(row)
    top = [[p + v(0, 0, 0.004) for p in r] for r in rows]
    brim = loft(top + [rows[2], rows[1], rows[0]], closed=False)
    add("brim_" + group, group, brim, "cap", "Head", share=0.14, gain=1.2)


def goggles(group, face):
    """A frame and a dark curved lens over the eyes, with the strap round the head."""
    z = 1.682
    lens, frame = [], []
    n = 15
    for row, (dz, bulge) in enumerate(((-0.026, 0.0), (-0.016, 0.006), (0.002, 0.008), (0.018, 0.005), (0.026, 0.0))):
        line = []
        for j in range(n):
            t = j / (n - 1) * 2 - 1
            a = math.radians(90 - t * 56)
            way = v(math.cos(a), math.sin(a), 0)
            centre = v(0, 0.02, z + dz)
            r = max(face.radius(centre, way, 0.11), 0.092 + 0.012 * max(1 - abs(t) * 2, 0))
            pinch = 1.0 - 0.35 * max(1 - abs(t) * 5, 0) if dz < -0.01 else 1.0
            edge = 1.0 - 0.45 * max(abs(t) - 0.72, 0) / 0.28
            line.append(v(0, 0.02, z + dz * pinch * edge) + way * (r + 0.012 + bulge * (1 - abs(t) ** 3)))
        lens.append(line)
    add("lens_" + group, group, loft(lens, closed=False), "lens", "Head", share=0.12, gain=1.5)
    top, bottom = lens[-1], lens[0]
    path = top + [bottom[j] for j in range(n - 1, -1, -1)] + [top[0]]
    add("frame_" + group, group, tube(path, 0.0062, 5, cap=False), "plastic", "Head", share=0.15, gain=1.3)
    back = []
    for i in range(13):
        a = math.radians(146 + 248 * i / 12)
        way = v(math.cos(a), math.sin(a), 0)
        back.append(v(0, 0.022, z) + way * (max(face.radius(v(0, 0.022, z), way, 0.095), 0.092) + 0.012))
    add("goggle_strap_" + group, group, strap(back, 0.028, 0.005, [p - v(0, 0.022, z) for p in back]), "webbing", "Head", share=0.07)


def headset(group, over_top):
    for s in (1, -1):
        centre = v(s * 0.099, 0.008, 1.668)
        rings = [superring(centre + v(s * dx, 0, 0), v(0, 1, 0), v(0, 0, 1), ry, rz, 12, 2.4) for dx, ry, rz in
                 ((-0.012, 0.030, 0.040), (0.008, 0.033, 0.045), (0.022, 0.027, 0.037), (0.026, 0.016, 0.022))]
        add("cup%d_%s" % (s > 0, group), group, loft(rings, cap_end=True), "plastic", "Head", share=0.09, gain=1.3)
    boom = [v(-0.108, 0.02, 1.645), v(-0.102, 0.08, 1.62), v(-0.065, 0.128, 1.602), v(-0.028, 0.142, 1.60)]
    add("boom_" + group, group, tube(boom, [0.0042, 0.0042, 0.0042, 0.011], 5), "plastic", "Head", minor=True, share=0.04)
    if over_top:
        arc = [v(0.108 * math.cos(math.radians(a)), 0.006, 1.69 + 0.125 * math.sin(math.radians(a))) for a in range(-2, 183, 23)]
        add("band_" + group, group, tube(arc, 0.008, 5, 0.5), "plastic", "Head", share=0.07)


def scarf(group, skin_head, high):
    """Cloth wound round the neck, in loose thick turns; high ones cover the mouth and nose."""
    rows = [(1.475, 0.105, 0.012), (1.505, 0.094, 0.010), (1.535, 0.086, 0.020), (1.56, 0.078, 0.008)]
    if high:
        rows += [(1.595, 0.082, 0.012), (1.625, 0.088, 0.006), (1.655, 0.082, 0.001)]
    rings = []
    for k, (z, base, puff) in enumerate(rows):
        ring = []
        cy = float(np.interp(z, [1.47, 1.55, 1.66], [-0.012, 0.012, 0.024]))
        for i in range(20):
            a = math.tau * i / 20
            way = v(math.cos(a), math.sin(a), 0)
            r = skin_head.radius(v(0, cy, z), way, base)
            r = min(max(r, base * 0.8), 0.15) + puff + 0.008 * noise.noise(Vector((i * 0.9, k * 1.7, len(group))))
            dip = 0.022 * max(-math.sin(a), 0) if z > 1.62 else 0.0
            ring.append(v(0, cy, z + dip + 0.008 * math.sin(a * 3 + k * 2)) + way * r)
        rings.append(ring)
    add("scarf_" + group, group, loft(rings), "scarf", "neck", share=0.3, gain=1.2)


def head_variant(verts, faces, side, group, cover, hat, cans, cloth):
    eyes = lambda c: c[1] > 0.075 and 1.652 < c[2] < 1.712 and abs(c[0]) < 0.062
    upper = lambda c: (c[1] > 0.035 and 1.585 < c[2] < 1.738 and abs(c[0]) < 0.075) or (c[1] > 0.02 and 1.52 < c[2] <= 1.595 and abs(c[0]) < 0.05)
    face = head_cover(verts, faces, group, upper if cover == "bare" else eyes)
    if cloth != "none":
        scarf(group, face, cloth == "high")
    goggles(group, face)
    if hat == "helmet":
        helmet(group)
    elif hat == "watch":
        watch_cap(group)
    else:
        ball_cap(group)
    if cans:
        headset(group, hat == "watch")


# head name: (face, hat, headset, scarf)
HEADS = {
    "lantern": {"head_a": ("bare", "helmet", True, "low"), "head_b": ("bare", "watch", True, "none"),
                "head_c": ("eyes", "helmet", False, "low")},
    "corvane": {"head_a": ("bare", "ball", True, "none"), "head_b": ("eyes", "helmet", False, "none"),
                "head_c": ("bare", "watch", False, "low")},
}


def dress(side):
    PARTS.clear()
    body_v, body_f = base_body()
    cloth_v, cloth_f, arm = clothing(body_v, body_f)
    torso = torso_skin(cloth_v, cloth_f, arm)
    whole = Skin(cloth_v, cloth_f)
    boots()
    gloves()
    vest(torso)
    collar(torso)
    pouches(torso)
    belt(torso)
    holster(Skin(*sub_mesh(cloth_v, cloth_f, [not arm[f].any() for f in cloth_f])))
    flashes(whole)
    radio_and_wire(torso)
    backpack()
    for group, what in HEADS[side].items():
        head_variant(body_v, body_f, side, group, *what)


# ------------------------------------------------------------------ into Blender: unwrap, shade, detail

def make_object(part):
    mesh = bpy.data.meshes.new(part.name)
    mesh.from_pydata([tuple(x) for x in part.verts], [], part.faces)
    ob = bpy.data.objects.new(part.name, mesh)
    bpy.context.scene.collection.objects.link(ob)
    for name in CODES:
        mesh.materials.append(bpy.data.materials.get(name) or bpy.data.materials.new(name))
    for poly, code in zip(mesh.polygons, part.codes):
        poly.material_index = code
        poly.use_smooth = True
    bm = bmesh.new()
    bm.from_mesh(mesh)
    if not part.name.startswith(("lens", "brim", "cloth", "balaclava", "glove", "molle")):
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="BEAUTY")
    bm.to_mesh(mesh)
    bm.free()
    mesh.set_sharp_from_angle(angle=math.radians(62))
    return ob


def select(objects):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]


def triangles(ob):
    return len(ob.data.polygons)


def decimated(ob, ratio):
    copy = ob.copy()
    copy.data = ob.data.copy()
    bpy.context.scene.collection.objects.link(copy)
    if ratio < 0.999:
        m = copy.modifiers.new("less", "DECIMATE")
        m.ratio = max(ratio, 0.02)
        m.use_collapse_triangulate = True
        graph = bpy.context.evaluated_depsgraph_get()
        mesh = bpy.data.meshes.new_from_object(copy.evaluated_get(graph))
        copy.modifiers.clear()
        copy.data = mesh
    copy.hide_set(True)
    copy.hide_render = True
    return copy


def budgets(objects):
    """Share each group's triangles out among its parts, first cutting the ones with too many."""
    groups = {}
    for part, ob in zip(PARTS, objects):
        groups.setdefault(part.group, []).append((part, ob))
    for group, members in groups.items():
        kind = group.split("_")[0]
        for level, total in enumerate(BUDGET[kind]):
            chosen = [(p, o) for p, o in members if level < 2 or not p.minor]
            want = {p.name: p.share for p, o in chosen}
            left, open_ = total, list(chosen)
            give = {}
            # Parts that need fewer than their share keep all they have; the rest split what remains.
            while open_:
                weight = sum(want[p.name] for p, o in open_)
                small = [(p, o) for p, o in open_ if (triangles(o) if level == 0 else len(p.lods[0].data.polygons)) <= left * want[p.name] / weight]
                if not small:
                    for p, o in open_:
                        give[p.name] = left * want[p.name] / weight
                    break
                for p, o in small:
                    have = triangles(o) if level == 0 else len(p.lods[0].data.polygons)
                    give[p.name] = have
                    left -= have
                open_ = [x for x in open_ if x not in small]
            for p, o in members:
                if p.name not in give:
                    p.lods.append(None)
                elif level == 0:
                    p.lods.append(decimated(o, give[p.name] / triangles(o)))
                else:
                    p.lods.append(decimated(p.lods[0], give[p.name] / len(p.lods[0].data.polygons)))


def unwrap(objects):
    """One picture for everything: heads and hands get more of it."""
    for part, ob in zip(PARTS, objects):
        ob.data.uv_layers.new(name="UVMap")
        ob.scale = (part.gain,) * 3
    select(objects)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.001, area_weight=0.0)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(margin=0.0025, rotate=True, shape_method="AABB")
    bpy.ops.object.mode_set(mode="OBJECT")
    for part, ob in zip(PARTS, objects):
        ob.data.transform(__import__("mathutils").Matrix.Scale(1.0 / part.gain, 4))


def corner_shading(chosen):
    """Ambient occlusion, baked on the full level with each head and pack shown in turn."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 12
    scene.render.bake.margin = 6
    scene.render.bake.use_clear = False
    scene.world = bpy.data.worlds.new("w")
    scene.world.light_settings.distance = 0.09
    image = bpy.data.images.new("ao", ATLAS, ATLAS, alpha=True, float_buffer=True)
    image.generated_color = (1, 1, 1, 1)
    for name in CODES:
        m = bpy.data.materials[name]
        m.use_nodes = True
        node = m.node_tree.nodes.new("ShaderNodeTexImage")
        node.image = image
        m.node_tree.nodes.active = node
    for part, ob in chosen:
        ob.hide_render = True
        ob.hide_set(True)
    joined = {}
    for group in sorted({p.group for p, o in chosen}):
        copies = []
        for part, ob in chosen:
            if part.group == group:
                copy = ob.copy()
                copy.data = ob.data.copy()
                scene.collection.objects.link(copy)
                copy.hide_set(False)
                copy.hide_render = False
                copies.append(copy)
        select(copies)
        bpy.ops.object.join()
        joined[group] = bpy.context.view_layer.objects.active
    for group, ob in joined.items():
        for name, other in joined.items():
            shown = name in (group, "body")
            other.hide_render = not shown
            other.hide_set(not shown)
        select([ob])
        bpy.ops.object.bake(type="AO")
        stamp("ao " + group)
    for ob in joined.values():
        bpy.data.objects.remove(ob)
    pixels = np.empty(ATLAS * ATLAS * 4, np.float32)
    image.pixels.foreach_get(pixels)
    return pixels.reshape(ATLAS, ATLAS, 4)[:, :, 0]


def read_mesh(ob):
    """Corners of every triangle: place, normal and picture coordinates."""
    mesh = ob.data
    mesh.calc_loop_triangles()
    n = len(mesh.loop_triangles)
    co = np.empty(len(mesh.vertices) * 3, np.float32)
    mesh.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    normals = np.array([c.vector for c in mesh.corner_normals], np.float32)
    uv = np.empty(len(mesh.loops) * 2, np.float32)
    mesh.uv_layers.active.uv.foreach_get("vector", uv)
    uv = uv.reshape(-1, 2)
    loops = np.empty(n * 3, np.int32)
    mesh.loop_triangles.foreach_get("loops", loops)
    verts = np.empty(n * 3, np.int32)
    mesh.loop_triangles.foreach_get("vertices", verts)
    codes = np.array([t.material_index for t in mesh.loop_triangles], np.int8)
    return co[verts].reshape(n, 3, 3), normals[loops].reshape(n, 3, 3), uv[loops].reshape(n, 3, 2), codes


# ------------------------------------------------------------------ bone weights

BI = {b: i for i, b in enumerate(BONES)}


def neck_weights(p):
    """One rule for everything round the neck (shirt, collar, knit, scarf), so no layer parts from another."""
    z = p[:, 2]
    W = np.zeros((len(p), len(BONES)))
    head = smooth(z, 1.545, 1.62)
    base = smooth(z, 1.54, 1.47)
    W[:, BI["Head"]] = head
    W[:, BI["spine_03"]] = base
    W[:, BI["neck_01"]] = 1 - head - base
    return W


def carrier_weights(p):
    """The plate carrier is stiff: it rides on the chest, its lower edge following the back a little."""
    W = np.zeros((len(p), len(BONES)))
    top = smooth(p[:, 2], 1.03, 1.19)
    W[:, BI["spine_03"]] = top
    W[:, BI["spine_02"]] = 1 - top
    return W


def chain_weights(p):
    """Weights of the clothes: each point is shared between the bones it lies between, eased across joints."""
    W = np.zeros((len(p), len(BONES)))
    side = np.where(p[:, 0] >= 0, 1.0, -1.0)
    q = p * np.stack([side, np.ones(len(p)), np.ones(len(p))], 1)
    arm, s1, s2, d1, d2 = arm_facts(p)
    z = q[:, 2]
    x = q[:, 0]
    # The trunk.
    up = [("pelvis", 1.02), ("spine_01", 1.12), ("spine_02", 1.24), ("spine_03", 1.38)]
    trunk = np.zeros((len(p), len(BONES)))
    knots = [0.985, 1.09, 1.20, 1.34]
    for k, (name, _) in enumerate(up):
        hat = np.zeros(4)
        hat[k] = 1
        trunk[:, BI[name]] = np.interp(z, knots, hat)
    near = smooth(z, 1.455, 1.49) * smooth(np.abs(x), 0.11, 0.07)
    trunk = trunk * (1 - near)[:, None] + neck_weights(p) * near[:, None]
    clav = smooth(x, 0.045, 0.17) * smooth(z, 1.27, 1.43) * 0.85 * (1 - near)
    legs = smooth(z, 1.02, 0.84) * smooth(x, 0.0, 0.07)
    legs = np.maximum(legs, smooth(z, 0.90, 0.78))
    knee = smooth(z, 0.555, 0.455)
    ankle = smooth(z, 0.14, 0.075)
    out = np.zeros((len(p), len(BONES)))
    for s, sel in (("r", side > 0), ("l", side < 0)):
        t = trunk[sel].copy()
        c = clav[sel]
        t *= (1 - c)[:, None]
        t[:, BI["clavicle_" + s]] += c
        l = legs[sel]
        t *= (1 - l)[:, None]
        k = knee[sel]
        a = ankle[sel]
        t[:, BI["thigh_" + s]] += l * (1 - k)
        t[:, BI["calf_" + s]] += l * k * (1 - a)
        t[:, BI["foot_" + s]] += l * k * a
        out[sel] = t
    # Arms: from the trunk into the upper arm, forearm and hand.
    upper = np.linalg.norm(JOINTS["lowerarm_r"] - JOINTS["upperarm_r"])
    fore = np.linalg.norm(JOINTS["hand_r"] - JOINTS["lowerarm_r"])
    sh, el = JOINTS["upperarm_r"], JOINTS["lowerarm_r"]
    along_shoulder = (q - sh) @ unit(el - sh)
    d_sh = np.linalg.norm(q - sh, axis=1)
    into = smooth(along_shoulder, -0.075, 0.09)
    reach = arm | ((d_sh < 0.13) & (x > 0.13))
    into = np.where(arm & (s1 > 0.085), 1.0, into)
    into = np.where(reach, into, 0.0) * smooth(x, 0.11, 0.215)
    into = np.where(arm & (s1 > 0.085), 1.0, into)
    elbow = np.where(s2 > 0.0, smooth(s1 - upper, -0.06, 0.05), smooth(s1 - upper, -0.07, 0.03))
    wrist = smooth(s2, fore - 0.045, fore + 0.015)
    for s, sel in (("r", side > 0), ("l", side < 0)):
        t = out[sel] * (1 - into[sel])[:, None]
        e, w, i = elbow[sel], wrist[sel], into[sel]
        down_arm = smooth(along_shoulder[sel], 0.02, 0.17)
        t[:, BI["shoulder_" + s]] += i * (1 - e) * (1 - down_arm)
        t[:, BI["upperarm_" + s]] += i * (1 - e) * down_arm
        t[:, BI["lowerarm_" + s]] += i * e * (1 - w)
        t[:, BI["hand_" + s]] += i * e * w
        out[sel] = t
    return out


def weights_for(part, p):
    W = np.zeros((len(p), len(BONES)))
    kind = part.bone
    z = p[:, 2]
    if kind == "skin":
        W = chain_weights(p)
        held = (under_vest(p) * ~arm_facts(p)[0])[:, None]
        W = W * (1 - held) + carrier_weights(p) * held
    elif kind in BI:
        W[:, BI[kind]] = 1
    elif kind.startswith("boot_"):
        s = kind[-1]
        toe = smooth(p[:, 1], 0.06, 0.12) * smooth(z, 0.10, 0.06)
        calf = smooth(z, 0.13, 0.215)
        W[:, BI["ball_" + s]] = toe
        W[:, BI["calf_" + s]] = calf
        W[:, BI["foot_" + s]] = 1 - toe - calf
    elif kind.startswith("glove_"):
        s = kind[-1]
        hand = JOINTS["hand_" + s]
        local = (p - hand) @ hand_frame(s)
        x = local[:, 0] * (1 if s == "r" else -1)
        fingers = smooth(-local[:, 2], 0.082, 0.105)
        index = fingers * smooth(x, -0.016, -0.028)
        rest = fingers - index
        thumb = smooth(x, -0.024, -0.04) * smooth(-local[:, 2], 0.025, 0.05) * (1 - fingers)
        W[:, BI["index_01_" + s]] = index
        W[:, BI["middle_01_" + s]] = rest
        W[:, BI["thumb_01_" + s]] = thumb
        wrist = smooth(-local[:, 2], -0.015, 0.02)
        W[:, BI["hand_" + s]] = (1 - index - rest - thumb) * wrist
        W[:, BI["lowerarm_" + s]] = 1 - W.sum(1)
    elif kind == "trunk":
        W = carrier_weights(p)
    elif kind == "shoulder":
        # Over the shoulder the straps move exactly with the cloth under them.
        W = chain_weights(p)
        for s in ("r", "l"):
            W[:, BI["clavicle_" + s]] += W[:, BI["upperarm_" + s]] + W[:, BI["shoulder_" + s]]
            W[:, BI["upperarm_" + s]] = W[:, BI["shoulder_" + s]] = 0
        over = smooth(z, 1.36, 1.45)[:, None]
        W = W * over + carrier_weights(p) * (1 - over)
    elif kind.startswith("arm_"):
        W = chain_weights(p)
    elif kind.startswith("hips_"):
        s = kind[-1]
        t = smooth(z, 1.0, 0.82) * 0.75
        W[:, BI["thigh_" + s]] = t
        W[:, BI["pelvis"]] = 1 - t
    elif kind in ("head", "neck"):
        W = neck_weights(p)
    elif kind == "wire":
        head = smooth(z, 1.52, 1.61)
        W[:, BI["Head"]] = head
        W[:, BI["spine_03"]] = 1 - head
    W = np.maximum(W, 0)
    order = np.argsort(-W, axis=1)
    np.put_along_axis(W, order[:, 4:], 0.0, axis=1)
    return W / W.sum(1, keepdims=True)


# ------------------------------------------------------------------ writing it all out

def to_game(a):
    return np.stack([a[..., 0], a[..., 2], -a[..., 1]], -1)


def tangents_of(pos, nrm, uv):
    """A tangent for every corner, smoothed over corners that share a point and a picture coordinate."""
    n = len(pos)
    e1, e2 = pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0]
    d1, d2 = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
    det = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    det = np.where(np.abs(det) < 1e-12, 1e-12, det)
    t = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / det[:, None]
    b = (e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) / det[:, None]
    key = np.round(np.concatenate([pos.reshape(-1, 3), uv.reshape(-1, 2)], 1), 5)
    _, index, inverse = np.unique(key, axis=0, return_index=True, return_inverse=True)
    inverse = inverse.ravel()
    T = np.zeros((len(index), 3))
    B = np.zeros((len(index), 3))
    N = np.zeros((len(index), 3))
    np.add.at(T, inverse, np.repeat(t / (np.linalg.norm(t, axis=1, keepdims=True) + 1e-12), 3, 0))
    np.add.at(B, inverse, np.repeat(b / (np.linalg.norm(b, axis=1, keepdims=True) + 1e-12), 3, 0))
    np.add.at(N, inverse, nrm.reshape(-1, 3))
    N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12
    T -= N * np.sum(N * T, 1, keepdims=True)
    T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-12
    W = np.where(np.sum(np.cross(N, T) * B, 1) < 0, -1.0, 1.0)
    return T[inverse].reshape(n, 3, 3), W[inverse].reshape(n, 3)


def packed(pos, nrm, uv, tan, sign, W):
    """Shared vertices and indices for one surface, in the game's space. Godot's faces wind the other way."""
    order = [0, 2, 1]
    pos, nrm, uv, tan, sign = pos[:, order], nrm[:, order], uv[:, order], tan[:, order], sign[:, order]
    W = W.reshape(-1, 3, len(BONES))[:, order].reshape(-1, len(BONES))
    flat = np.concatenate([to_game(pos).reshape(-1, 3), to_game(nrm).reshape(-1, 3),
                           np.stack([uv[..., 0], 1 - uv[..., 1]], -1).reshape(-1, 2),
                           to_game(tan).reshape(-1, 3), sign.reshape(-1, 1)], 1)
    key = np.round(flat, 4)
    _, index, inverse = np.unique(key, axis=0, return_index=True, return_inverse=True)
    bones = np.argsort(-W[index], axis=1)[:, :4]
    weight = np.take_along_axis(W[index], bones, 1)
    return dict(pos=flat[index, 0:3], nrm=flat[index, 3:6], uv=flat[index, 6:8], tan=flat[index, 8:12],
                bones=bones, weights=weight, index=inverse.ravel())


def export(side):
    folder = os.path.join(WORK, side)
    os.makedirs(folder, exist_ok=True)
    meta = {"bones": BONES, "parents": [BONES.index(PARENTS[b]) if PARENTS[b] else -1 for b in BONES],
            "joints": [to_game(JOINTS[b]).round(5).tolist() for b in BONES],
            "hands": {s: to_game(hand_frame(s).T).round(5).tolist() for s in ("r", "l")}, "meshes": []}
    blob = bytearray()
    raster = []
    groups = sorted({p.group for p in PARTS})
    for group in groups:
        for level in range(3):
            pieces = []
            for part in [p for p in PARTS if p.group == group]:
                ob = part.lods[level]
                if ob is None:
                    continue
                pos, nrm, uv, codes = read_mesh(ob)
                tan, sign = tangents_of(pos, nrm, uv)
                W = weights_for(part, pos.reshape(-1, 3))
                pieces.append((pos, nrm, uv, tan, sign, W, codes))
            all_ = [np.concatenate([p[i] for p in pieces]) for i in range(7)]
            data = packed(*all_[:6])
            if level == 0:
                raster.append(all_[:5] + [all_[6]])
            entry = {"group": group, "level": level, "triangles": len(all_[0]), "vertices": len(data["pos"])}
            for name, kind in (("pos", np.float32), ("nrm", np.float32), ("uv", np.float32), ("tan", np.float32),
                               ("bones", np.int32), ("weights", np.float32), ("index", np.int32)):
                a = np.ascontiguousarray(data[name], kind)
                entry[name] = [len(blob), a.size]
                blob += a.tobytes()
            meta["meshes"].append(entry)
            print(side, group, "level", level, "triangles", len(all_[0]), "vertices", len(data["pos"]))
    with open(os.path.join(folder, "model.bin"), "wb") as f:
        f.write(bytes(blob))
    with open(os.path.join(folder, "model.json"), "w") as f:
        json.dump(meta, f)
    pos, nrm, uv, tan, sign, codes = [np.concatenate([r[i] for r in raster]) for i in range(6)]
    np.savez(os.path.join(folder, "raster.npz"), pos=pos, nrm=nrm, uv=uv, tan=tan, sign=sign, code=codes)


def stamp(text):
    import time
    print("STAMP", text, round(time.process_time(), 1), flush=True)


def build(side):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    dress(side)
    stamp("dressed")
    objects = [make_object(p) for p in PARTS]
    budgets(objects)
    stamp("budgets")
    for o in objects:
        bpy.data.objects.remove(o)
    full = [p.lods[0] for p in PARTS]
    for o in full:
        o.hide_set(False)
        o.hide_render = False
    unwrap(full)
    stamp("unwrapped")
    # The coarser levels are cut from the unwrapped full one, so their pictures line up and nothing pops.
    groups = {}
    for p in PARTS:
        groups.setdefault(p.group, []).append(p)
    for group, members in groups.items():
        for level in (1, 2):
            total = BUDGET[group.split("_")[0]][level]
            chosen = [p for p in members if p.lods[level] is not None]
            have = sum(len(p.lods[0].data.polygons) for p in chosen)
            for p in chosen:
                wanted = len(p.lods[level].data.polygons)
                bpy.data.objects.remove(p.lods[level])
                p.lods[level] = decimated(p.lods[0], wanted / len(p.lods[0].data.polygons))
    stamp("lods")
    ao = corner_shading([(p, p.lods[0]) for p in PARTS])
    stamp("ao")
    os.makedirs(os.path.join(WORK, side), exist_ok=True)
    np.save(os.path.join(WORK, side, "ao.npy"), ao)
    export(side)


if __name__ == "__main__":
    only = os.environ.get("SIDE")
    for side in ([only] if only else ["lantern", "corvane"]):
        build(side)
