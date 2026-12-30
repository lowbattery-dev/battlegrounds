"""Turns people of Microsoft's Rocketbox library (MIT, downloads/rocketbox) into models of our game:
our bones placed at their joints, every finger, eyes, lids and jaw, one set of pictures (colour,
normal, occlusion / roughness / cloth), our own colours and badges, and levels of detail.

  blender -b --factory-startup -t 3 -P art/soldier/people.py -- <work dir> <name> [<name>...]
  blender -b --factory-startup -t 3 -P art/soldier/people.py -- <work dir> <name> --from <person> [options]
  godot --headless --path game -s res://characters/soldier/import_soldier.gd -- <work dir> <name>...

The first form builds soldiers listed in OUTFITS below, the second any person of the library (fetch
them with build/get_people.js). Blender writes game/characters/models/<name>/{colour,normal,orm}.webp
and the raw model in <work dir>/<name>; Godot turns that into game/characters/models/<name>.res, a
SoldierModel: SoldierRig.new() poses it, SoldierLook.person_mesh() and person_material() show it,
and its extra bones eye_r, eye_l, lid_top_r, lid_top_l, lid_low_r, lid_low_l and jaw (and, with
--face, every lip, brow and cheek bone of the library) move the face.

  --from P        the body and everything on it, e.g. Police_Male_02
  --head P        head (face, hair or mask) from another person
  --hat P         helmet, visor and goggles from another person ("none": take the helmet off)
  --drop a,b      materials to leave out: helmet, equipment, pistol, opacity
  --paint S       lantern, night (Lantern at night), corvane, or none: the library's own colours
  --style S       vest (body armour over the chest), shirt (no armour), suit (leave the clothes as they are)
  --camo          the source is camouflaged: keep the pattern, much quieter
  --size N        side of the square colour picture, 2048 by default
  --maps N        side of the normal and roughness pictures, --size by default
  --tris a,b,c    triangles of the three levels of detail; 0 = as the library made it
  --face          keep every face bone
  --ao N          side of the baked occlusion picture, 0 = none
"""
import bpy, bmesh, glob, json, math, os, re, sys, time
import numpy as np

