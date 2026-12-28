# Models Switchyard's rolling stock from nothing but numbers: goods vans, tank wagons, hoppers, flat
# wagons with timber, a brake van and a small diesel shunter, with their frames, springs, wheel sets,
# buffers, ribs and rivets. For each it also paints a picture of where the wagon has weathered (rust
# running down from every rivet and edge, dirt thrown up from the track, faded and chalked paint),
# which game/maps/switchyard/wagon.gdshader lays over photographs of rust, paint and planks.
# Run from the repo root:
#   blender -b --factory-startup -t 2 -P art/switchyard/build_wagons.py -- game/art/switchyard/wagons [names]
#
# Coordinates here are Blender's: x along the wagon, y across, z up from the ground (rail top 0.16).
# Each face carries its paint (vertex colour), a place in the weathering picture (UV) and metres for
# the tiled photographs (UV2), whose u is offset by 100 for each kind of material.
import bpy, sys, os, math, random
import numpy as np
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
OUT = os.path.abspath(args[0])
ONLY = args[1:]
os.makedirs(OUT, exist_ok=True)

PAINT, STEEL, WOOD, GLASS = 0, 1, 2, 3
# While set, the light copy is being made: seen from 16 m and beyond, and throwing the shadow.
FAR = False
RAIL = 0.16
WHEEL = 0.47
GAUGE = 0.7175
FLOOR = 1.15
SIZE = 2048