ROOT = os.environ.get("ROOT", os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")))
LIBRARY = os.environ.get("LIBRARY", "C:/projects/BattleGrounds/downloads/rocketbox")

# The lobby's soldier in the outfit of each kit: close by, so full detail and large pictures.
LOBBY = "--tris 0,8000,2500"
# The soldiers of both sides in matches.
FIELD = "--size 1024 --maps 512 --tris 8000,2500,800 --ao 512"
OUTFITS = {
    "lantern_assault": "--from Police_Male_02 --paint lantern " + LOBBY,
    "lantern_quiet": "--from Police_Male_02 --hat none --paint night " + LOBBY,
    "lantern_close": "--from Police_Male_02 --hat Police_Female_01 --paint lantern " + LOBBY,
    "lantern_long": "--from Military_Male_03 --head Military_Male_02 --hat none --camo --paint lantern " + LOBBY,
    "lantern_support": "--from Military_Male_01 --camo --paint lantern " + LOBBY,
    "lantern_1": "--from Police_Male_02 --paint lantern " + FIELD,
    "lantern_2": "--from Military_Male_01 --camo --paint lantern " + FIELD,
    "lantern_3": "--from Military_Male_03 --camo --paint lantern " + FIELD,
    "corvane_1": "--from Police_Male_02 --hat Police_Female_01 --paint corvane " + FIELD,
    "corvane_2": "--from Police_Male_04 --style shirt --paint corvane " + FIELD,
    "corvane_3": "--from Police_Male_02 --head Military_Male_02 --hat none --paint corvane " + FIELD,
}

NAME = WORK = BASE = HEAD_OF = HAT_OF = PAINT = STYLE = ""
DROP, TRIS, ARGS = set(), [], []
CAMO = EVERY_FACE_BONE = False
SIZE = MAPS = AO_SIZE = 0
FROM = time.time()


def option(key, default=None):
    return ARGS[ARGS.index(key) + 1] if key in ARGS else default


def configure(name, args):
    global NAME, BASE, HEAD_OF, HAT_OF, DROP, PAINT, STYLE, CAMO, SIZE, MAPS, TRIS, EVERY_FACE_BONE, AO_SIZE, ARGS
    NAME, ARGS = name, args
    BASE = option("--from")
    HEAD_OF = option("--head")
    HAT_OF = option("--hat")
    DROP = set(filter(None, option("--drop", "").split(",")))
    PAINT = option("--paint", "none")
    STYLE = option("--style", "vest")
    CAMO = "--camo" in ARGS
    SIZE = int(option("--size", "2048"))
    MAPS = int(option("--maps", str(SIZE)))
    TRIS = [int(t) for t in option("--tris", "0,8000,2500").split(",")]
    EVERY_FACE_BONE = "--face" in ARGS
    AO_SIZE = int(option("--ao", "1024"))


def stamp(text):
    print("STAMP %-12s %5.1f s" % (text, time.time() - FROM), flush=True)


def unit(a):
    return a / (np.linalg.norm(a) + 1e-12)


def smooth(a, lo, hi):
    """0 at lo, 1 at hi, eased; lo may be above hi."""
    t = np.clip((np.asarray(a, float) - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ reading a person

FINGER_NAMES = ["thumb", "index", "middle", "ring", "pinky"]
FACE_KEPT = {"REye": "eye_r", "LEye": "eye_l", "REyeBlinkTop": "lid_top_r", "LEyeBlinkTop": "lid_top_l",
             "REyeBlinkBottom": "lid_low_r", "LEyeBlinkBottom": "lid_low_l", "MJaw": "jaw"}
TRUNK_NAMES = {"Pelvis": "pelvis", "Spine": "spine_01", "Spine1": "spine_02", "Spine2": "spine_03",
               "Neck": "neck_01", "Head": "Head"}
LIMB_NAMES = {"Clavicle": "clavicle", "UpperArm": "upperarm", "Forearm": "lowerarm", "Hand": "hand",
              "Thigh": "thigh", "Calf": "calf", "Foot": "foot", "Toe0": "ball"}


def our_name(biped):
    """The library's bone name in our skeleton's words, or None for one that is folded into its parent."""
    name = biped.replace("Bip01 ", "").replace("Bip02 ", "")  # the children are Bip02
    if name in TRUNK_NAMES:
        return TRUNK_NAMES[name]
    side = ""
    if name.startswith(("R ", "L ")):
        side, name = name[0].lower(), name[2:]
    if name in LIMB_NAMES:
        return "%s_%s" % (LIMB_NAMES[name], side)
    if name.startswith("Finger"):
        digits = name[6:]
        joint = int(digits[1]) + 1 if len(digits) > 1 else 1
        return "%s_%02d_%s" % (FINGER_NAMES[int(digits[0])], joint, side)
    if name in FACE_KEPT:
        return FACE_KEPT[name]
    if EVERY_FACE_BONE:
        return name
    return None


class Person:
    """One FBX of the library, in our space: x the person's right, y forward, z up, metres."""

    def __init__(self, person):
        self.name = person
        self.folder = os.path.join(LIBRARY, person)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.fbx(filepath=glob.glob(self.folder + "/*.fbx")[0])
        arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
        ob = [o for o in bpy.data.objects if o.type == "MESH"][0]
        turn = np.diag([-1.0, -1.0, 1.0])

        def to_us(matrix, points):
            m = np.array(matrix)
            return (points @ m[:3, :3].T + m[:3, 3]) @ turn

        heads = np.array([b.head_local for b in arm.data.bones])
        heads = to_us(arm.matrix_world, heads)
        self.joints, self.parents = {}, {}
        for bone, at in zip(arm.data.bones, heads):
            name = our_name(bone.name)
            if name is None:
                continue
            self.joints[name] = at
            up = bone.parent
            while up is not None and our_name(up.name) is None:
                up = up.parent
            self.parents[name] = our_name(up.name) if up else "root"
        mesh = ob.data
        co = np.empty(len(mesh.vertices) * 3)
        mesh.vertices.foreach_get("co", co)
        self.co = to_us(ob.matrix_world, co.reshape(-1, 3))
        # Weights by our names; folded bones pass theirs up to the first bone we keep.
        groups = []
        for g in ob.vertex_groups:
            bone = arm.data.bones.get(g.name)
            while bone is not None and our_name(bone.name) is None:
                bone = bone.parent
            groups.append(our_name(bone.name) if bone else "Head")
        self.weights = []
        for v in mesh.vertices:
            w = {}
            for g in v.groups:
                if g.weight > 0.001:
                    w[groups[g.group]] = w.get(groups[g.group], 0.0) + g.weight
            self.weights.append(w or {"pelvis": 1.0})
        mesh.calc_loop_triangles()
        n = len(mesh.loop_triangles)
        tri_v = np.empty(n * 3, np.int32)
        tri_l = np.empty(n * 3, np.int32)
        mesh.loop_triangles.foreach_get("vertices", tri_v)
        mesh.loop_triangles.foreach_get("loops", tri_l)
        uv = np.empty(len(mesh.loops) * 2, np.float32)
        mesh.uv_layers.active.data.foreach_get("uv", uv)
        normals = np.empty(len(mesh.loops) * 3, np.float32)
        mesh.corner_normals.foreach_get("vector", normals)
        nm = np.array(ob.matrix_world.to_3x3().inverted().transposed())
        normals = (normals.reshape(-1, 3) @ nm.T) @ turn
        normals /= np.linalg.norm(normals, axis=1, keepdims=True) + 1e-12
        self.tri = tri_v.reshape(n, 3)
        self.uv = uv.reshape(-1, 2)[tri_l].reshape(n, 3, 2)
        self.nrm = normals[tri_l].reshape(n, 3, 3)
        slots = [s.material.name.split(".")[0].split("_")[-1].lower() for s in ob.material_slots]
        self.material = np.array([slots[t.material_index] for t in mesh.loop_triangles])

    def picture(self, material, kind):
        found = glob.glob("%s/*_%s_%s*.png" % (self.folder, material, kind))
        return found[0] if found else None


class Body:
    """Triangles gathered from one or more people, ready for one set of pictures."""

    def __init__(self):
        self.co, self.weights, self.tri, self.uv, self.nrm, self.material, self.source = [], [], [], [], [], [], []

    def take(self, person, materials, shift=(0.0, 0.0, 0.0)):
        # A part the library gave no picture cannot be shown.
        bare = {m for m in set(person.material) & set(materials) if not glob.glob("%s/*_%s_color*.png" % (person.folder, m))}
        if bare:
            print("NO PICTURE", person.name, sorted(bare), int(np.isin(person.material, list(bare)).sum()), "triangles left out")
        pick = np.isin(person.material, list(set(materials) - bare))
        if not pick.any():
            return
        tri = person.tri[pick]
        used, inverse = np.unique(tri, return_inverse=True)
        base = len(self.co)
        self.co.extend(person.co[used] + np.array(shift))
        self.weights.extend(person.weights[i] for i in used)
        self.tri.extend(inverse.reshape(-1, 3) + base)
        self.uv.extend(person.uv[pick])
        self.nrm.extend(person.nrm[pick])
        self.material.extend(person.material[pick])
        self.source.extend([person.name] * int(pick.sum()))

    def freeze(self):
        for key in ("co", "tri", "uv", "nrm", "material", "source"):
            setattr(self, key, np.array(getattr(self, key)))


def gather():
    body = Body()
    base = Person(BASE)
    people = {BASE: base}
    for donor in (HEAD_OF, HAT_OF):
        if donor and donor != "none" and donor not in people:
            people[donor] = Person(donor)
    every = set(base.material) - DROP
    head_from = people[HEAD_OF] if HEAD_OF else base
    hat_from = None if HAT_OF == "none" else (people[HAT_OF] if HAT_OF else base)
    body.take(base, every - {"head", "helmet", "opacity"})
    for donor, materials in ((head_from, {"head"}), (hat_from, {"helmet", "opacity"} - DROP)):
        if donor is not None:
            shift = base.joints["Head"] - donor.joints["Head"]
            body.take(donor, materials, shift)
            # A see-through part that comes with a helmet is its visor; any other one is hair.
            if "helmet" in materials and "helmet" in donor.material:
                body.material = ["glass" if m == "opacity" and s == donor.name else m for m, s in zip(body.material, body.source)]
    body.freeze()
    return body, base, people


# Flags, rank badges and name tapes of the library's army, as boxes on its own pictures
# (left, bottom, right, top): each is hidden under one of our badges or a plain strap.
ARMY = {"Military_Male_01": [((0.14, 0.375, 0.205, 0.475), "badge"), ((0.795, 0.375, 0.865, 0.475), "badge"),
                             ((0.405, 0.43, 0.445, 0.465), "tape"), ((0.575, 0.43, 0.615, 0.465), "tape"),
                             ((0.465, 0.62, 0.545, 0.65), "tape")],
        "Military_Male_03": [((0.145, 0.41, 0.21, 0.5), "badge"), ((0.795, 0.41, 0.875, 0.5), "badge"),
                             ((0.465, 0.62, 0.545, 0.65), "tape")]}


def spot(person, box):
    """Where a box of the body's picture lies on the person: middle, facing and half size."""
    pick = np.nonzero(person.material == "body")[0]
    uv = person.uv[pick]
    found, normals = [], []
    for u in np.linspace(box[0], box[2], 7):
        for v in np.linspace(box[1], box[3], 7):
            a = uv[:, 0]
            e1, e2 = uv[:, 1] - a, uv[:, 2] - a
            det = e1[:, 0] * e2[:, 1] - e2[:, 0] * e1[:, 1]
            det = np.where(np.abs(det) < 1e-12, 1e-12, det)
            dx, dy = u - a[:, 0], v - a[:, 1]
            s = (dx * e2[:, 1] - e2[:, 0] * dy) / det
            t = (e1[:, 0] * dy - dx * e1[:, 1]) / det
            hit = np.nonzero((s >= 0) & (t >= 0) & (s + t <= 1))[0]
            if not len(hit):
                continue
            i = hit[0]
            corners = person.co[person.tri[pick[i]]]
            found.append(corners[0] * (1 - s[i] - t[i]) + corners[1] * s[i] + corners[2] * t[i])
            normals.append(person.nrm[pick[i]].mean(0))
    if len(found) < 6:
        return None
    found = np.array(found)
    face = unit(np.mean(normals, 0))
    middle = found.mean(0)
    d = found - middle
    up = unit(np.array([0.0, 0.0, 1.0]) - face * face[2])
    side = np.cross(up, face)
    return middle, face, (float(np.percentile(np.abs(d @ side), 92)), float(np.percentile(np.abs(d @ up), 92)))


# ------------------------------------------------------------------ one picture out of many

def read_png(path, size=None):
    img = bpy.data.images.load(path)
    img.colorspace_settings.name = "Non-Color"
    if size:
        img.scale(size[0], size[1])
    w, h = img.size
    a = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(a)
    bpy.data.images.remove(img)
    # Row 0 is the bottom, as texture coordinates have it.
    return a.reshape(h, w, 4)


def write_webp(path, a, quality=92, solid=None):
    h, w = a.shape[:2]
    img = bpy.data.images.new("out", w, h, alpha=solid is not None)
    img.colorspace_settings.name = "Non-Color"
    out = np.ones((h, w, 4), np.float32)
    out[..., :3] = np.clip(a[..., :3], 0, 1)
    if solid is not None:
        out[..., 3] = solid
    img.pixels.foreach_set(out.ravel())
    img.file_format = "WEBP"
    img.filepath_raw = path
    img.save(quality=quality)
    bpy.data.images.remove(img)


# How much of its own sharpness each material keeps: the face and the clothes most.
SHARPNESS = {"head": 1.0, "body": 1.0, "equipment": 0.72, "helmet": 0.6, "pistol": 0.3, "glass": 0.15, "opacity": 0.6}


class Piece:
    def __init__(self, key, rect, wide, high):
        self.key, self.rect, self.wide, self.high = key, rect, wide, high
        self.at = (0, 0)


def shelves(pieces, scale, size, gap):
    """Sorted by height, row by row. None if they do not fit."""
    order = sorted(pieces, key=lambda p: -p.high)
    x = y = row = 0
    placed = []
    for p in order:
        w, h = int(p.wide * scale) + gap * 2, int(p.high * scale) + gap * 2
        if x + w > size:
            x, y, row = 0, y + row, 0
        if x + w > size or y + h > size:
            return None
        placed.append((p, x + gap, y + gap))
        x, row = x + w, max(row, h)
    return placed


def pack(body):
    """Where each person's each material goes in the one picture, and the triangles' new coordinates."""
    pieces, sources = [], {}
    for person, material in sorted({(s, m) for s, m in zip(body.source, body.material)}):
        pick = (body.source == person) & (body.material == material)
        uv = body.uv[pick].reshape(-1, 2)
        lo, hi = np.clip(uv.min(0) - 0.004, 0, 1), np.clip(uv.max(0) + 0.004, 0, 1)
        colour = glob.glob("%s/%s/*_%s_color*.png" % (LIBRARY, person, "opacity" if material == "glass" else material))[0]
        img = bpy.data.images.load(colour)
        source = img.size[0]
        bpy.data.images.remove(img)
        sharp = SHARPNESS.get(material, 0.5)
        pieces.append(Piece((person, material), (lo, hi), (hi[0] - lo[0]) * source * sharp, (hi[1] - lo[1]) * source * sharp))
        sources[(person, material)] = (re.sub(r"_color[^/\\]*[.]png$", "", colour), colour)
    gap = max(SIZE // 512, 2)
    low, high = 0.05, 3.0
    for _ in range(30):
        mid = (low + high) / 2
        if shelves(pieces, mid, SIZE, gap):
            low = mid
        else:
            high = mid
    placed = shelves(pieces, min(low, SIZE / 2048.0 * 1.0), SIZE, gap)
    colour = np.zeros((SIZE, SIZE, 3), np.float32)
    normal = np.zeros((SIZE, SIZE, 3), np.float32) + np.array([0.5, 0.5, 1.0], np.float32)
    spec = np.zeros((SIZE, SIZE), np.float32)
    # Solid everywhere but in the gaps between hairs.
    solid = np.ones((SIZE, SIZE), np.float32)
    uv_new = body.uv.copy()
    scale = min(low, SIZE / 2048.0)
    for p, x, y in placed:
        person, material = p.key
        stem, picture = sources[p.key]
        lo, hi = p.rect
        w, h = max(int(p.wide * scale), 4), max(int(p.high * scale), 4)
        span = hi - lo
        full = (max(int(round(w / span[0])), 1), max(int(round(h / span[1])), 1))
        for kind, target in (("color", colour), ("normal", normal), ("specular", spec)):
            path = picture if kind == "color" else "%s_%s.png" % (stem, kind)
            if not os.path.exists(path):
                continue
            a = read_png(path, full)
            x0, y0 = int(lo[0] * full[0]), int(lo[1] * full[1])
            cut = a[y0:y0 + h, x0:x0 + w]
            cut = np.pad(cut, ((0, h - cut.shape[0]), (0, w - cut.shape[1]), (0, 0)), "edge")
            cut = np.pad(cut, ((gap, gap), (gap, gap), (0, 0)), "edge")
            target[y - gap:y + h + gap, x - gap:x + w + gap] = cut[..., :3] if target.ndim == 3 else cut[..., 0]
            if kind == "color" and material == "opacity":
                solid[y - gap:y + h + gap, x - gap:x + w + gap] = cut[..., 3]
        pick = (body.source == person) & (body.material == material)
        corner = np.array([int(lo[0] * full[0]) / full[0], int(lo[1] * full[1]) / full[1]])
        uv_new[pick] = ((body.uv[pick] - corner) * np.array(full) + np.array([x, y])) / SIZE
    body.uv = uv_new
    print("PACK scale %.2f" % scale, {("%s %s" % p.key): (int(p.wide * scale), int(p.high * scale)) for p in pieces})
    return colour, normal, spec, solid


# ------------------------------------------------------------------ what each point of the picture is

GROUPS = {"hand": ("hand", "thumb", "index", "middle", "ring", "pinky"), "foot": ("foot", "ball"),
          "leg": ("thigh", "calf", "pelvis"), "arm": ("clavicle", "upperarm", "lowerarm"),
          "trunk": ("spine",), "head": ("Head", "neck", "jaw", "eye", "lid"), "eye": ("eye",),
          "lower": ("lowerarm",), "calf": ("calf",)}
MATERIALS = ["body", "head", "helmet", "equipment", "pistol", "glass", "opacity"]


def raster(body):
    """For every point of the picture: where it is on the body, which way it faces, how much of it
    belongs to each limb, and its material."""
    names = list(GROUPS)
    carried = np.zeros((len(body.co), len(names)))
    for i, w in enumerate(body.weights):
        for bone, weight in w.items():
            for k, name in enumerate(names):
                if bone.startswith(GROUPS[name]):
                    carried[i, k] += weight
    values = np.zeros((len(body.tri), 3, 6 + len(names)), np.float32)
    values[..., 0:3] = body.co[body.tri]
    values[..., 3:6] = body.nrm
    values[..., 6:] = carried[body.tri]
    out = np.zeros((SIZE, SIZE, 6 + len(names)), np.float32)
    material = np.full((SIZE, SIZE), -1, np.int8)
    for t in range(len(body.tri)):
        p = body.uv[t] * SIZE - 0.5
        lo = np.maximum(np.floor(p.min(0)).astype(int) - 1, 0)
        hi = np.minimum(np.ceil(p.max(0)).astype(int) + 2, SIZE)
        if (hi <= lo).any():
            continue
        xs, ys = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1]))
        a, e1, e2 = p[0], p[1] - p[0], p[2] - p[0]
        det = e1[0] * e2[1] - e2[0] * e1[1]
        if abs(det) < 1e-9:
            continue
        dx, dy = xs - a[0], ys - a[1]
        u = (dx * e2[1] - e2[0] * dy) / det
        v = (e1[0] * dy - dx * e1[1]) / det
        # A little over the edge, so that no seam shows.
        slack = 1.5 / math.sqrt(abs(det))
        inside = (u >= -slack) & (v >= -slack) & (u + v <= 1 + slack)
        yy, xx = ys[inside], xs[inside]
        uu, vv = u[inside][:, None], v[inside][:, None]
        out[yy, xx] = values[t, 0] * (1 - uu - vv) + values[t, 1] * uu + values[t, 2] * vv
        material[yy, xx] = MATERIALS.index(body.material[t]) if body.material[t] in MATERIALS else 0
    maps = {"pos": out[..., 0:3], "nrm": out[..., 3:6], "material": material}
    for k, name in enumerate(names):
        maps[name] = out[..., 6 + k]
    return maps


# ------------------------------------------------------------------ our colours and badges

def rgb(r, g, b):
    return np.array([r, g, b], np.float32) / 255.0


PALETTES = {
    "lantern": dict(cloth=rgb(45, 46, 49), trousers=rgb(41, 41, 42), vest=rgb(57, 59, 47), pouch=rgb(71, 66, 49),
                    webbing=rgb(40, 41, 35), glove=rgb(46, 40, 33), boot=rgb(48, 39, 31), helmet=rgb(47, 51, 44),
                    knit=rgb(31, 32, 36), sign=rgb(104, 128, 160), cream=rgb(150, 152, 146), patch=rgb(33, 40, 53)),
    "night": dict(cloth=rgb(32, 33, 36), trousers=rgb(30, 31, 33), vest=rgb(37, 39, 38), pouch=rgb(43, 44, 40),
                  webbing=rgb(29, 30, 29), glove=rgb(31, 29, 27), boot=rgb(33, 30, 27), helmet=rgb(34, 36, 37),
                  knit=rgb(25, 26, 29), sign=rgb(78, 100, 134), cream=rgb(112, 116, 116), patch=rgb(26, 31, 41)),
    "corvane": dict(cloth=rgb(41, 37, 35), trousers=rgb(46, 39, 34), vest=rgb(104, 64, 41), pouch=rgb(88, 57, 38),
                    webbing=rgb(58, 42, 32), glove=rgb(37, 31, 27), boot=rgb(36, 29, 25), helmet=rgb(46, 39, 35),
                    knit=rgb(31, 28, 27), sign=rgb(158, 68, 48), cream=rgb(174, 156, 128), patch=rgb(58, 27, 21)),
}


def blur(a, r):
    """A box blur, twice: soft enough for finding what stands out from its surroundings."""
    for _ in range(2):
        for axis in (0, 1):
            pad = [(r + 1, r) if k == axis else (0, 0) for k in range(a.ndim)]
            c = np.cumsum(np.pad(a, pad, "edge"), axis=axis, dtype=np.float64)
            a = ((np.take(c, range(2 * r + 1, c.shape[axis]), axis) - np.take(c, range(0, c.shape[axis] - 2 * r - 1), axis))
                 / (2 * r + 1)).astype(np.float32)
    return a


def hashed(i, j, k):
    h = (i * 374761393 + j * 668265263 + k * 1274126177) & 0x7fffffff
    h = ((h ^ (h >> 13)) * 1103515245) & 0x7fffffff
    return (h & 0xffff).astype(np.float32) / 65535.0


def noise(p, scale):
    q = p * scale
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[..., 0] if dx else 1 - f[..., 0]) * (f[..., 1] if dy else 1 - f[..., 1]) * (f[..., 2] if dz else 1 - f[..., 2])
                out = out + w * hashed(i[..., 0] + dx, i[..., 1] + dy, i[..., 2] + dz)
    return out.astype(np.float32)


def mix(a, b, t):
    return a + (b - a) * t[..., None]


def lantern_sign(u, w, side):
    """The sign on a badge, in metres from its middle: Lantern's lantern (a tall diamond round a flame,
    under a ring), Corvane's two chevrons."""
    def line(d, width):
        return smooth(np.abs(d), width * 0.5 + 0.0009, width * 0.5 - 0.0004)
    if side != "corvane":
        diamond = np.abs(u) / 0.015 + np.abs(w + 0.003) / 0.022 - 1.0
        out = line(diamond * 0.011, 0.0035) + smooth(np.hypot(u * 1.5, w + 0.005), 0.0085, 0.0065)
        out += line(np.hypot(u, w - 0.024) - 0.006, 0.0028)
    else:
        out = 0
        for at in (0.006, -0.012):
            out = out + line(w - at + np.abs(u) * 0.62 - 0.006, 0.006) * smooth(np.abs(u), 0.028, 0.025)
    return np.clip(out, 0, 1)


class Patch:
    """A woven badge: its middle on the body, the way it faces, and which way is up on it."""

    def __init__(self, at, face, up, half_wide, half_high, depth=0.03, plain=False):
        self.plain = plain
        self.at, self.face = np.array(at), unit(np.array(face, float))
        self.up = unit(np.array(up, float) - self.face * np.dot(up, self.face))
        self.side = np.cross(self.up, self.face)
        self.half = (half_wide, half_high)
        self.depth = depth

    def apply(self, maps, look, side, colour, rough, normal, cloth, where):
        d = maps["pos"] - self.at
        u = d @ self.side
        w = d @ self.up
        off = np.abs(d @ self.face)
        facing = (maps["nrm"] @ self.face) > 0.35
        near = (off < self.depth) & facing & where
        corner = 0.008
        q = np.maximum(np.stack([np.abs(u) - self.half[0] + corner, np.abs(w) - self.half[1] + corner]), 0)
        dist = np.hypot(q[0], q[1]) - corner
        inside = smooth(dist, 0.0012, -0.0004) * near
        if inside.max() <= 0:
            return
        weave = 0.9 + 0.2 * noise(maps["pos"], 900.0)
        tone = colour.mean(-1)
        fold = np.clip(tone / (blur(tone, 24) + 1e-4), 0.75, 1.2)
        fold = 1.0 + (fold - 1.0) * 0.4
        patch = np.broadcast_to(look["webbing" if self.plain else "patch"], colour.shape) * (weave * fold)[..., None]
        sign = lantern_sign(u * (0.042 / max(self.half[1], 0.02)) , w * (0.038 / max(self.half[1], 0.02)), side)
        patch = mix(patch, look["sign"] * (weave)[..., None], sign * (0.0 if self.plain else 0.95))
        rim = smooth(dist, -0.0062, -0.0048) * smooth(dist, -0.0018, -0.0030)
        stitch = smooth(np.abs(np.sin((u + w) * 1500.0)), 0.2, 0.7)
        patch = mix(patch, look["cream"] * 0.75 * weave[..., None], rim * (0.35 + 0.45 * stitch) * (0.25 if self.plain else 1.0))
        # Worn: rubbed pale here and there.
        worn = smooth(noise(maps["pos"], 260.0), 0.68, 0.88) * 0.3
        patch = mix(patch, patch * 0.55 + rgb(120, 118, 112) * 0.45, worn)
        colour[...] = mix(colour, patch, inside)
        rough[...] = rough + (0.82 - rough) * inside
        cloth[...] = cloth + (1.0 - cloth) * inside
        flat = np.broadcast_to(np.array([0.5, 0.5, 1.0], np.float32), normal.shape)
        normal[...] = mix(normal, flat, smooth(dist, 0.004, -0.001) * near)
        colour[...] = colour * (1.0 - 0.45 * (smooth(dist, 0.0045, 0.0008) * smooth(dist, -0.0002, 0.0012) * near))[..., None]