def lin(hex_):
    c = [int(hex_[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c) + (1.0,)


BLACK = lin("34322e")
CHASSIS = lin("3a342e")
TYRE = lin("6a5c4e")
BRIGHT = lin("8d877c")


class Mesh:
    def __init__(self):
        self.v, self.f, self.c, self.uv, self.uv2, self.smooth = [], [], [], [], [], []
        # Places rust starts from, for the weathering picture: (region, x, z, length, width, strength).
        self.sources = []

    def face(self, pts, color, mat=PAINT, smooth=False, normal=None):
        pts = [Vector(p) for p in pts]
        n = Vector((0, 0, 0))
        for i in range(len(pts)):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            n += Vector(((a.y - b.y) * (a.z + b.z), (a.z - b.z) * (a.x + b.x), (a.x - b.x) * (a.y + b.y)))
        if n.length < 1e-9:
            return
        n.normalize()
        base = len(self.v)
        self.v.extend(pts)
        self.f.append(list(range(base, base + len(pts))))
        self.c.append(color)
        self.smooth.append(smooth)
        region = region_of(n)
        uvs, uv2s = [], []
        for p in pts:
            a, b = flat(region, p)
            uvs.append(atlas(region, a, b))
            # Planks and grain run along the longer way of the face.
            uv2s.append((a + mat * 100.0, b))
        self.uv.append(uvs)
        self.uv2.append(uv2s)

    def box(self, lo, hi, color, mat=PAINT, skip=""):
        x0, y0, z0 = [min(a, b) for a, b in zip(lo, hi)]
        x1, y1, z1 = [max(a, b) for a, b in zip(lo, hi)]
        # Small fittings cannot be made out far off.
        if FAR and sorted((x1 - x0, y1 - y0, z1 - z0))[1] < 0.11:
            return
        p = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
        faces = {"b": (0, 3, 2, 1), "t": (4, 5, 6, 7), "f": (0, 1, 5, 4), "k": (2, 3, 7, 6), "l": (0, 4, 7, 3), "r": (1, 2, 6, 5)}
        for key, ids in faces.items():
            if key not in skip:
                self.face([p[i] for i in ids], color, mat)

    def bar(self, a, b, w, h, color, mat=PAINT, caps=True):
        # A rectangular bar between two points: w across the run (level), h the other way.
        if FAR and (max(w, h) < 0.06 or (Vector(b) - Vector(a)).length < 0.45):
            return
        caps = caps and not FAR
        a, b = Vector(a), Vector(b)
        x = (b - a).normalized()
        ref = Vector((0, 0, 1)) if abs(x.z) < 0.95 else Vector((0, 1, 0))
        s = x.cross(ref).normalized() * (w / 2)
        t = s.cross(x).normalized() * (h / 2)
        ring = lambda p: [p - s - t, p + s - t, p + s + t, p - s + t]
        r0, r1 = ring(a), ring(b)
        mid = (a + b) / 2
        for i in range(4):
            j = (i + 1) % 4
            self.out([r0[i], r0[j], r1[j], r1[i]], mid, color, mat)
        if caps:
            self.out(r0, mid, color, mat)
            self.out(r1, mid, color, mat)

    def out(self, pts, inside, color, mat=PAINT, smooth=False):
        # A face turned to look away from "inside".
        pts = [Vector(p) for p in pts]
        c = sum(pts, Vector()) / len(pts)
        n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
        if n.length < 1e-10:
            n = (pts[2] - pts[0]).cross(pts[-1] - pts[0])
        if n.dot(c - Vector(inside)) < 0:
            pts = pts[::-1]
        self.face(pts, color, mat, smooth)

    def cyl(self, a, b, r, color, sides=12, mat=PAINT, caps=(True, True), r1=None):
        if FAR:
            if r < 0.09:
                return
            sides = max(6, sides // 2)
        a, b = Vector(a), Vector(b)
        x = (b - a).normalized()
        ref = Vector((0, 0, 1)) if abs(x.z) < 0.95 else Vector((0, 1, 0))
        s = x.cross(ref).normalized()
        t = s.cross(x).normalized()
        r1 = r if r1 is None else r1
        low = [a + (s * math.cos(i * math.tau / sides) + t * math.sin(i * math.tau / sides)) * r for i in range(sides)]
        high = [b + (s * math.cos(i * math.tau / sides) + t * math.sin(i * math.tau / sides)) * r1 for i in range(sides)]
        mid = (a + b) / 2
        for i in range(sides):
            j = (i + 1) % sides
            self.out([low[i], low[j], high[j], high[i]], mid, color, mat, sides >= 8)
        if caps[0] and r > 0.001:
            self.out(low, mid, color, mat)
        if caps[1] and r1 > 0.001:
            self.out(high, mid, color, mat)

    def rivet(self, at, n, color, r=0.02, run=0.3):
        if FAR:
            return
        at, n = Vector(at), Vector(n)
        s = n.orthogonal().normalized() * r
        t = n.cross(s).normalized() * r
        tip = at + n * (r * 0.75)
        ring = [at + s, at + t, at - s, at - t]
        for i in range(4):
            self.out([ring[i], ring[(i + 1) % 4], tip], at - n, color)
        if run > 0 and random.random() < 0.6:
            region = region_of(n)
            a, b = flat(region, at)
            self.sources.append((region, a, b - r * 0.5, run * random.uniform(0.3, 1.6), r * random.uniform(0.6, 1.8), random.uniform(0.3, 1.0)))

    def rivets(self, a, b, n, step, color, run=0.3, r=0.018):
        a, b = Vector(a), Vector(b)
        count = max(1, int((b - a).length / step))
        for i in range(count + 1):
            self.rivet(a.lerp(b, i / count), n, color, r, run)

    def drip(self, region, a, b, length, width, strength=1.0):
        self.sources.append((region, a, b, length, width, strength))


# ------------------------------------------------------------ the weathering picture

# Where each face region lies in the picture: pixel rectangle (from the bottom) and the metres it shows.
REGIONS = {
    "side_a": ((0, 0, 2048, 780), (-5.6, 0.0, 11.2, 4.4)),
    "side_b": ((0, 780, 2048, 780), (-5.6, 0.0, 11.2, 4.4)),
    "end": ((0, 1560, 512, 488), (-1.6, 0.0, 3.2, 4.4)),
    "top": ((512, 1560, 1536, 488), (-5.6, -1.6, 11.2, 3.2)),
}


def region_of(n):
    ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
    if az >= ax and az >= ay:
        return "top"
    if ay >= ax:
        return "side_a" if n.y < 0 else "side_b"
    return "end"


def flat(region, p):
    if region.startswith("side"):
        return p.x, p.z
    if region == "end":
        return p.y, p.z
    return p.x, p.y


def atlas(region, a, b):
    (px, py, pw, ph), (a0, b0, w, h) = REGIONS[region]
    u = px + min(max((a - a0) / w, 0.0), 1.0) * pw
    v = py + min(max((b - b0) / h, 0.0), 1.0) * ph
    return (u / SIZE, v / SIZE)


def noise(shape, cells, rng):
    # Smooth value noise: a coarse random grid stretched over the shape.
    gy, gx = max(2, int(cells[0])), max(2, int(cells[1]))
    grid = rng.random((gy + 1, gx + 1))
    y = np.linspace(0, gy - 1e-4, shape[0])
    x = np.linspace(0, gx - 1e-4, shape[1])
    yi, xi = y.astype(int), x.astype(int)
    fy, fx = y - yi, x - xi
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    a = grid[yi][:, xi]
    b = grid[yi][:, xi + 1]
    c = grid[yi + 1][:, xi]
    d = grid[yi + 1][:, xi + 1]
    top = a + (b - a) * fx[None, :]
    bottom = c + (d - c) * fx[None, :]
    return top + (bottom - top) * fy[:, None]


def fbm(shape, cells, rng, octaves=4):
    total, amp, norm = 0, 1.0, 0.0
    for o in range(octaves):
        total = total + noise(shape, (cells[0] * 2 ** o, cells[1] * 2 ** o), rng) * amp
        norm += amp
        amp *= 0.55
    return total / norm


FONT = {
    "0": "01110 10001 10011 10101 11001 10001 01110", "1": "00100 01100 00100 00100 00100 00100 01110",
    "2": "01110 10001 00001 00110 01000 10000 11111", "3": "11110 00001 00001 01110 00001 00001 11110",
    "4": "00010 00110 01010 10010 11111 00010 00010", "5": "11111 10000 11110 00001 00001 10001 01110",
    "6": "00110 01000 10000 11110 10001 10001 01110", "7": "11111 00001 00010 00100 01000 01000 01000",
    "8": "01110 10001 10001 01110 10001 10001 01110", "9": "01110 10001 10001 01111 00001 00010 01100",
    "T": "11111 00100 00100 00100 00100 00100 00100", "K": "10001 10010 10100 11000 10100 10010 10001",
    "M": "10001 11011 10101 10101 10001 10001 10001", "B": "11110 10001 10001 11110 10001 10001 11110",
    "R": "11110 10001 10001 11110 10100 10010 10001", "V": "10001 10001 10001 10001 10001 01010 00100",
    "A": "01110 10001 10001 11111 10001 10001 10001", "G": "01110 10001 10000 10111 10001 10001 01111",
    "P": "11110 10001 10001 11110 10000 10000 10000", "W": "10001 10001 10001 10101 10101 11011 10001",
    "D": "11110 10001 10001 10001 10001 10001 11110", "S": "01111 10000 10000 01110 00001 00001 11110",
    "-": "00000 00000 00000 11111 00000 00000 00000", ".": "00000 00000 00000 00000 00000 00100 00100",
    " ": "00000 00000 00000 00000 00000 00000 00000", "X": "10001 10001 01010 00100 01010 10001 10001",
}


def letter(mask, region, a, b, text, height, strength=0.95):
    # White stencilled lettering, from its lower left corner; reads the right way on either side.
    (px, py, pw, ph), (a0, b0, w, h) = REGIONS[region]
    cell = height / 7.0
    x = a
    for ch in text:
        rows = FONT[ch].split()
        for r, row in enumerate(rows):
            for c, bit in enumerate(row):
                if bit != "1" or (r == 3 and c % 2 == 1 and ch in "08B"):
                    continue
                u = x + c * cell if region == "side_a" else -x - c * cell - cell
                v = b + (6 - r) * cell
                i0, i1 = int((u - a0) / w * pw) + px, int((u + cell - a0) / w * pw) + px
                j0, j1 = int((v - b0) / h * ph) + py, int((v + cell - b0) / h * ph) + py
                mask[max(j0, 0):j1, max(i0, 0):i1, 2] = strength
        x += cell * 6.2


def weather(m, name, seed, rust=1.0, bottom=FLOOR, chalk=(), words=()):
    if FAR:
        return
    rng = np.random.default_rng(seed)
    mask = np.zeros((SIZE, SIZE, 3), np.float32)
    for region, ((px, py, pw, ph), (a0, b0, w, h)) in REGIONS.items():
        a = a0 + (np.arange(pw) + 0.5) / pw * w
        b = b0 + (np.arange(ph) + 0.5) / ph * h
        A, B = np.meshgrid(a, b)
        big = fbm((ph, pw), (h * 1.1, w * 1.1), rng, 5)
        fine = fbm((ph, pw), (h * 9, w * 9), rng, 3)
        streak = fbm((ph, pw), (h * 0.7, w * 11), rng, 3)
        R = np.zeros((ph, pw))
        G = np.zeros((ph, pw))
        # Blotches where the paint has failed, edged by finer speckle.
        R += np.clip((big - (0.70 - 0.08 * rust)) * 7 + (fine - 0.5) * 1.6, 0, 1) * rust
        R += np.clip((fine - 0.74) * 6, 0, 1) * 0.7 * rust
        if region != "top":
            # Along the foot of the body, where water stands and stones strike.
            low = np.clip(1 - (B - bottom) / 0.35, 0, 1) * (B > bottom - 0.4)
            R += np.clip(low * 1.3 + (fine - 0.6) * 1.8 - 0.35, 0, 1) * low * rust
            # Road dirt thrown up from the track.
            G += np.clip(1 - (B - 0.3) / 1.6, 0, 1) * (0.35 + fine * 0.6)
            G += np.clip((streak - 0.55) * 2.2, 0, 1) * 0.45
        else:
            R += np.clip((big - 0.55) * 4 + (fine - 0.5), 0, 1) * 0.8 * rust
            G += np.clip((big - 0.4) * 2, 0, 1) * 0.6 + fine * 0.2
        for sregion, sa, sb, length, width, strength in m.sources:
            if sregion != region:
                continue
            i0 = max(int((sa - width * 2 - a0) / w * pw), 0)
            i1 = min(int((sa + width * 2 - a0) / w * pw) + 1, pw)
            j0 = max(int((sb - length - b0) / h * ph), 0)
            j1 = min(int((sb + width - b0) / h * ph) + 1, ph)
            if i1 <= i0 or j1 <= j0:
                continue
            x = A[j0:j1, i0:i1] - sa
            y = sb - B[j0:j1, i0:i1]
            fall = np.clip(1 - y / length, 0, 1) ** 1.3 * (y > -width)
            wobble = (fine[j0:j1, i0:i1] - 0.5) * width * 1.6
            across = np.clip(1 - np.abs(x + wobble) / (width * (1.0 - 0.5 * np.clip(y / length, 0, 1))), 0, 1)
            head = np.clip(1 - np.hypot(x, y) / (width * 1.5), 0, 1)
            spot = np.clip(fall * across * 1.4 + head, 0, 1) * strength * rust
            R[j0:j1, i0:i1] = np.maximum(R[j0:j1, i0:i1], spot * (0.75 + fine[j0:j1, i0:i1] * 0.5))
        # Faded and scuffed patches.
        light = np.clip((fbm((ph, pw), (h * 1.7, w * 1.7), rng, 4) - 0.56) * 3, 0, 1) * 0.28
        light += np.clip((fbm((ph, pw), (h * 30, w * 5), rng, 2) - 0.72) * 5, 0, 1) * 0.35
        mask[py:py + ph, px:px + pw, 0] = np.clip(R, 0, 1)
        mask[py:py + ph, px:px + pw, 1] = np.clip(G, 0, 1)
        mask[py:py + ph, px:px + pw, 2] = light
    # Chalk marks: a circle, a cross, a few strokes, as shunters leave them.
    r = random.Random(seed)
    for region, ca, cb, size in chalk:
        (px, py, pw, ph), (a0, b0, w, h) = REGIONS[region]
        def dot(a, b, k):
            i, j = int((a - a0) / w * pw) + px, int((b - b0) / h * ph) + py
            mask[j - 1:j + 2, i - 1:i + 2, 2] = np.maximum(mask[j - 1:j + 2, i - 1:i + 2, 2], k)
        for stroke in range(4):
            p = Vector((ca + r.uniform(-size, size), cb + r.uniform(-size, size) * 0.6))
            d = Vector((r.uniform(-1, 1), r.uniform(-1, 1))).normalized()
            turn = r.uniform(-0.09, 0.09)
            for s in range(int(size * 260)):
                d.rotate(Matrix.Rotation(turn, 2))
                p += d * 0.005
                if r.random() < 0.75:
                    dot(p.x, p.y, r.uniform(0.35, 0.7))
    for region, a, b, text, height in words:
        letter(mask, region, a, b, text, height)
    image = bpy.data.images.new(name + "_wear", SIZE, SIZE, alpha=False, float_buffer=False)
    rgba = np.ones((SIZE, SIZE, 4), np.float32)
    rgba[:, :, :3] = mask
    image.pixels.foreach_set(rgba.ravel())
    image.filepath_raw = os.path.join(OUT, name + "_wear.jpg")
    image.file_format = "JPEG"
    bpy.context.scene.render.image_settings.quality = 92
    image.save()
    bpy.data.images.remove(image)


def export(m, name):
    if FAR:
        name += "_far"
    me = bpy.data.meshes.new(name)
    me.from_pydata([v[:] for v in m.v], [], m.f)
    color = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    uv = me.uv_layers.new(name="UVMap")
    uv2 = me.uv_layers.new(name="Metres")
    li = 0
    for poly in me.polygons:
        fi = poly.index
        poly.use_smooth = m.smooth[fi]
        for k in range(poly.loop_total):
            color.data[li].color = m.c[fi]
            uv.data[li].uv = m.uv[fi][k]
            uv2.data[li].uv = m.uv2[fi][k]
            li += 1
    mat = bpy.data.materials.new("wagon")
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    attr = nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Col"
    mat.node_tree.links.new(attr.outputs["Color"], nodes["Principled BSDF"].inputs["Base Color"])
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=True,
                              export_yup=True, export_tangents=False, export_vertex_color="ACTIVE", export_materials="EXPORT")
    tris = sum(len(f) - 2 for f in m.f)
    print(name, "triangles", tris)
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)


# ------------------------------------------------------------ parts under every wagon

def wheelset(m, x, sides=16):
    z = RAIL + WHEEL
    if FAR:
        for s in (-1, 1):
            m.cyl((x, s * GAUGE - 0.05, z), (x, s * GAUGE + 0.06, z), WHEEL, TYRE, 16, STEEL)
        return
    m.cyl((x, -GAUGE, z), (x, GAUGE, z), 0.075, CHASSIS, 8, STEEL, (False, False))
    for s in (-1, 1):
        y = s * GAUGE
        # The tyre with its bright tread, the flange inside the rail, and a dished disc.
        m.cyl((x, y - s * 0.01, z), (x, y + s * 0.075, z), WHEEL, TYRE, sides, STEEL, (False, False))
        m.cyl((x, y - s * 0.045, z), (x, y - s * 0.01, z), WHEEL + 0.028, BRIGHT, sides, STEEL, (True, True))
        m.cyl((x, y + s * 0.075, z), (x, y + s * 0.03, z), WHEEL, TYRE, sides, STEEL, (False, False), WHEEL - 0.07)
        m.cyl((x, y + s * 0.03, z), (x, y + s * 0.09, z), WHEEL - 0.07, CHASSIS, sides, STEEL, (False, False), 0.12)
        m.cyl((x, y + s * 0.02, z), (x, y + s * 0.2, z), 0.11, CHASSIS, 10, STEEL)


def axle_gear(m, x, top=0.9):
    z = RAIL + WHEEL
    if FAR:
        for s in (-1, 1):
            m.box((x - 0.7, s * 1.0 - 0.06, z), (x + 0.7, s * 1.0 + 0.06, z + 0.2), CHASSIS, STEEL)
        return
    for s in (-1, 1):
        y = s * 1.0
        # Axle box in its guides.
        m.box((x - 0.15, y - 0.085, z - 0.15), (x + 0.15, y + 0.085, z + 0.14), CHASSIS, STEEL)
        m.box((x - 0.09, y + s * 0.085, z - 0.11), (x + 0.09, y + s * 0.11, z + 0.09), lin("4a3c30"), STEEL)
        for dx in (-0.2, 0.2):
            m.bar((x + dx, y, top), (x + dx * 0.9, y, z - 0.24), 0.035, 0.09, CHASSIS, STEEL)
        m.bar((x - 0.2, y, z - 0.24), (x + 0.2, y, z - 0.24), 0.03, 0.04, CHASSIS, STEEL)
        # The leaf spring: leaves shorter towards the bottom, bowed down in the middle.
        for leaf in range(3):
            half = 0.72 - leaf * 0.17
            h = z + 0.185 - leaf * 0.033
            prev = None
            for i in range(5):
                t = i / 2.0 - 1.0
                p = Vector((x + t * half, y + s * 0.0, h - 0.07 * (1 - t * t) + 0.04))
                if prev is not None:
                    m.bar(prev, p, 0.09, 0.028, lin("2e2823"), STEEL, False)
                prev = p
        for dx in (-0.74, 0.74):
            m.bar((x + dx, y, z + 0.23), (x + dx * 0.98, y, top), 0.05, 0.05, CHASSIS, STEEL)
        # Brake shoes hung against the tread.
        for dx in (-1, 1):
            m.box((x + dx * 0.47, s * GAUGE - 0.05, z - 0.18), (x + dx * 0.56, s * GAUGE + 0.05, z + 0.16), CHASSIS, STEEL)
            m.bar((x + dx * 0.52, s * GAUGE, z + 0.1), (x + dx * 0.42, s * GAUGE, top), 0.04, 0.03, CHASSIS, STEEL)


def chassis(m, half, frame_color, lever_side=-1, axles=None):
    axles = axles or [-(half - 1.45), half - 1.45]
    for x in axles:
        wheelset(m, x)
        axle_gear(m, x)
    for s in (-1, 1):
        y = s * 1.12
        # Solebar: a channel, its web set back between two flanges.
        m.box((-half, y - 0.03, 0.88), (half, y + 0.03, 1.12), frame_color)
        for z in (0.88, 1.105):
            m.box((-half, y - 0.02, z), (half, y + s * 0.1, z + 0.022), frame_color)
        m.rivets((-half + 0.2, y + s * 0.03, 1.06), (half - 0.2, y + s * 0.03, 1.06), (0, s, 0), 0.42, frame_color, 0.12)
    for end in (-1, 1):
        x = end * half
        m.box((x - end * 0.12, -1.36, 0.86), (x, 1.36, 1.15), frame_color)
        m.rivets((x + end * 0.001, -1.3, 1.1), (x + end * 0.001, 1.3, 1.1), (end, 0, 0), 0.26, frame_color, 0.18)
        for y in (-0.87, 0.87):
            m.box((x, y - 0.14, 0.91), (x + end * 0.04, y + 0.14, 1.19), CHASSIS, STEEL)
            m.cyl((x + end * 0.04, y, 1.05), (x + end * 0.3, y, 1.05), 0.095, CHASSIS, 10, STEEL)
            m.cyl((x + end * 0.3, y, 1.05), (x + end * 0.55, y, 1.05), 0.065, BRIGHT, 8, STEEL)
            m.cyl((x + end * 0.55, y, 1.05), (x + end * 0.6, y, 1.05), 0.17, CHASSIS, 16, STEEL)
        # Draw hook and the slack coupling hanging from it.
        m.bar((x, 0, 1.03), (x + end * 0.25, 0, 1.03), 0.07, 0.1, CHASSIS, STEEL)
        m.bar((x + end * 0.25, 0, 1.03), (x + end * 0.27, 0, 1.14), 0.06, 0.05, CHASSIS, STEEL)
        for y in (-0.08, 0.08):
            m.bar((x + end * 0.2, y, 1.0), (x + end * 0.33, y * 0.4, 0.7), 0.025, 0.025, CHASSIS, STEEL)
        m.bar((x + end * 0.33, -0.05, 0.7), (x + end * 0.33, 0.05, 0.7), 0.035, 0.035, CHASSIS, STEEL)
        # Brake pipe and its hose.
        m.cyl((x + end * 0.02, 0.45, 0.93), (x + end * 0.16, 0.45, 0.93), 0.035, CHASSIS, 8, STEEL)
        prev = Vector((x + end * 0.16, 0.45, 0.93))
        for i in range(1, 0 if FAR else 5):
            t = i / 4
            p = Vector((x + end * (0.16 + 0.14 * math.sin(t * math.pi)), 0.45 - t * 0.2, 0.93 - 0.3 * math.sin(t * 2.6)))
            m.cyl(prev, p, 0.022, lin("1d1b19"), 6, STEEL, (False, False))
            prev = p
    # Under the floor: cross members, the brake cylinder, pull rods and the hand lever.
    for i in range(5):
        x = -half + 0.9 + i * (2 * half - 1.8) / 4
        m.box((x - 0.05, -1.12, 0.93), (x + 0.05, 1.12, 1.07), CHASSIS, STEEL)
    m.cyl((-0.35, 0.3, 0.86), (0.35, 0.3, 0.86), 0.17, CHASSIS, 12, STEEL)
    m.cyl((0.9, -0.4, 0.62), (0.9, -0.4, 0.98), 0.2, CHASSIS, 12, STEEL)
    m.bar((-(half - 2.0), 0.3, 0.72), (half - 2.0, 0.3, 0.72), 0.03, 0.03, CHASSIS, STEEL)
    m.bar((-(half - 2.0), -0.3, 0.68), (half - 2.0, -0.3, 0.68), 0.03, 0.03, CHASSIS, STEEL)
    y = lever_side * 1.3
    m.bar((-0.4, y, 0.9), (1.9, y, 0.66), 0.018, 0.075, lin("77736a"), STEEL)
    m.bar((1.9, y, 0.66), (2.15, y, 0.66), 0.035, 0.035, lin("b8b4a8"), STEEL)
    m.box((1.5, y - 0.03, 0.56), (1.58, y + 0.03, 0.98), CHASSIS, STEEL)


def steps(m, x, side, color):
    y = side * 1.36
    for z in (0.62,):
        m.box((x - 0.22, y - 0.02, z), (x + 0.22, y + side * 0.14, z + 0.03), color, STEEL)
    for dx in (-0.2, 0.2):
        m.bar((x + dx, y + side * 0.02, z), (x + dx, y - side * 0.2, 0.9), 0.03, 0.012, color, STEEL)


# ------------------------------------------------------------ bodies

def roof_arc(m, x0, x1, half_w, spring, rise, color, over=0.07, ribs=True, thick=0.05, inner=None):
    n = 6 if FAR else 10
    ribs = ribs and not FAR
    pts = []
    for i in range(n + 1):
        t = i / n * 2 - 1
        pts.append((t * (half_w + over), spring + rise * (1 - t * t) ** 0.8))
    for i in range(n):
        (y0, z0), (y1, z1) = pts[i], pts[i + 1]
        m.out([(x0, y0, z0), (x1, y0, z0), (x1, y1, z1), (x0, y1, z1)], (0, 0, 0), color, PAINT, True)
        if inner:
            m.out([(x0, y0, z0 - thick), (x1, y0, z0 - thick), (x1, y1, z1 - thick), (x0, y1, z1 - thick)], (0, 0, 99), inner, WOOD, True)
        for x, way in ((x0, -1), (x1, 1)):
            # The eaves board and the gable under the curve.
            m.out([(x, y0, z0 - thick), (x, y1, z1 - thick), (x, y1, z1), (x, y0, z0)], (x - way, 0, z0), color)
            m.out([(x - way * over, y0, spring - 0.02), (x - way * over, y1, spring - 0.02), (x - way * over, y1, z1 - thick), (x - way * over, y0, z0 - thick)],
                  (x - way * 9, 0, spring), color)
    for y in (-(half_w + over), half_w + over):
        m.box((x0, y - 0.02, spring - 0.06), (x1, y + 0.02, spring + 0.005), color)
    if ribs:
        for k in range(int((x1 - x0) / 1.15) + 1):
            x = x0 + 0.06 + k * (x1 - x0 - 0.12) / max(1, int((x1 - x0) / 1.15))
            for i in range(n):
                (y0, z0), (y1, z1) = pts[i], pts[i + 1]
                m.bar((x, y0, z0 + 0.008), (x, y1, z1 + 0.008), 0.05, 0.018, color, PAINT, False)


def angle(m, a, b, n, color, wide=0.09, thick=0.028, step=0.22, run=0.3):
    # A riveted angle iron or strut standing proud of a wall that faces "n".
    if FAR:
        return
    a, b, n = Vector(a), Vector(b), Vector(n)
    off = n * (thick / 2)
    x = (b - a).normalized()
    s = x.cross(n).normalized() * (wide / 2)
    p = [a - s, a + s, b + s, b - s]
    q = [v + n * thick for v in p]
    mid = (a + b) / 2 - n
    m.out(q, mid, color)
    for i in range(4):
        j = (i + 1) % 4
        m.out([p[i], p[j], q[j], q[i]], (a + b) / 2 + off, color)
    count = max(1, int((b - a).length / step))
    for i in range(count):
        m.rivet(a.lerp(b, (i + 0.5) / count) + n * thick, n, color, 0.016, run)


def hinge(m, x, y, z, side, color):
    m.box((x - 0.035, y - 0.01, z - 0.06), (x + 0.035, y + side * 0.035, z + 0.06), color, STEEL)
    m.bar((x, y + side * 0.02, z), (x + 0.3, y + side * 0.012, z), 0.012, 0.045, color, STEEL)
    m.drip("side_a" if side < 0 else "side_b", x, z - 0.05, 0.5, 0.035, 0.8)


def van_panel(m, x0, x1, z0, z1, y, side, color, diagonal):
    n = (0, side, 0)
    angle(m, (x0 + 0.05, y, z0), (x0 + 0.05, y, z1), n, color)
    angle(m, (x1 - 0.05, y, z0), (x1 - 0.05, y, z1), n, color)
    angle(m, (x0, y, z0 + 0.05), (x1, y, z0 + 0.05), n, color, 0.1)
    angle(m, (x0, y, z1 - 0.05), (x1, y, z1 - 0.05), n, color)
    if diagonal > 0:
        angle(m, (x0 + 0.1, y, z0 + 0.1), (x1 - 0.1, y, z1 - 0.1), n, color, 0.075)
    elif diagonal < 0:
        angle(m, (x0 + 0.1, y, z1 - 0.1), (x1 - 0.1, y, z0 + 0.1), n, color, 0.075)
    for x in (x0 + 0.05, x1 - 0.05):
        for z in (z0 + 0.1, z1 - 0.1):
            for dx in (-0.06, 0.06):
                m.rivet((x + dx, y + side * 0.028, z), n, color, 0.02, 0.6)


def door_leaf(m, x0, x1, z0, z1, y, side, color):
    n = (0, side, 0)
    m.box((x0 + 0.012, y - 0.02, z0 + 0.02), (x1 - 0.012, y + side * 0.02, z1 - 0.02), color)
    face = y + side * 0.02
    for z in (z0 + 0.08, (z0 + z1) / 2, z1 - 0.08):
        angle(m, (x0 + 0.04, face, z), (x1 - 0.04, face, z), n, color, 0.085, 0.022)
    angle(m, (x0 + 0.1, face, z0 + 0.14), (x1 - 0.1, face, (z0 + z1) / 2 - 0.06), n, color, 0.07, 0.018)
    angle(m, (x0 + 0.1, face, (z0 + z1) / 2 + 0.06), (x1 - 0.1, face, z1 - 0.14), n, color, 0.07, 0.018)
    angle(m, (x0 + 0.05, face, z0), (x0 + 0.05, face, z1), n, color, 0.08, 0.022)
    angle(m, (x1 - 0.05, face, z0), (x1 - 0.05, face, z1), n, color, 0.08, 0.022)
    # Door bar, handle and rollers on the runner above.
    m.cyl(((x0 + x1) / 2, face + side * 0.045, z0 + 0.25), ((x0 + x1) / 2, face + side * 0.045, z1 - 0.2), 0.016, BLACK, 6, STEEL)
    m.bar(((x0 + x1) / 2, face + side * 0.05, 1.95), ((x0 + x1) / 2 + 0.22, face + side * 0.05, 1.9), 0.025, 0.04, BLACK, STEEL)
    for x in (x0 + 0.2, x1 - 0.2):
        m.box((x - 0.035, face - side * 0.005, z1 - 0.02), (x + 0.035, face + side * 0.03, z1 + 0.14), BLACK, STEEL)
        m.cyl((x, face + side * 0.005, z1 + 0.12), (x, face + side * 0.055, z1 + 0.12), 0.055, BLACK, 10, STEEL)
        m.drip("side_a" if side < 0 else "side_b", x, z1 - 0.03, 0.9, 0.05, 0.9)


def boxcar(open_):
    random.seed(11 + int(open_))
    m = Mesh()
    half, w, top = 4.6, 1.34, 3.5
    color = lin("ffffff")
    frame = lin("4a4038")
    wood = lin("8a7660")
    chassis(m, half, frame, -1)
    door = 1.2
    for side in (-1, 1):
        y = side * w
        for x0, x1 in ((-half, -door), (door, half)):
            if open_:
                # A wall with an inside: boards seen from within.
                m.out([(x0, y, FLOOR), (x1, y, FLOOR), (x1, y, top), (x0, y, top)], (0, 0, 2), color)
                m.out([(x0, y - side * 0.07, FLOOR), (x1, y - side * 0.07, FLOOR), (x1, y - side * 0.07, top), (x0, y - side * 0.07, top)],
                      (0, side * 9, 2), wood, WOOD)
            else:
                m.out([(x0, y, FLOOR), (x1, y, FLOOR), (x1, y, top), (x0, y, top)], (0, 0, 2), color)
            mid = (x0 + x1) / 2
            van_panel(m, x0, mid, FLOOR, top, y, side, color, 1 if x0 < 0 else -1)
            van_panel(m, mid, x1, FLOOR, top, y, side, color, -1 if x0 < 0 else 1)
        # Over and under the doorway.
        angle(m, (-door - 0.06, y, FLOOR), (-door - 0.06, y, top), (0, side, 0), color, 0.12, 0.05)
        angle(m, (door + 0.06, y, FLOOR), (door + 0.06, y, top), (0, side, 0), color, 0.12, 0.05)
        m.box((-door, y - side * 0.08, top - 0.14), (door, y + side * 0.01, top), color)
        # The runner the doors hang from.
        x_from, x_to = (-half + 0.3, half - 0.3)
        m.box((x_from, y + side * 0.06, top - 0.075), (x_to, y + side * 0.085, top - 0.035), BLACK, STEEL)
        for k in range(9):
            x = x_from + k * (x_to - x_from) / 8
            m.box((x - 0.025, y, top - 0.09), (x + 0.025, y + side * 0.06, top - 0.04), BLACK, STEEL)
        if open_:
            # Slid right back over the panels, one leaf to each side.
            door_leaf(m, -door - 1.2, -door, FLOOR, top - 0.2, y + side * 0.085, side, color)
            door_leaf(m, door, door + 1.2, FLOOR, top - 0.2, y + side * 0.085, side, color)
        else:
            door_leaf(m, -door, 0.0, FLOOR, top - 0.2, y + side * 0.03, side, color)
            door_leaf(m, 0.0, door, FLOOR, top - 0.2, y + side * 0.03, side, color)
            steps(m, -0.6, side, BLACK)
        # A card holder and a label.
        m.box((half - 0.75, y, 1.42), (half - 0.5, y + side * 0.03, 1.66), BLACK, STEEL)
        m.box((half - 0.73, y + side * 0.03, 1.44), (half - 0.52, y + side * 0.034, 1.64), lin("c9c2ac"), PAINT)
    for end in (-1, 1):
        x = end * half
        m.out([(x, -w, FLOOR), (x, w, FLOOR), (x, w, top), (x, -w, top)], (0, 0, 2), color)
        if open_:
            x1 = x - end * 0.08
            m.out([(x1, -w, FLOOR), (x1, w, FLOOR), (x1, w, top), (x1, -w, top)], (end * 99, 0, 2), wood, WOOD)
        for y in (-w + 0.05, -0.45, 0.45, w - 0.05):
            angle(m, (x, y, FLOOR), (x, y, top), (end, 0, 0), color, 0.1, 0.04)
        angle(m, (x, -w, top - 0.05), (x, w, top - 0.05), (end, 0, 0), color, 0.09)
        angle(m, (x, -w, 1.2), (x, w, 1.2), (end, 0, 0), color, 0.11)
        # Lamp irons and a vent hood.
        for y in (-w + 0.18, w - 0.18):
            m.box((x + end * 0.04, y - 0.015, 1.6), (x + end * 0.09, y + 0.015, 1.82), BLACK, STEEL)
        m.box((x, -0.18, top - 0.45), (x + end * 0.09, 0.18, top - 0.28), color)
    if open_:
        # Floor boards inside, and the sill the ramps rest on.
        m.face([(-half, -w, FLOOR + 0.002), (half, -w, FLOOR + 0.002), (half, w, FLOOR + 0.002), (-half, w, FLOOR + 0.002)], wood, WOOD)
        for side in (-1, 1):
            m.box((-door, side * w - side * 0.06, FLOOR - 0.04), (door, side * w + side * 0.03, FLOOR + 0.004), BRIGHT, STEEL)
    else:
        m.face([(-half, w, FLOOR), (half, w, FLOOR), (half, -w, FLOOR), (-half, -w, FLOOR)], BLACK, STEEL)
    roof_arc(m, -half - 0.06, half + 0.06, w, top, 0.45, lin("77746c"), inner=wood if open_ else None)
    for side in ("side_a", "side_b"):
        for x in np.arange(-4.4, 4.4, 0.55):
            m.drip(side, float(x) + random.uniform(-0.2, 0.2), top - 0.02, random.uniform(0.15, 1.1), random.uniform(0.02, 0.07), random.uniform(0.2, 0.8))
    name = "boxcar_open" if open_ else "boxcar"
    number = "B 776 442" if not open_ else "B 781 205"
    words = [(s, -3.9, 1.75, "12T", 0.13) for s in ("side_a", "side_b")]
    words += [(s, -3.9, 1.5, number, 0.17) for s in ("side_a", "side_b")]
    words += [(s, 2.25, 2.5, "XP", 0.2) for s in ("side_a", "side_b")]
    words += [(s, 2.25, 2.25, "WB 10-6", 0.09) for s in ("side_a", "side_b")]
    weather(m, name, 3 + int(open_), 1.0, FLOOR,
            chalk=[("side_a", -2.3, 2.3, 0.25), ("side_b", 2.9, 1.9, 0.3), ("side_a", 3.3, 1.8, 0.18)], words=words)
    export(m, name)


def hopper():
    random.seed(21)
    m = Mesh()
    half = 4.3
    color = lin("ffffff")
    chassis(m, half, lin("403a33"), 1)
    top, knee, low = 3.45, 2.45, 1.3
    w, narrow = 1.42, 0.72
    x_top, x_low = 4.12, 2.9
    ring = lambda x, y, z: [(-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]
    a, b, c = ring(x_top, w, top), ring(x_top, w, knee), ring(x_low, narrow, low)
    for upper, lower, mid in ((a, b, (0, 0, 2.9)), (b, c, (0, 0, 2.0))):
        for i in range(4):
            j = (i + 1) % 4
            m.out([upper[i], upper[j], lower[j], lower[i]], mid, color)
    # Its inside, down to the load.
    ia = ring(x_top - 0.06, w - 0.06, top)
    ib = ring(x_top - 0.06, w - 0.06, knee + 0.4)
    for i in range(4):
        j = (i + 1) % 4
        m.out([ia[i], ia[j], ib[j], ib[i]], (99 if i == 1 else -99 if i == 3 else 0, 99 if i == 2 else -99 if i == 0 else 0, 3), lin("7a6a5a"), STEEL)
    for y in (-w + 0.03, w - 0.03):
        m.box((-x_top, y - 0.06, top - 0.03), (x_top, y + 0.06, top + 0.05), color)
    for x in (-x_top + 0.03, x_top - 0.03):
        m.box((x - 0.06, -w, top - 0.03), (x + 0.06, w, top + 0.05), color)
    # The load: broken stone heaped down the middle.
    nx, ny = (8, 4) if FAR else (22, 8)
    heap = {}
    for i in range(nx + 1):
        for j in range(ny + 1):
            u, v = i / nx * 2 - 1, j / ny * 2 - 1
            h = 3.0 + 0.42 * (1 - v * v) * (0.75 + 0.25 * math.sin(u * 7.3) * math.cos(u * 3.1)) * min(1.0, (1 - abs(u)) * 4)
            heap[i, j] = (u * (x_top - 0.07) + random.uniform(-0.05, 0.05) * (0 < i < nx), v * (w - 0.07) + random.uniform(-0.05, 0.05) * (0 < j < ny),
                          h + random.uniform(-0.07, 0.07))
    for i in range(nx):
        for j in range(ny):
            tone = random.uniform(0.6, 1.25)
            stone = tuple(c_ * tone for c_ in lin("6d675e")[:3]) + (1.0,)
            m.face([heap[i, j], heap[i + 1, j], heap[i + 1, j + 1]], stone, STEEL)
            m.face([heap[i, j], heap[i + 1, j + 1], heap[i, j + 1]], stone, STEEL)
    for side in (-1, 1):
        n = (0, side, 0)
        y = side * w
        for x in (-x_top + 0.06, -2.75, -1.37, 0.0, 1.37, 2.75, x_top - 0.06):
            angle(m, (x, y, knee - 0.02), (x, y, top - 0.02), n, color, 0.11, 0.06, 0.16)
            # The rib carried down the slope to the frame.
            x_end = max(-x_low, min(x_low, x))
            m.bar((x, y, knee), (x_end * 1.0, side * (narrow + 0.03), low), 0.1, 0.07, color)
            m.drip("side_a" if side < 0 else "side_b", x, knee, 1.0, 0.09, 0.9)
        angle(m, (-x_top, y, knee), (x_top, y, knee), n, color, 0.09, 0.035, 0.2, 0.4)
        # Discharge doors with their hand gear.
        for x in (-1.5, 1.5):
            m.box((x - 0.75, side * 0.68, 0.98), (x + 0.75, side * 0.86, 1.36), lin("4a3c30"), STEEL)
            m.cyl((x, side * 0.9, 1.15), (x, side * 1.22, 1.15), 0.03, BLACK, 8, STEEL)
            m.cyl((x, side * 1.22, 1.15), (x, side * 1.26, 1.15), 0.17, lin("77736a"), 14, STEEL)
    for end in (-1, 1):
        for y in (-0.95, 0.95):
            m.bar((end * x_low, y * 0.6, low), (end * x_top, y, knee), 0.11, 0.11, color)
            m.bar((end * (half - 0.15), y, 1.12), (end * (x_top - 0.02), y, knee + 0.05), 0.1, 0.1, color)
        for y in (-w + 0.05, 0.0, w - 0.05):
            angle(m, (end * x_top, y, knee), (end * x_top, y, top), (end, 0, 0), color, 0.11, 0.05, 0.16)
        # A ladder up each end.
        for y in (0.55, 0.95):
            m.bar((end * (half - 0.04), y, 1.15), (end * (x_top + 0.09), y, top + 0.05), 0.03, 0.03, BLACK, STEEL)
        for k in range(8):
            t = (k + 0.5) / 8
            x = end * ((half - 0.04) * (1 - t) + (x_top + 0.09) * t)
            m.bar((x, 0.55, 1.15 + t * (top - 1.1)), (x, 0.95, 1.15 + t * (top - 1.1)), 0.022, 0.022, BLACK, STEEL)
    # The white diagonal that marks the end with the door.
    words = [(s, -3.6, 2.62, "21T", 0.15) for s in ("side_a", "side_b")]
    words += [(s, -3.6, 2.9, "B 412 708", 0.17) for s in ("side_a", "side_b")]
    for side in (-1, 1):
        y = side * (w + 0.004)
        m.face([(1.55, y, knee + 0.1), (1.8, y, knee + 0.1), (3.75, y, top - 0.08), (3.5, y, top - 0.08)][::(1 if side < 0 else -1)], lin("d8d6cc"), PAINT)
    weather(m, "hopper", 31, 1.35, knee, chalk=[("side_a", 0.7, 2.9, 0.2), ("side_b", -0.6, 2.8, 0.22)], words=words)
    export(m, "hopper")


def tank():
    random.seed(41)
    m = Mesh()
    half, r, zc, length = 4.4, 1.18, 2.45, 3.75
    color = lin("ffffff")
    frame = lin("38332d")
    chassis(m, half, frame, -1)
    sides = 12 if FAR else 22
    prof = [(-length - 0.36, 0.0), (-length - 0.32, r * 0.5), (-length - 0.2, r * 0.82), (-length, r)]
    seams = [] if FAR else [-2.55, -1.3, 0.0, 1.3, 2.55]
    for x in seams:
        prof += [(x - 0.045, r), (x - 0.04, r + 0.013), (x + 0.04, r + 0.013), (x + 0.045, r)]
    prof += [(length, r), (length + 0.2, r * 0.82), (length + 0.32, r * 0.5), (length + 0.36, 0.0)]
    for k in range(len(prof) - 1):
        (x0, r0), (x1, r1) = prof[k], prof[k + 1]
        for i in range(sides):
            a0, a1 = i * math.tau / sides, (i + 1) * math.tau / sides
            p = lambda x, rr, a: (x, math.cos(a) * rr, zc + math.sin(a) * rr)
            pts = [p(x0, r0, a0), p(x1, r1, a0), p(x1, r1, a1), p(x0, r0, a1)]
            if r0 == 0.0:
                pts = [pts[0], pts[1], pts[2]]
            elif r1 == 0.0:
                pts = [pts[0], pts[1], pts[3]]
            m.out(pts, ((x0 + x1) / 2 * 0.9, 0, zc), color, PAINT, True)
    for x in seams:
        for side in (-1, 1):
            m.drip("side_a" if side < 0 else "side_b", x, zc + 0.5, 1.4, 0.08, 0.55)
    # Cradles and the straps that hold the barrel down.
    for x in (-2.7, 2.7):
        for i in range(8):
            a0 = math.pi * (1.22 + 0.56 * i / 8)
            a1 = math.pi * (1.22 + 0.56 * (i + 1) / 8)
            m.bar((x, math.cos(a0) * (r + 0.07), zc + math.sin(a0) * (r + 0.07)), (x, math.cos(a1) * (r + 0.07), zc + math.sin(a1) * (r + 0.07)), 0.34, 0.14, frame)
        m.box((x - 0.2, -1.1, 1.05), (x + 0.2, 1.1, 1.25), frame)
    for x in (-1.9, 1.9):
        prev = None
        for i in range(0 if FAR else 13):
            a = math.pi * (-0.12 + 1.24 * i / 12)
            p = Vector((x, math.cos(a) * (r + 0.018), zc + math.sin(a) * (r + 0.018)))
            if prev is not None:
                m.bar(prev, p, 0.07, 0.016, frame, STEEL, False)
            prev = p
        for side in (-1, 1):
            m.bar((x, side * (r + 0.02), zc - 0.35), (x, side * 1.14, 1.1), 0.05, 0.05, frame, STEEL)
    # Filling dome with its lid, clamps and vent.
    m.cyl((0, 0, zc + r - 0.08), (0, 0, zc + r + 0.3), 0.46, color, 22)
    m.cyl((0, 0, zc + r + 0.3), (0, 0, zc + r + 0.36), 0.52, frame, 22, STEEL)
    m.cyl((0, 0, zc + r + 0.36), (0, 0, zc + r + 0.44), 0.4, frame, 18, STEEL, (False, True), 0.14)
    for i in range(6):
        a = i * math.tau / 6
        m.box((math.cos(a) * 0.5 - 0.04, math.sin(a) * 0.5 - 0.04, zc + r + 0.27), (math.cos(a) * 0.5 + 0.04, math.sin(a) * 0.5 + 0.04, zc + r + 0.42), frame, STEEL)
    m.cyl((0.75, 0, zc + r), (0.75, 0, zc + r + 0.22), 0.06, frame, 8, STEEL)
    m.cyl((0.75, 0, zc + r + 0.22), (0.75, 0, zc + r + 0.27), 0.11, frame, 10, STEEL)
    # Walkway with its grating and hand rail, and a ladder down each side.
    deck = zc + r + 0.06
    for side in (-1, 1):
        if FAR:
            m.box((-1.7, side * 0.53, deck - 0.03), (1.7, side * 0.9, deck), lin("57534b"), STEEL)
        for k in range(0 if FAR else 7):
            y = side * (0.55 + k * 0.055)
            m.box((-1.7, y - 0.014, deck - 0.02), (1.7, y + 0.014, deck), lin("57534b"), STEEL)
        for x in (-1.7, -0.6, 0.6, 1.7):
            m.bar((x, side * 0.93, deck - 0.3), (x, side * 0.93, deck + 0.02), 0.04, 0.04, frame, STEEL)
            m.box((x - 0.03, side * 0.5, deck - 0.05), (x + 0.03, side * 0.93, deck - 0.02), frame, STEEL)
        for x in (-0.33, 0.07):
            m.bar((x, side * 1.26, 0.7), (x, side * 1.26, zc), 0.035, 0.035, frame, STEEL)
            m.bar((x, side * 1.26, zc), (x, side * 0.98, deck + 0.5), 0.035, 0.035, frame, STEEL)
        for k in range(9):
            z = 0.75 + k * 0.33
            y = 1.26 if z <= zc else 1.26 - (z - zc) / (deck + 0.5 - zc) * 0.28
            m.bar((-0.33, side * y, z), (0.07, side * y, z), 0.022, 0.022, frame, STEEL)
    for x in (-1.7, 1.7):
        m.bar((x, -0.93, deck), (x, -0.93, deck + 0.0), 0.03, 0.03, frame, STEEL)
    # The bottom outlet and its wheel.
    m.cyl((0.55, 0, zc - r - 0.05), (0.55, 0, 0.98), 0.14, frame, 12, STEEL)
    m.cyl((0.55, -1.18, 1.0), (0.55, 1.18, 1.0), 0.09, frame, 10, STEEL)
    for side in (-1, 1):
        m.cyl((0.55, side * 1.18, 1.0), (0.55, side * 1.24, 1.0), 0.13, lin("8e2f22"), 12, STEEL)
        for k in range(3):
            a = k * math.pi / 3
            m.bar((0.55 - math.cos(a) * 0.11, side * 1.25, 1.0 - math.sin(a) * 0.11), (0.55 + math.cos(a) * 0.11, side * 1.25, 1.0 + math.sin(a) * 0.11), 0.018, 0.018, lin("8e2f22"), STEEL)
        # Hazard boards: orange with a black rim.
        y = side * (r + 0.04)
        m.box((-3.1, y - 0.008, 2.14), (-2.55, y + 0.008, 2.56), BLACK, PAINT)
        m.box((-3.07, y + side * 0.008, 2.17), (-2.58, y + side * 0.014, 2.53), lin("d8701c"), PAINT)
        m.box((-3.07, y + side * 0.014, 2.343), (-2.58, y + side * 0.018, 2.357), BLACK, PAINT)
    words = []
    for s in ("side_a", "side_b"):
        words += [(s, -3.03, 2.4, "33", 0.1), (s, -3.03, 2.21, "1203", 0.1), (s, 1.55, 2.5, "RBG 7.812", 0.14), (s, 1.55, 2.27, "58.5 T", 0.1)]
    weather(m, "tank", 51, 0.7, 1.3, chalk=[("side_a", 0.9, 2.2, 0.2), ("side_b", -1.0, 2.4, 0.2)], words=words)
    export(m, "tank")


def flat_wagon():
    random.seed(61)
    m = Mesh()
    half = 5.0
    frame = lin("5a4436")
    chassis(m, half, frame, 1)
    # Deck of separate boards laid across.
    x = -half
    while x < half - 0.02:
        wide = random.uniform(0.19, 0.24)
        tone = random.uniform(0.7, 1.15)
        c = tuple(v * tone for v in lin("8a735a")[:3]) + (1.0,)
        m.box((x + 0.006, -1.36, 1.1), (min(x + wide, half) - 0.006, 1.36, FLOOR + random.uniform(-0.006, 0.0)), c, WOOD)
        x += wide
    for side in (-1, 1):
        m.box((-half, side * 1.36 - side * 0.05, 1.02), (half, side * 1.38, 1.14), frame, STEEL)
        for k in range(8):
            x = -half + 0.3 + k * (2 * half - 0.6) / 7
            # Stake pockets, and stanchions standing in the ones round the load.
            m.box((x - 0.07, side * 1.37, 0.96), (x + 0.07, side * 1.45, 1.14), frame, STEEL)
            if k in (0, 1, 3, 5, 6, 7):
                tall = 2.35 if k < 4 else 1.75
                m.bar((x, side * 1.3, 1.14), (x + random.uniform(-0.02, 0.02), side * random.uniform(1.29, 1.34), tall), 0.09, 0.09, frame, STEEL)
    # Sawn timber: squared baulks in layers with battens between.
    def stack(x0, x1, z, layers, deep):
        for layer in range(layers):
            y = -deep
            if FAR:
                m.box((x0, -deep, z), (x1, deep, z + 0.16), lin("8f744e"), WOOD)
                y = deep
            while y < deep - 0.05:
                wide = random.uniform(0.2, 0.28)
                wide = min(wide, deep - y)
                tone = random.uniform(0.75, 1.3)
                c = tuple(v * tone for v in lin("8f744e")[:3]) + (1.0,)
                a = x0 + random.uniform(-0.09, 0.09)
                b = x1 + random.uniform(-0.09, 0.09)
                m.box((a, y + 0.008, z), (b, y + wide - 0.008, z + 0.16), c, WOOD)
                # The sawn ends are paler.
                pale = tuple(min(v * 1.25, 1) for v in c[:3]) + (1.0,)
                for ex, way in ((a, -1), (b, 1)):
                    m.out([(ex + way * 0.002, y + 0.02, z + 0.012), (ex + way * 0.002, y + wide - 0.02, z + 0.012),
                           (ex + way * 0.002, y + wide - 0.02, z + 0.148), (ex + way * 0.002, y + 0.02, z + 0.148)], (ex - way, y, z), pale, WOOD)
                y += wide
            z += 0.16
            if layer < layers - 1:
                for x in (x0 + 0.5, (x0 + x1) / 2, x1 - 0.5):
                    m.box((x - 0.05, -deep, z), (x + 0.05, deep, z + 0.03), lin("6d5a40"), WOOD)
                z += 0.03
        return z
    top = stack(-4.55, -0.65, FLOOR, 6, 1.18)
    stack(1.85, 4.35, FLOOR, 3, 1.12)
    for x in (-3.6, -1.6):
        for y in (-1.2, 1.2):
            m.bar((x, y, 1.12), (x, y, top + 0.012), 0.012, 0.05, lin("3a3d3e"), STEEL)
        m.bar((x, -1.2, top + 0.012), (x, 1.2, top + 0.012), 0.05, 0.012, lin("3a3d3e"), STEEL)
    weather(m, "flat", 71, 1.2, 0.95, words=[(s, -4.4, 0.92, "B 930 114", 0.11) for s in ("side_a", "side_b")])
    export(m, "flat")


def brake_van():
    random.seed(81)
    m = Mesh()
    half = 3.5
    body, w, top = 2.45, 1.32, 3.35
    color = lin("ffffff")
    frame = lin("403a33")
    chassis(m, half, frame, -1)
    for side in (-1, 1):
        y = side * w
        n = (0, side, 0)
        m.out([(-body, y, FLOOR), (body, y, FLOOR), (body, y, top), (-body, y, top)], (0, 0, 2), color)
        for x in (-body + 0.05, -1.45, -0.45, 0.45, 1.45, body - 0.05):
            angle(m, (x, y, FLOOR), (x, y, top), n, color, 0.08, 0.025, 0.2)
        angle(m, (-body, y, 2.05), (body, y, 2.05), n, color, 0.09, 0.03)
        angle(m, (-body, y, FLOOR + 0.06), (body, y, FLOOR + 0.06), n, color, 0.11, 0.03)
        for x in (-0.95, 0.95):
            # A window: frame proud, pane set in.
            m.box((x - 0.37, y, 2.25), (x + 0.37, y + side * 0.04, 2.85), lin("c9c2ac"), PAINT)
            m.box((x - 0.31, y + side * 0.041, 2.31), (x + 0.31, y + side * 0.046, 2.79), lin("2a3238"), GLASS)
            m.box((x - 0.012, y + side * 0.046, 2.31), (x + 0.012, y + side * 0.055, 2.79), lin("c9c2ac"), PAINT)
            m.drip("side_a" if side < 0 else "side_b", x - 0.3, 2.24, 0.6, 0.05, 0.7)
            m.drip("side_a" if side < 0 else "side_b", x + 0.3, 2.24, 0.7, 0.05, 0.7)
    for end in (-1, 1):
        x = end * body
        m.out([(x, -w, FLOOR), (x, w, FLOOR), (x, w, top), (x, -w, top)], (0, 0, 2), color)
        # Door to the veranda, with a window.
        m.box((x, -0.42, FLOOR), (x + end * 0.035, 0.42, 3.05), color)
        angle(m, (x + end * 0.035, -0.42, FLOOR), (x + end * 0.035, -0.42, 3.05), (end, 0, 0), color, 0.07, 0.015)
        angle(m, (x + end * 0.035, 0.42, FLOOR), (x + end * 0.035, 0.42, 3.05), (end, 0, 0), color, 0.07, 0.015)
        m.box((x + end * 0.035, -0.27, 2.3), (x + end * 0.042, 0.27, 2.85), lin("2a3238"), GLASS)
        m.cyl((x + end * 0.04, 0.28, 2.05), (x + end * 0.09, 0.28, 2.05), 0.03, BRIGHT, 8, STEEL)
        # Veranda: planks, posts, rails and a sand box.
        m.box((x, -1.36, 1.08), (end * half, 1.36, FLOOR), lin("8a735a"), WOOD)
        for y in (-1.3, -0.55, 0.55, 1.3):
            m.bar((end * (half - 0.05), y, FLOOR), (end * (half - 0.05), y, 2.15), 0.05, 0.05, frame, STEEL)
        for y in (-1.3, 1.3):
            m.bar((x, y, 2.15), (end * (half - 0.05), y, 2.15), 0.05, 0.04, frame, STEEL)
            m.bar((x, y, 1.65), (end * (half - 0.05), y, 1.65), 0.03, 0.03, frame, STEEL)
            m.bar((x + end * 0.06, y, FLOOR), (x + end * 0.06, y, top), 0.05, 0.05, frame, STEEL)
        m.bar((end * (half - 0.05), -1.3, 2.15), (end * (half - 0.05), 1.3, 2.15), 0.05, 0.05, frame, STEEL)
        for y in (-1.0, 1.0):
            m.box((end * (body + 0.15), y - 0.2, FLOOR), (end * (body + 0.6), y + 0.2, 1.55), color)
        steps(m, end * (half - 0.45), -1, BLACK)
        steps(m, end * (half - 0.45), 1, BLACK)
        # Lamps at the corners.
        for y in (-w - 0.02, w + 0.02):
            m.box((x - 0.09, y - 0.09, 2.4), (x + 0.09, y + 0.09, 2.62), BLACK, STEEL)
            m.cyl((x + end * 0.09, y, 2.51), (x + end * 0.1, y, 2.51), 0.06, lin("9a2a20"), 12, GLASS)
    m.face([(-body, w, FLOOR), (body, w, FLOOR), (body, -w, FLOOR), (-body, -w, FLOOR)], BLACK, STEEL)
    roof_arc(m, -half, half, w, top, 0.42, lin("8a867c"))
    m.cyl((1.0, 0.45, 3.65), (1.0, 0.45, 4.15), 0.09, BLACK, 10, STEEL)
    m.cyl((1.0, 0.45, 4.15), (1.0, 0.45, 4.22), 0.15, BLACK, 10, STEEL)
    words = [(s, -2.2, 1.6, "20T", 0.14) for s in ("side_a", "side_b")] + [(s, -2.2, 1.35, "B 954 067", 0.14) for s in ("side_a", "side_b")]
    weather(m, "van", 91, 0.9, FLOOR, chalk=[("side_a", 1.6, 1.6, 0.2)], words=words)
    export(m, "van")


def shunter():
    random.seed(101)
    m = Mesh()
    half = 3.2
    color = lin("ffffff")
    frame = lin("33302b")
    yellow = lin("c9a23c")
    red = lin("8e2f22")
    for x in (-2.0, -0.2, 1.6):
        wheelset(m, x, 24)
        # Spoked faces and balance weights outside the wheels, and the axle box.
        for s in (-1, 1):
            z = RAIL + WHEEL
            for k in range(8):
                a = k * math.pi / 4
                m.bar((x, s * (GAUGE + 0.09), z), (x + math.cos(a) * 0.38, s * (GAUGE + 0.075), z + math.sin(a) * 0.38), 0.06, 0.04, frame, STEEL)
            m.box((x - 0.12, s * 0.95 - 0.07, z - 0.13), (x + 0.12, s * 0.95 + 0.07, z + 0.13), frame, STEEL)
            m.cyl((x + 0.17, s * 1.02, z - 0.1), (x + 0.17, s * 1.07, z - 0.1), 0.06, BRIGHT, 10, STEEL)
    for s in (-1, 1):
        # The coupling rod and the main frame.
        m.bar((-1.83, s * 1.07, RAIL + WHEEL - 0.1), (1.77, s * 1.07, RAIL + WHEEL - 0.1), 0.04, 0.11, lin("9a9488"), STEEL)
        m.box((-half, s * 1.0 - 0.05, 0.72), (half, s * 1.0 + 0.05, 1.18), frame, STEEL)
        m.box((-half, s * 1.36, 1.18), (half, s * 0.95, 1.24), frame, STEEL)
        m.rivets((-3.0, s * 1.36, 1.21), (3.0, s * 1.36, 1.21), (0, s, 0), 0.3, frame, 0.1)
        for x in (-2.7, 0.6):
            m.box((x - 0.35, s * 1.05, 0.55), (x + 0.35, s * 1.34, 0.95), frame, STEEL)
    for end in (-1, 1):
        x = end * half
        m.box((x - end * 0.14, -1.38, 0.82), (x, 1.38, 1.3), red, PAINT)
        # Black and yellow slashes.
        for k in range(-7, 8):
            y0 = k * 0.36
            pts = [(x + end * 0.004, max(-1.38, min(1.38, y)), z) for y, z in ((y0, 0.82), (y0 + 0.18, 0.82), (y0 + 0.4, 1.3), (y0 + 0.22, 1.3))]
            m.out(pts, (0, 0, 1), yellow)
        for y in (-0.87, 0.87):
            m.cyl((x, y, 1.05), (x + end * 0.45, y, 1.05), 0.09, frame, 10, STEEL)
            m.cyl((x + end * 0.45, y, 1.05), (x + end * 0.52, y, 1.05), 0.19, frame, 16, STEEL)
        m.bar((x, 0, 1.0), (x + end * 0.28, 0, 1.0), 0.08, 0.11, frame, STEEL)
    # Engine casing with a rounded top, doors with louvres and the radiator at the front.
    x0, x1, hw = -3.0, 0.7, 0.86
    m.box((x0, -hw, 1.24), (x1, hw, 2.5), color, PAINT, "t")
    n = 8
    for i in range(n):
        t0, t1 = i / n * 2 - 1, (i + 1) / n * 2 - 1
        z0, z1 = 2.5 + 0.22 * (1 - t0 * t0) ** 0.6, 2.5 + 0.22 * (1 - t1 * t1) ** 0.6
        m.out([(x0, t0 * hw, z0), (x1, t0 * hw, z0), (x1, t1 * hw, z1), (x0, t1 * hw, z1)], (0, 0, 1), color, PAINT, True)
        for x in (x0, x1):
            m.out([(x, t0 * hw, 2.5), (x, t1 * hw, 2.5), (x, t1 * hw, z1), (x, t0 * hw, z0)], (0, 0, 2.5), color)
    for side in (-1, 1):
        y = side * hw
        for d in range(5):
            a = x0 + 0.12 + d * 0.72
            m.box((a, y, 1.34), (a + 0.64, y + side * 0.018, 2.42), color)
            for k in range(8):
                z = 1.95 + k * 0.052
                m.box((a + 0.09, y + side * 0.018, z), (a + 0.55, y + side * 0.034, z + 0.02), frame, PAINT)
            m.box((a + 0.56, y + side * 0.018, 1.75), (a + 0.6, y + side * 0.05, 1.83), BRIGHT, STEEL)
        # Hand rail along the running plate.
        for x in (-3.05, -2.0, -0.95, 0.1):
            m.bar((x, side * 1.3, 1.24), (x, side * 1.3, 2.2), 0.035, 0.035, yellow)
        m.bar((-3.05, side * 1.3, 2.2), (0.55, side * 1.3, 2.2), 0.035, 0.035, yellow)
    m.box((x0 - 0.04, -0.72, 1.3), (x0, 0.72, 2.45), frame, STEEL)
    for k in range(18):
        y = -0.66 + k * 0.078
        m.box((x0 - 0.06, y - 0.012, 1.36), (x0 - 0.04, y + 0.012, 2.38), lin("5a554c"), STEEL)
    m.cyl((-2.2, 0.35, 2.65), (-2.2, 0.35, 3.15), 0.11, frame, 12, STEEL)
    m.cyl((-0.9, -0.3, 2.7), (-0.9, -0.3, 2.85), 0.17, frame, 12, STEEL)
    for y in (-0.55, 0.55):
        m.cyl((x0 - 0.07, y, 2.58), (x0 - 0.02, y, 2.58), 0.09, lin("d8d2c0"), 14, GLASS)
    # Cab: walls up to the windows, pillars, windows all round and a curved roof.
    a, b, cw = 0.72, 2.95, 1.34
    for side in (-1, 1):
        y = side * cw
        m.box((a, y - side * 0.05, 1.24), (b, y, 2.35), color)
        m.box((a, y - side * 0.05, 3.15), (b, y, 3.42), color)
        for x, wide in ((a, 0.1), (1.62, 0.14), (b - 0.1, 0.1)):
            m.box((x, y - side * 0.05, 2.35), (x + wide, y, 3.15), color)
        for g0, g1 in ((a + 0.1, 1.62), (1.76, b - 0.1)):
            m.box((g0, y - side * 0.035, 2.35), (g1, y - side * 0.025, 3.15), lin("39464c"), GLASS)
            for z in (2.35, 3.13):
                m.box((g0, y - side * 0.03, z), (g1, y + side * 0.008, z + 0.035), BLACK, STEEL)
        m.bar((1.72, side * (cw + 0.05), 1.3), (1.72, side * (cw + 0.05), 2.9), 0.03, 0.03, yellow)
        m.box((a + 0.06, y, 1.3), (1.55, y + side * 0.012, 2.3), color)
        steps(m, 1.2, side, BLACK)
    for x in (a, b):
        way = 1 if x == a else -1
        m.box((x, -cw, 1.24), (x + way * 0.05, cw, 2.35), color)
        m.box((x, -cw, 3.15), (x + way * 0.05, cw, 3.42), color)
        for y in (-cw, -0.5, 0.4, cw - 0.1):
            m.box((x, y, 2.35), (x + way * 0.05, y + 0.1, 3.15), color)
        m.box((x + way * 0.025, -cw, 2.35), (x + way * 0.032, cw, 3.15), lin("39464c"), GLASS)
    m.box((a, -cw, 1.2), (b, cw, 1.26), frame, STEEL)
    roof_arc(m, a - 0.12, b + 0.12, cw, 3.42, 0.3, lin("55524a"), 0.06, False)
    words = [(s, 1.0, 1.75, "D 2178", 0.2) for s in ("side_a", "side_b")]
    weather(m, "shunter", 111, 0.55, 1.3, words=words)
    export(m, "shunter")


BUILD = {"boxcar": lambda: boxcar(False), "boxcar_open": lambda: boxcar(True), "hopper": hopper, "tank": tank,
         "flat": flat_wagon, "van": brake_van, "shunter": shunter}
for name, fn in BUILD.items():
    if not ONLY or name in ONLY:
        FAR = False
        fn()
        FAR = True
        fn()