def printed_words(colour, maps):
    """Where the library printed yellow or white words on the clothes: the boxes round them on the body."""
    r, g, b = colour[..., 0], colour[..., 1], colour[..., 2]
    yellow = (r > 0.42) & (g > 0.3) & (b < r * 0.6) & (g > r * 0.62)
    yellow &= (maps["material"] == 0) & (maps["trunk"] > 0.5)
    boxes = []
    pos = maps["pos"][yellow]
    nrm = maps["nrm"][yellow]
    for sign in (1.0, -1.0):
        pick = nrm[:, 1] * sign > 0.2
        left = pos[pick]
        while len(left) > 40:
            seed = left[len(left) // 2]
            near = np.abs(left - seed)
            group = (near[:, 0] < 0.11) & (near[:, 2] < 0.045)
            for _ in range(3):
                lo, hi = left[group].min(0), left[group].max(0)
                group = np.all((left > lo - 0.015) & (left < hi + 0.015), axis=1)
            chosen = left[group]
            if len(chosen) > 40:
                lo, hi = chosen.min(0), chosen.max(0)
                boxes.append((lo, hi, sign))
            left = left[~group]
    print("WORDS", int(yellow.sum()), [(np.round((a + b) / 2, 3).tolist(), np.round(b - a, 3).tolist(), c) for a, b, c in boxes])
    return boxes


def halved(a, times):
    """Averaged down to a smaller square."""
    if times <= 1:
        return a
    n = a.shape[0] // times
    return a[:n * times, :n * times].reshape(n, times, n, times, -1).mean((1, 3))


def paint(colour, normal, spec, maps, base):
    """Our own colours over the library's folds and seams, and our badges. Returns colour, normal and
    occlusion, roughness and cloth."""
    rough = np.clip(0.9 - spec * 1.3, 0.28, 0.95)
    cloth = np.zeros_like(spec)
    mat = maps["material"]
    pos = maps["pos"]
    x, z = pos[..., 0], pos[..., 2]
    r, g, b = colour[..., 0], colour[..., 1], colour[..., 2]
    lum = colour @ np.array([0.3, 0.55, 0.15], np.float32)
    covered = mat >= 0
    skin = covered & (r > 0.24) & (r > g * 1.08) & (g > b * 1.02) & (r - b > 0.07) & ((maps["head"] > 0.5) | ((maps["lower"] > 0.5) & (maps["hand"] < 0.3)))
    skin_soft = blur(skin.astype(np.float32), 1)
    eyes = maps["eye"] > 0.5
    body = mat == 0
    head = mat == 1
    helmet = (mat == 2) | (mat == 5)
    lens = mat == 5
    gear = mat == 3
    waist = base.joints["pelvis"][2] + 0.1
    chest_top = base.joints["neck_01"][2] - 0.035

    # Found before anything is dyed, or the yellow of the letters is gone.
    words = printed_words(colour, maps) if PAINT in PALETTES else []
    if PAINT in PALETTES and STYLE != "suit":
        look = PALETTES[PAINT]
        # Full gloves: the library's bare finger ends are painted over.
        hand = body & (maps["hand"] > 0.3)
        boot = body & (z < 0.255) & ((maps["foot"] > 0.35) | (maps["calf"] > 0.5))
        torso = body & (maps["trunk"] > 0.5) & (z > waist + 0.015) & (z < chest_top) & (np.abs(x) < 0.215) & (maps["arm"] < 0.5)
        if STYLE == "shirt":
            torso = torso & False
        belt = body & (z > waist - 0.065) & (z <= waist + 0.015) & (maps["arm"] < 0.3) & (maps["hand"] < 0.2)
        trousers = body & (z <= waist - 0.065) & ~boot & ~hand & (maps["arm"] < 0.4)
        jacket = body & ~(hand | boot | torso | belt | trousers)
        knit = head & ~skin & ~eyes & (z < base.joints["Head"][2] + 0.24)
        # The pattern of camouflage stays, but quiet; plain cloth keeps all of its folds.
        keep = 0.5 if CAMO else 1.15
        # A very quiet pattern of darker and lighter shapes breaks up the cloth.
        shapes = noise(pos, 13.0) * 0.65 + noise(pos, 34.0) * 0.35
        camo = 1.0 + 0.2 * smooth(shapes, 0.56, 0.60) - 0.2 * smooth(shapes, 0.44, 0.40)

        def dye(mask, tint, roughness, amount=keep, weave=0.0, lift=1.0):
            if not mask.any():
                return
            middle = np.median(lum[mask & ~skin]) if (mask & ~skin).any() else 0.2
            tone = np.clip((lum / max(middle, 0.02)), 0.12, 3.2) ** amount
            tone = np.where(tone > 1.5, 1.5 + (tone - 1.5) * 0.35, tone)
            soft = blur((mask & ~skin).astype(np.float32), 1) * (1.0 - skin_soft) * mask
            colour[...] = mix(colour, tint * (tone * lift)[..., None], soft)
            rough[...] = np.where(mask & ~skin, np.clip(roughness - (spec - 0.12) * 0.7, 0.25, 0.97), rough)
            if weave:
                cloth[...] = np.where(mask & ~skin, weave, cloth)

        dye(jacket, look["cloth"], 0.88, weave=1.0)
        dye(trousers, look["trousers"], 0.9, weave=1.0)
        dye(torso, look["vest"], 0.8, weave=0.85)
        dye(belt, look["webbing"], 0.68, weave=0.7)
        dye(hand, look["glove"], 0.52, amount=0.8)
        dye(boot, look["boot"], 0.55, amount=0.8)
        dye(gear, look["pouch"], 0.76, amount=0.75, weave=0.75)
        dye(helmet & ~lens, look["helmet"], 0.86, amount=0.7, weave=0.8)
        if not CAMO:
            colour[...] = colour * np.where((jacket | trousers) & ~skin, camo, 1.0)[..., None]
        # The helmet's cloth cover: mottled, a strap of dark tape round it, rubbed at the rim.
        shell = helmet & ~lens
        mottle = 1.0 + (smooth(noise(pos, 24.0), 0.42, 0.58) - 0.5) * 0.36 + (noise(pos, 260.0) - 0.5) * 0.35
        colour[...] = colour * np.where(shell, mottle, 1.0)[..., None]
        round_it = shell & (np.abs(z - base.joints["Head"][2] - 0.15 - 0.012 * noise(pos, 30.0)) < 0.011)
        colour[...] = colour * np.where(round_it, 0.55, 1.0)[..., None]
        dye(knit, look["knit"], 0.93, weave=0.5)
        # Edges and seams are rubbed pale.
        high = lum - blur(lum, 4)
        wear = smooth(high, 0.018, 0.075) * (body | gear | helmet) * (1.0 - skin_soft) * (0.4 + noise(pos, 45.0))
        colour[...] = mix(colour, colour * 1.45 + 0.035, np.clip(wear, 0, 1) * 0.55)
        # Dust on the boots, the knees and the hems; scuffs on the helmet.
        knee = base.joints["calf_r"][2]
        dust = smooth(z, 0.17, 0.01) * 0.5 + np.exp(-((z - knee - 0.02) / 0.07) ** 2) * smooth(maps["nrm"][..., 1], 0.1, 0.8) * 0.45
        dust = dust * smooth(noise(pos, 17.0) * 0.6 + noise(pos, 71.0) * 0.4, 0.28, 0.72) * (body | gear)
        colour[...] = mix(colour, rgb(108, 96, 80) * (0.5 + lum * 1.1)[..., None], np.clip(dust, 0, 0.34))
        rough[...] = rough + (0.95 - rough) * np.clip(dust, 0, 1)
        scuff = smooth(noise(pos, 95.0), 0.72, 0.86) * smooth(noise(pos, 23.0), 0.5, 0.7) * (helmet & ~lens)
        colour[...] = mix(colour, colour * 1.5 + 0.05, scuff * 0.5)
        # Cloth is never one flat colour: broad faded patches.
        fade = 1.0 + (noise(pos, 9.0) - 0.5) * 0.22 + (noise(pos, 31.0) - 0.5) * 0.12
        colour[...] = colour * np.where((body | gear | helmet) & ~skin, fade, 1.0)[..., None]
        # Folds and seams bite a little deeper, and everything is a touch crisper.
        fold = np.clip(lum / (blur(lum, 9) + 1e-3), 0.6, 1.4) ** 0.22
        worn_on = (body | gear) & ~skin
        colour[...] = colour * np.where(worn_on, fold, 1.0)[..., None]
        colour[...] = colour + np.where(worn_on[..., None], (colour - blur(colour, 1)) * 0.45, 0.0)

    # Skin: a little warmth and life; eyes moist; glass and lenses smooth.
    grey = lum[..., None] * np.ones(3, np.float32)
    colour[...] = mix(colour, mix(colour, grey, np.full_like(spec, 0.12)) * np.array([1.02, 1.0, 0.98], np.float32), skin_soft)
    rough[...] = np.where(skin, np.clip(0.56 - spec * 0.35, 0.34, 0.62), rough)
    rough[...] = np.where(eyes, 0.08, rough)
    # The eyes are the first thing one looks for under a helmet.
    colour[...] = np.where(eyes[..., None], colour * 1.5 + 0.02, colour)
    colour[...] = np.where((skin & head)[..., None], colour * 1.1, colour)
    # A smoked visor: dark, and smooth as glass.
    colour[...] = np.where(lens[..., None], rgb(20, 24, 30) * (0.7 + lum)[..., None], colour)
    rough[...] = np.where(lens, 0.06, rough)
    rough[...] = np.where(mat == 4, np.clip(0.55 - spec * 0.6, 0.28, 0.6), rough)

    if PAINT in PALETTES and STYLE != "suit":
        look = PALETTES[PAINT]
        patches = []
        chest = base.joints["spine_03"]
        for lo, hi, sign in words:
            middle = (lo + hi) * 0.5
            half = (max((hi[0] - lo[0]) * 0.5, 0.028) + 0.008, max((hi[2] - lo[2]) * 0.5, 0.018) + 0.008)
            # Over printed words only a strap of webbing: the badges stay few and small.
            patches.append(Patch(middle, (0, sign, 0), (0, 0, 1), half[0], half[1], 0.035, True))
        shoulder, elbow = base.joints["upperarm_l"], base.joints["lowerarm_l"]
        along = unit(elbow - shoulder)
        out = unit(np.array([-1.0, 0.1, 1.0]) - along * np.dot([-1.0, 0.1, 1.0], along))
        theirs = []
        for (box, kind) in ARMY.get(BASE, []):
            found = spot(base, box)
            if found:
                middle, face, half = found
                theirs.append(kind)
                wide, high = min(max(half[0], 0.018), 0.026), min(max(half[1], 0.01), 0.032)
                patches.append(Patch(middle, face, (0, 0, 1), wide + 0.004, high + 0.004, 0.04, kind == "tape"))
        if "badge" not in theirs:
            patches.append(Patch(shoulder + along * 0.125 + out * 0.055, out, -along, 0.025, 0.031, 0.045))
        for p in patches:
            where = (body | gear) if p.at[0] > -0.2 else body
            p.apply(maps, look, PAINT, colour, rough, normal, cloth, where)
        # One quiet band of the side's colour round the right upper arm, and a tab on the helmet.
        s, e = base.joints["upperarm_r"], base.joints["lowerarm_r"]
        axis = unit(e - s)
        d = pos - s
        down = d @ axis
        radial = np.linalg.norm(d - down[..., None] * axis, axis=-1)
        band = body & (np.abs(down - 0.15) < 0.011) & (radial < 0.085) & (x > 0.17)
        tape = look["sign"] * 0.55 * (0.8 + 0.4 * noise(pos, 700.0))[..., None] * np.clip(lum / (blur(lum, 12) + 1e-4), 0.75, 1.2)[..., None]
        colour[...] = np.where(band[..., None], tape, colour)
        head_at = base.joints["Head"]
        tab = helmet & ~lens & (np.abs(z - head_at[2] - 0.175) < 0.016) & (np.abs(pos[..., 1] - head_at[1] + 0.035) < 0.024) & (np.abs(x) > 0.08)
        colour[...] = np.where(tab[..., None], look["sign"] * 0.6 * (0.85 + 0.3 * noise(pos, 800.0))[..., None], colour)

    ao = np.ones_like(spec)
    return colour, normal, np.stack([ao, rough, cloth], -1)


# ------------------------------------------------------------------ levels of detail and occlusion

def make_object(body, pick, name):
    tri = body.tri[pick]
    used, inverse = np.unique(tri, return_inverse=True)
    co = body.co[used]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(co.tolist(), [], inverse.reshape(-1, 3).tolist())
    layer = mesh.uv_layers.new()
    layer.data.foreach_set("uv", body.uv[pick].astype(np.float32).ravel())
    for p in mesh.polygons:
        p.use_smooth = True
    mesh.normals_split_custom_set(body.nrm[pick].reshape(-1, 3).tolist())
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(ob)
    bones = sorted({b for i in used for b in body.weights[i]})
    groups = {b: ob.vertex_groups.new(name=b) for b in bones}
    for new, old in enumerate(used):
        for bone, w in body.weights[old].items():
            groups[bone].add([new], w, "REPLACE")
    return ob


def welded(ob):
    """One point where the library has two, so that the cutter does not open seams."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00005)
    bm.to_mesh(ob.data)
    bm.free()


def decimated(ob, ratio):
    copy = ob.copy()
    copy.data = ob.data.copy()
    bpy.context.scene.collection.objects.link(copy)
    welded(copy)
    mod = copy.modifiers.new("cut", "DECIMATE")
    mod.ratio = ratio
    mod.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = copy
    for o in bpy.context.selected_objects:
        o.select_set(False)
    copy.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return copy


def read_object(ob):
    mesh = ob.data
    mesh.calc_loop_triangles()
    n = len(mesh.loop_triangles)
    tri_v = np.empty(n * 3, np.int32)
    tri_l = np.empty(n * 3, np.int32)
    mesh.loop_triangles.foreach_get("vertices", tri_v)
    mesh.loop_triangles.foreach_get("loops", tri_l)
    co = np.empty(len(mesh.vertices) * 3, np.float32)
    mesh.vertices.foreach_get("co", co)
    uv = np.empty(len(mesh.loops) * 2, np.float32)
    mesh.uv_layers.active.data.foreach_get("uv", uv)
    normals = np.empty(len(mesh.loops) * 3, np.float32)
    mesh.corner_normals.foreach_get("vector", normals)
    names = [g.name for g in ob.vertex_groups]
    weights = [{names[g.group]: g.weight for g in v.groups} for v in mesh.vertices]
    return (co.reshape(-1, 3)[tri_v].reshape(n, 3, 3), normals.reshape(-1, 3)[tri_l].reshape(n, 3, 3),
            uv.reshape(-1, 2)[tri_l].reshape(n, 3, 2), [weights[i] for i in tri_v])


def bake_ao(objects):
    """How shut in each point is: under the vest, the helmet, the arms. Baked once into the picture."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 3
    img = bpy.data.images.new("ao", AO_SIZE, AO_SIZE, alpha=False)
    img.colorspace_settings.name = "Non-Color"
    img.generated_color = (1.0, 1.0, 1.0, 1.0)
    mat = bpy.data.materials.new("bake")
    mat.use_nodes = True
    node = mat.node_tree.nodes.new("ShaderNodeTexImage")
    node.image = img
    mat.node_tree.nodes.active = node
    world = bpy.data.worlds.new("w")
    scene.world = world
    world.light_settings.distance = 0.22
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for o in objects:
        o.data.materials.clear()
        o.data.materials.append(mat)
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.bake(type="AO", margin=4, use_clear=False)
    a = np.empty(AO_SIZE * AO_SIZE * 4, np.float32)
    img.pixels.foreach_get(a)
    a = a.reshape(AO_SIZE, AO_SIZE, 4)[..., 0]
    a = blur(a, 1)
    if SIZE != AO_SIZE:
        step = np.clip((np.arange(SIZE) + 0.5) * AO_SIZE / SIZE - 0.5, 0, AO_SIZE - 1)
        lo = np.floor(step).astype(int)
        hi = np.minimum(lo + 1, AO_SIZE - 1)
        f = (step - lo).astype(np.float32)
        a = a[lo] * (1 - f)[:, None] + a[hi] * f[:, None]
        a = a[:, lo] * (1 - f) + a[:, hi] * f
    return 0.3 + 0.7 * np.clip(a, 0, 1)


# ------------------------------------------------------------------ writing it out

def skeleton(base):
    """Our bones, parents before children, placed at the person's joints."""
    joints, parents = dict(base.joints), dict(base.parents)
    joints["root"] = np.zeros(3)
    parents["root"] = ""
    for s in ("r", "l"):
        joints["shoulder_" + s] = joints["upperarm_" + s].copy()
        parents["shoulder_" + s] = "clavicle_" + s
        parents["clavicle_" + s] = "spine_03"
        parents["thigh_" + s] = "pelvis"
        # The ends of the fingers, for fitting them round a grip.
        for f in FINGER_NAMES:
            a, b = joints["%s_02_%s" % (f, s)], joints["%s_03_%s" % (f, s)]
            joints["%s_04_%s" % (f, s)] = b + (b - a) * 0.95
            parents["%s_04_%s" % (f, s)] = "%s_03_%s" % (f, s)
    order = ["root"]
    while len(order) < len(joints):
        order += [b for b in joints if b not in order and parents[b] in order]
    return order, parents, joints


def share_shoulder(weights, joints):
    """The top of each upper arm takes only half the arm's roll, so the sleeve does not wring."""
    for s in ("r", "l"):
        start, end = joints["upperarm_" + s], joints["lowerarm_" + s]
        axis = unit(end - start)
        for i, w in enumerate(weights):
            have = w.get("upperarm_" + s, 0.0)
            if have:
                along = float(np.dot(PACKED_CO[i] - start, axis))
                t = float(smooth(along, 0.02, 0.17))
                w["upperarm_" + s] = have * t
                w["shoulder_" + s] = w.get("shoulder_" + s, 0.0) + have * (1 - t)


PACKED_CO = None


def to_game(a):
    return np.stack([a[..., 0], a[..., 2], -a[..., 1]], -1)


def tangents_of(pos, nrm, uv):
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
    np.add.at(T, inverse, np.repeat(t / (np.linalg.norm(t, axis=1, keepdims=True) + 1e-12), 3, 0))
    np.add.at(B, inverse, np.repeat(b / (np.linalg.norm(b, axis=1, keepdims=True) + 1e-12), 3, 0))
    N = nrm.reshape(-1, 3)
    T = T[inverse]
    B = B[inverse]
    T = T - N * np.sum(N * T, 1, keepdims=True)
    T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-12
    W = np.where(np.sum(np.cross(N, T) * B, 1) < 0, -1.0, 1.0)
    return T.reshape(n, 3, 3), W.reshape(n, 3)


def packed(pos, nrm, uv, weights, bones):
    """Shared vertices and indices, in the game's space. Godot's faces wind the other way."""
    order = [0, 2, 1]
    index_of = {b: i for i, b in enumerate(bones)}
    W = np.zeros((len(weights), len(bones)))
    for i, w in enumerate(weights):
        for bone, weight in w.items():
            W[i, index_of[bone]] += weight
    W = W.reshape(-1, 3, len(bones))[:, order].reshape(-1, len(bones))
    tan, sign = tangents_of(pos, nrm, uv)
    pos, nrm, uv, tan, sign = pos[:, order], nrm[:, order], uv[:, order], tan[:, order], sign[:, order]
    flat = np.concatenate([to_game(pos).reshape(-1, 3), to_game(nrm).reshape(-1, 3),
                           np.stack([uv[..., 0], 1 - uv[..., 1]], -1).reshape(-1, 2),
                           to_game(tan).reshape(-1, 3), sign.reshape(-1, 1)], 1)
    top = np.argsort(-W, axis=1)[:, :4]
    weight = np.take_along_axis(W, top, 1)
    weight /= weight.sum(1, keepdims=True) + 1e-12
    key = np.concatenate([np.round(flat, 4), top, np.round(weight, 3)], 1)
    _, index, inverse = np.unique(key, axis=0, return_index=True, return_inverse=True)
    return dict(pos=flat[index, 0:3], nrm=flat[index, 3:6], uv=flat[index, 6:8], tan=flat[index, 8:12],
                bones=top[index], weights=weight[index], index=inverse.ravel())


def hand_frame(joints, s):
    """Rest of the hand bone, as rows x, y, z in the game's space: fingers -z, back of the hand +y."""
    wrist = joints["hand_" + s]
    along = unit(joints["middle_01_" + s] - wrist)
    across = joints["pinky_01_" + s] - joints["index_01_" + s]
    if s == "l":
        across = -across
    across = unit(across - along * np.dot(across, along))
    z = -along
    y = unit(np.cross(z, across))
    frame = np.array([across, y, z])
    return to_game(frame).round(6).tolist()


def export(body, base):
    global PACKED_CO
    bones, parents, joints = skeleton(base)
    PACKED_CO = body.co
    share_shoulder(body.weights, joints)
    folder = os.path.join(WORK, NAME)
    os.makedirs(folder, exist_ok=True)
    meta = {"bones": bones, "parents": [bones.index(parents[b]) if parents[b] else -1 for b in bones],
            "joints": [to_game(joints[b]).round(5).tolist() for b in bones],
            "hands": {s: hand_frame(joints, s) for s in ("r", "l")}, "meshes": []}
    bpy.ops.wm.read_factory_settings(use_empty=True)
    groups = {"body": np.isin(body.material, ["body", "equipment", "pistol"]),
              "head": np.isin(body.material, ["head", "helmet", "glass", "opacity"])}
    full = {g: make_object(body, pick, g) for g, pick in groups.items()}
    totals = sum(int(p.sum()) for p in groups.values())
    blob = bytearray()
    for level, budget in enumerate(TRIS):
        for group, ob in full.items():
            if budget and budget < totals:
                # The head keeps more than its share: it is what one looks at.
                share = budget / totals * (1.25 if group == "head" else 0.93)
                made = decimated(ob, min(share, 1.0))
            else:
                made = ob
            pos, nrm, uv, weights = read_object(made)
            data = packed(pos, nrm, uv, weights, bones)
            entry = {"group": group, "level": level, "triangles": len(pos), "vertices": len(data["pos"])}
            for name, kind in (("pos", np.float32), ("nrm", np.float32), ("uv", np.float32), ("tan", np.float32),
                               ("bones", np.int32), ("weights", np.float32), ("index", np.int32)):
                a = np.ascontiguousarray(data[name], kind)
                entry[name] = [len(blob), a.size]
                blob += a.tobytes()
            meta["meshes"].append(entry)
            print("MESH", group, level, len(pos), "triangles", len(data["pos"]), "points")
            if made is not ob:
                bpy.data.objects.remove(made)
    with open(os.path.join(folder, "model.bin"), "wb") as f:
        f.write(bytes(blob))
    with open(os.path.join(folder, "model.json"), "w") as f:
        json.dump(meta, f)
    return list(full.values())


def build():
    body, base, _ = gather()
    stamp("read")
    colour, normal, spec, solid = pack(body)
    stamp("packed")
    maps = raster(body)
    stamp("mapped")
    colour, normal, orm = paint(colour, normal, spec, maps, base)
    stamp("painted")
    objects = export(body, base)
    stamp("meshes")
    if AO_SIZE:
        orm[..., 0] = bake_ao(objects)
        stamp("occlusion")
    out = os.path.join(ROOT, "game", "characters", "models", NAME)
    os.makedirs(out, exist_ok=True)
    write_webp(os.path.join(out, "colour.webp"), colour, solid=solid if (solid < 0.5).any() else None)
    write_webp(os.path.join(out, "normal.webp"), halved(normal, SIZE // MAPS))
    write_webp(os.path.join(out, "orm.webp"), halved(orm, SIZE // MAPS), 85)
    for kind, normal_map in (("colour", 2), ("normal", 1), ("orm", 2)):
        settings = os.path.join(out, kind + ".webp.import")
        if not os.path.exists(settings):
            with open(settings, "w", newline="\n") as f:
                f.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\n'
                        'compress/normal_map=%d\nmipmaps/generate=true\ndetect_3d/compress_to=0\n' % normal_map)
    stamp("written " + NAME)


def main():
    global WORK
    rest = sys.argv[sys.argv.index("--") + 1:]
    WORK = rest[0]
    names = [a for a in rest[1:] if not a.startswith("--")]
    if "--from" in rest:
        configure(rest[1], rest[2:])
        build()
        return
    for name in names:
        configure(name, OUTFITS[name].split())
        build()


main()
