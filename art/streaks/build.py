# Models everything the killstreaks use: the helicopter, the jet and its canisters, the spotter plane, the
# mortar shell, the sentry, the little car, the supply crate and its parachute, the handset and the tablet.
# Paint, baked shade and dirt go into corner colours (alpha: how matte), so each thing is one draw call and
# needs no pictures of its own. Run from the repo root:
#   blender -b --factory-startup -t 2 -P art/streaks/build.py -- game/streaks/models [names...]
# Modelled with x to the right, y forward (the nose), z up, in metres.
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = os.path.abspath(ARGS[0])
ONLY = ARGS[1:]
random.seed(47)

# Linear colours, and how matte: 1 paint or cloth, 0.3 worn metal, under 0.1 gives its own light.
OLIVE = (0.050, 0.060, 0.034, 0.85)
OLIVE_DARK = (0.028, 0.034, 0.022, 0.9)
GREY = (0.150, 0.165, 0.175, 0.8)
GREY_DARK = (0.075, 0.083, 0.092, 0.8)
BLACK = (0.012, 0.012, 0.013, 0.9)
RUBBER = (0.009, 0.009, 0.009, 1.0)
METAL = (0.140, 0.132, 0.120, 0.3)
GUNMETAL = (0.030, 0.031, 0.033, 0.45)
BRASS = (0.52, 0.34, 0.10, 0.3)
RED = (0.35, 0.016, 0.010, 0.7)
YELLOW = (0.58, 0.36, 0.012, 0.8)
SAND = (0.30, 0.23, 0.12, 0.9)
WOOD = (0.19, 0.11, 0.045, 0.95)
CANVAS = (0.105, 0.098, 0.052, 1.0)
CANVAS_LIGHT = (0.165, 0.150, 0.085, 1.0)
SKIN = (0.36, 0.17, 0.10, 0.95)
PUTTY = (0.42, 0.33, 0.17, 0.95)
SCREEN = (0.055, 0.30, 0.13, 0.05)
SCREEN_DIM = (0.012, 0.075, 0.035, 0.05)
# Paler drab for the things that stand on the ground, so that they do not read as black in shade.
DRAB = (0.105, 0.122, 0.062, 0.9)
DRAB_DARK = (0.070, 0.082, 0.044, 0.9)
STEEL = (0.085, 0.087, 0.090, 0.45)


class Part:
    """One named mesh of a model, with its own origin (rotors and wheels turn about it)."""

    def __init__(self, name, origin=(0, 0, 0)):
        self.name, self.origin = name, Vector(origin)
        self.verts, self.colours, self.faces = [], [], []

    def add(self, points, faces, colour):
        base = len(self.verts)
        self.verts += [Vector(p) for p in points]
        self.colours += [colour] * len(points)
        self.faces += [[base + i for i in f] for f in faces]

    def take(self, bm, colour):
        bm.verts.index_update()
        self.add([v.co.copy() for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], colour)
        bm.free()


def box(part, centre, size, colour, bevel=0.0, turn=None, segments=1, cut=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bevel, min(size) * 0.45), segments=segments, affect="EDGES", profile=0.6)
    if cut > 0:
        subdivide(bm, cut)
    m = turn if turn else Matrix()
    bmesh.ops.transform(bm, matrix=Matrix.Translation(Vector(centre)) @ m.to_4x4(), verts=bm.verts)
    part.take(bm, colour)


def subdivide(bm, longest):
    for _ in range(4):
        edges = [e for e in bm.edges if e.calc_length() > longest]
        if not edges:
            break
        bmesh.ops.subdivide_edges(bm, edges=edges, cuts=1, use_grid_fill=True)


def rot(x=0, y=0, z=0):
    return Matrix.Rotation(math.radians(z), 4, "Z") @ Matrix.Rotation(math.radians(y), 4, "Y") @ Matrix.Rotation(math.radians(x), 4, "X")


def ring(centre, axis, radius, count, squash=1.0):
    axis = Vector(axis).normalized()
    a = axis.orthogonal().normalized()
    b = axis.cross(a)
    return [Vector(centre) + a * math.cos(i / count * math.tau) * radius + b * math.sin(i / count * math.tau) * radius * squash for i in range(count)]


def skin(part, rings, colour, caps=(True, True)):
    n = len(rings[0])
    points = [p for r in rings for p in r]
    faces = []
    for k in range(len(rings) - 1):
        for i in range(n):
            j = (i + 1) % n
            faces.append([k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i])
    if caps[0]:
        faces.append(list(range(n))[::-1])
    if caps[1]:
        faces.append([(len(rings) - 1) * n + i for i in range(n)])
    part.add(points, faces, colour)


def rod(part, a, b, radius, colour, sides=8, end=None, caps=(True, True)):
    a, b = Vector(a), Vector(b)
    axis = b - a
    skin(part, [ring(a, axis, radius, sides), ring(b, axis, radius if end is None else end, sides)], colour, caps)


def pipe(part, points, radius, colour, sides=6):
    points = [Vector(p) for p in points]
    rings = []
    last = None
    for i, p in enumerate(points):
        d = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        r = ring(p, d, radius, sides)
        if last:
            best = min(range(sides), key=lambda s: sum((r[(s + j) % sides] - last[j]).length for j in range(sides)))
            r = [r[(best + j) % sides] for j in range(sides)]
        rings.append(r)
        last = r
    skin(part, rings, colour)


def lathe(part, profile, colour, sides=20, centre=(0, 0, 0), axis=(0, 1, 0), caps=(True, True)):
    """profile: (distance along the axis, radius) pairs."""
    axis = Vector(axis).normalized()
    skin(part, [ring(Vector(centre) + axis * d, axis, max(r, 0.001), sides) for d, r in profile], colour, caps)


def section(y, half, low, high, round_=2.6, centre=0.0, sides=28):
    """A rounded cross-section of a hull: half width, floor, roof and how square it is."""
    mid = (low + high) * 0.5
    tall = (high - low) * 0.5
    out = []
    for i in range(sides):
        t = i / sides * math.tau
        c, s = math.cos(t), math.sin(t)
        x = math.copysign(abs(c) ** (2.0 / round_), c) * half
        z = math.copysign(abs(s) ** (2.0 / round_), s) * tall
        out.append(Vector((centre + x, y, mid + z)))
    return out


def smoothed(keys, steps):
    """Fill in between the key sections so that a hull has no flats."""
    out = []
    for i in range(len(keys) - 1):
        p0, p1, p2, p3 = keys[max(i - 1, 0)], keys[i], keys[i + 1], keys[min(i + 2, len(keys) - 1)]
        for s in range(steps):
            t = s / steps
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
                             for a, b, c, d in zip(p0, p1, p2, p3)))
    out.append(keys[-1])
    return out


def wing(part, root, tip, chord_root, chord_tip, thick, colour, spans=4):
    """A wing or blade from root to tip, leading edge forward (+y), with a rounded nose."""
    root, tip = Vector(root), Vector(tip)
    across = (tip - root).normalized()
    fore = Vector((0, 1, 0))
    up = across.cross(fore).normalized()
    if up.z < 0 or (abs(up.z) < 0.1 and up.x < 0):
        up = -up
    shape = [(0.5, 0.0), (0.42, 0.62), (0.18, 1.0), (-0.12, 0.78), (-0.5, 0.04), (-0.12, -0.42), (0.18, -0.55), (0.42, -0.4)]
    rings = []
    for k in range(spans + 1):
        t = k / spans
        at = root.lerp(tip, t)
        chord = chord_root + (chord_tip - chord_root) * t
        rings.append([at + fore * (u * chord) + up * (v * thick * 0.5 * (chord / chord_root)) for u, v in shape])
    skin(part, rings, colour)


def finish(name, parts, dirt=1.0, shade=1.0, rays=20, ground=None):
    """Bake shade and dirt into the corners and write the .glb."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    all_points, all_faces = [], []
    for part in parts:
        if part.name in ("rotor", "tail_rotor", "far"):
            continue
        base = len(all_points)
        all_points += part.verts
        all_faces += [[base + i for i in f] for f in part.faces]
    tree = BVHTree.FromPolygons(all_points, all_faces)
    low = min(p.z for p in all_points)
    total = 0
    for part in parts:
        me = bpy.data.meshes.new(part.name)
        me.from_pydata([tuple(v - part.origin) for v in part.verts], [], part.faces)
        me.update()
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        for f in bm.faces:
            f.smooth = True
        for e in bm.edges:
            e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0.0) < math.radians(38)
        bm.to_mesh(me)
        bm.free()
        normals = [Vector(n.vector) for n in me.vertex_normals]
        colours = []
        for i, v in enumerate(part.verts):
            r, g, b, a = part.colours[i]
            n = normals[i]
            if a > 0.1:
                if part.name not in ("rotor", "tail_rotor"):
                    hit = 0.0
                    for _ in range(rays):
                        d = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized()
                        if d.dot(n) < 0:
                            d = -d
                        found = tree.ray_cast(v + n * 0.004 + d * 0.002, d, 0.9)
                        if found[0] is not None:
                            hit += 1.0 - found[3] / 0.9 * 0.5
                    k = 1.0 - min(hit / rays, 1.0) * 0.72 * shade
                    r, g, b = r * k, g * k, b * k
                # Sky from above, grime below and in streaks.
                lift = 0.86 + 0.16 * max(n.z, -0.4)
                mud = max(0.0, noise.noise(v * 1.7)) * 0.5 + max(0.0, -n.z) * 0.35
                streak = max(0.0, noise.noise(Vector((v.x * 5.0, v.y * 5.0, v.z * 0.7)))) * (1.0 - abs(n.z))
                mix = min((mud + streak * 0.6) * dirt, 0.75)
                r = (r * (1 - mix) + 0.055 * mix * r / max(r, 0.02)) * lift
                g = (g * (1 - mix) + 0.044 * mix * g / max(g, 0.02)) * lift
                b = (b * (1 - mix) + 0.030 * mix * b / max(b, 0.02)) * lift
            colours.append((r, g, b, a))
        layer = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        for i, c in enumerate(colours):
            layer.data[i].color = c
        me.color_attributes.active_color = layer
        o = bpy.data.objects.new(part.name, me)
        o.location = part.origin
        bpy.context.collection.objects.link(o)
        me.calc_loop_triangles()
        total += len(me.loop_triangles)
        if part.name == "far":
            m = o.modifiers.new("less", "DECIMATE")
            m.ratio = min(1.0, 2500.0 / max(len(me.loop_triangles), 1))
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_vertex_color="ACTIVE",
                              export_active_vertex_color_when_no_material=True, export_all_vertex_colors=True,
                              export_materials="NONE", export_normals=True, export_texcoords=False, export_yup=True)
    print("MODEL", name, "triangles", total)


# ------------------------------------------------------------------ the helicopter

def helicopter():
    body = Part("body")
    glass = Part("glass")
    # Hull sections: y, half width, floor, roof, squareness.
    keys = [(4.35, 0.10, 0.92, 1.18, 2.0), (4.05, 0.52, 0.66, 1.46, 2.2), (3.35, 0.95, 0.46, 1.90, 2.3),
            (2.45, 1.17, 0.36, 2.30, 2.7), (1.45, 1.24, 0.32, 2.46, 3.4), (0.20, 1.26, 0.32, 2.50, 4.0),
            (-1.10, 1.24, 0.34, 2.50, 3.6), (-2.00, 0.92, 0.66, 2.44, 2.8), (-2.90, 0.46, 1.16, 2.20, 2.3),
            (-4.60, 0.32, 1.36, 2.06, 2.0), (-6.60, 0.22, 1.56, 2.04, 2.0), (-8.30, 0.13, 1.72, 2.02, 2.0)]
    hull = smoothed(keys, 3)
    sides = 36
    rings = [section(y, w, lo, hi, p, sides=sides) for y, w, lo, hi, p in hull]
    points = [p for r in rings for p in r]
    solid, glazed = [], []
    for k in range(len(rings) - 1):
        for i in range(sides):
            j = (i + 1) % sides
            face = [k * sides + i, k * sides + j, (k + 1) * sides + j, (k + 1) * sides + i]
            mid = sum((points[v] for v in face), Vector()) / 4.0
            # The sliding doors stand open: a hole in each side of the cabin.
            if -0.95 < mid.y < 0.95 and abs(mid.x) > 0.8 and 0.55 < mid.z < 2.12:
                continue
            front = 1.55 < mid.y < 4.02 and mid.z > (1.30 if mid.y > 2.6 else 1.55) and mid.z < 2.30
            post = abs(mid.x) < 0.07 or abs(abs(mid.x) - 0.82) < 0.08 or abs(mid.y - 2.45) < 0.09
            (glazed if front and not post else solid).append(face)
    solid.append(list(range(sides))[::-1])
    solid.append([(len(rings) - 1) * sides + i for i in range(sides)])
    body.add(points, solid, OLIVE)
    glass.add(points, glazed, BLACK)
    # Inside: floor, bulkheads, the two pilots' seats and their helmets behind the glass.
    box(body, (0, 0.1, 0.52), (2.2, 2.6, 0.06), GUNMETAL, cut=0.4)
    box(body, (0, -1.12, 1.35), (2.2, 0.06, 1.66), OLIVE_DARK, cut=0.35)
    box(body, (0, 1.14, 0.95), (2.1, 0.06, 0.86), OLIVE_DARK, cut=0.35)
    box(body, (0, 0.1, 2.20), (2.1, 2.4, 0.05), OLIVE_DARK, cut=0.4)
    for x in (-0.55, 0.55):
        box(body, (x, 1.72, 1.15), (0.55, 0.12, 0.95), CANVAS, 0.05)
        box(body, (x, 1.94, 0.82), (0.55, 0.5, 0.12), CANVAS, 0.04)
        box(body, (x, 2.0, 1.22), (0.46, 0.28, 0.62), OLIVE_DARK, 0.10, segments=2)
        lathe(body, [(-0.13, 0.05), (-0.09, 0.125), (0.02, 0.15), (0.11, 0.11), (0.14, 0.03)], GREY_DARK, 12, (x, 2.02, 1.72), (0, 0, 1))
        box(body, (x, 2.15, 1.72), (0.2, 0.05, 0.08), BLACK, 0.02)
    box(body, (0, 2.75, 1.12), (1.5, 0.35, 0.34), BLACK, 0.08)
    for x in (-0.55, 0.0, 0.55):
        box(body, (x, -0.95, 1.0), (0.5, 0.28, 0.08), CANVAS, 0.02)
        box(body, (x, -1.06, 1.45), (0.5, 0.06, 0.7), CANVAS, 0.02)
    # Door rails, and each door slid back along the hull.
    for side in (-1, 1):
        for z in (0.50, 2.17):
            rod(body, (side * 1.27, -2.05, z), (side * 1.27, 1.02, z), 0.028, METAL, 6)
        box(body, (side * 1.30, -1.62, 1.34), (0.05, 1.28, 1.56), OLIVE, 0.02, cut=0.3)
        box(glass, (side * 1.335, -1.62, 1.70), (0.015, 0.82, 0.50), BLACK, 0.004)
        rod(body, (side * 1.33, -1.08, 1.2), (side * 1.33, -1.08, 1.5), 0.02, METAL, 6)
    # Engines and gearbox on the roof, intakes, exhaust.
    cowl = smoothed([(1.25, 0.30, 2.40, 2.66, 3.0), (0.65, 0.62, 2.40, 3.02, 3.2), (-0.9, 0.66, 2.40, 3.10, 3.2), (-1.9, 0.50, 2.35, 2.98, 2.6), (-2.75, 0.24, 2.10, 2.60, 2.2)], 3)
    skin(body, [section(y, w, lo, hi, p, sides=20) for y, w, lo, hi, p in cowl], OLIVE)
    for side in (-1, 1):
        lathe(body, [(0.0, 0.17), (0.08, 0.21), (0.42, 0.19)], OLIVE_DARK, 14, (side * 0.56, 0.55, 2.78), (0, 1, 0))
        lathe(body, [(0.0, 0.135), (0.02, 0.135)], BLACK, 14, (side * 0.56, 0.975, 2.78), (0, 1, 0))
        for k in range(5):
            box(body, (side * 0.665, -0.75 - k * 0.14, 2.76), (0.02, 0.05, 0.36), BLACK, 0.004, rot(x=-18))
    lathe(body, [(0.0, 0.22), (0.35, 0.25), (0.55, 0.27)], GUNMETAL, 16, (0, -2.45, 2.72), (0, -1, 0.22), (True, False))
    lathe(body, [(0.50, 0.21), (0.56, 0.21)], BLACK, 16, (0, -2.45, 2.72), (0, -1, 0.22))
    # Mast and hub.
    rod(body, (0, -0.1, 3.0), (0, -0.1, 3.68), 0.085, METAL, 12)
    lathe(body, [(0.0, 0.2), (0.08, 0.22), (0.16, 0.12)], GUNMETAL, 14, (0, -0.1, 3.08), (0, 0, 1))
    for side in (-1, 1):
        rod(body, (side * 0.28, -0.1, 3.05), (side * 0.11, -0.1, 3.55), 0.022, METAL, 6)
    # Tail: fin, stabilisers, bumper, gearbox.
    fin = [(-7.55, 1.9), (-8.15, 3.55), (-8.75, 3.55), (-8.55, 1.9)]
    skin(body, [[Vector((x, y, z)) for y, z in fin] for x in (-0.05, 0.05)], OLIVE)
    box(body, (0, -8.45, 3.56), (0.12, 0.6, 0.05), RED, 0.02)
    for side in (-1, 1):
        wing(body, (side * 0.2, -6.1, 1.82), (side * 1.45, -6.25, 1.80), 0.72, 0.5, 0.09, OLIVE, 3)
    pipe(body, [(0, -7.6, 1.8), (0, -8.1, 1.25), (0, -8.55, 1.2)], 0.028, METAL)
    lathe(body, [(0.0, 0.11), (0.2, 0.09)], GUNMETAL, 10, (-0.05, -8.42, 2.75), (-1, 0, 0))
    # Skids and their struts.
    for side in (-1, 1):
        pipe(body, [(side * 1.30, 2.95, 0.30), (side * 1.32, 2.55, 0.02), (side * 1.32, -1.75, 0.0)], 0.055, GUNMETAL, 10)
        for y in (1.45, -0.85):
            pipe(body, [(side * 1.32, y, 0.02), (side * 1.18, y, 0.30), (side * 0.75, y, 0.46), (0, y, 0.46)], 0.05, GUNMETAL, 8)
        box(body, (side * 1.28, 0.25, 0.30), (0.18, 1.1, 0.03), METAL, 0.008)
    # Aerials, pitot, wire cutter, search light.
    for y, z, lean in ((-3.9, 2.08, 12), (-5.7, 2.03, 16), (-1.75, 3.05, 8)):
        box(body, (0, y, z + 0.17), (0.02, 0.09, 0.36), BLACK, 0.006, rot(x=-lean))
    rod(body, (0.22, 4.18, 1.3), (0.22, 4.7, 1.3), 0.012, METAL, 6)
    box(body, (0, 2.45, 2.42), (0.03, 0.34, 0.26), BLACK, 0.008, rot(x=28))
    lathe(body, [(0.0, 0.11), (0.09, 0.12), (0.11, 0.09)], GUNMETAL, 12, (-0.3, 3.0, 0.42), (0, 0, -1))
    # Stencils and a pale band round the boom.
    skin(body, [section(y, 0.305 - (y + 4.6) * -0.052 + 0.006, 1.37 + (-4.6 - y) * 0.10 - 0.006, 2.066 + 0.004, 2.0, sides=36) for y in (-4.72, -5.02)], GREY, (False, False))
    for side in (-1, 1):
        for i in range(5):
            box(body, (side * 0.335, -3.4 - i * 0.13, 1.72), (0.008, 0.08, 0.14), GREY, 0.002)
        box(body, (side * 1.265, 1.35, 1.0), (0.008, 0.30, 0.10), YELLOW, 0.002)
    # The door gunner, on the right, and his gun on its post.
    g = Vector((0.82, 0.22, 0.0))
    rod(body, g + Vector((0, -0.06, 0.55)), g + Vector((0.08, -0.04, 1.02)), 0.12, OLIVE_DARK, 10, 0.10)
    for s in (-0.14, 0.14):
        pipe(body, [g + Vector((0.05, s, 1.0)), g + Vector((0.45, s, 0.98)), g + Vector((0.52, s, 0.56))], 0.085, OLIVE_DARK, 8)
        box(body, g + Vector((0.57, s, 0.52)), (0.26, 0.13, 0.11), BLACK, 0.045, segments=2)
    lathe(body, [(0.0, 0.17), (0.16, 0.22), (0.42, 0.24), (0.55, 0.14)], CANVAS, 12, g + Vector((0.06, -0.04, 1.0)), (0.12, 0, 1))
    box(body, g + Vector((0.14, -0.04, 1.28)), (0.34, 0.40, 0.34), OLIVE_DARK, 0.12, segments=2)
    lathe(body, [(-0.14, 0.06), (-0.1, 0.14), (0.02, 0.165), (0.12, 0.12), (0.16, 0.03)], GREY_DARK, 14, g + Vector((0.16, -0.04, 1.74)), (0, 0, 1))
    box(body, g + Vector((0.29, -0.04, 1.73)), (0.05, 0.22, 0.09), BLACK, 0.025, segments=2)
    box(body, g + Vector((0.27, -0.04, 1.63)), (0.07, 0.10, 0.09), SKIN, 0.035, segments=2)
    for s in (-0.24, 0.16):
        pipe(body, [g + Vector((0.14, s, 1.42)), g + Vector((0.30, s * 1.05, 1.12)), g + Vector((0.56, -0.02 + s * 0.2, 1.17))], 0.062, OLIVE_DARK, 8)
        box(body, g + Vector((0.60, -0.02 + s * 0.2, 1.17)), (0.11, 0.08, 0.08), BLACK, 0.03, segments=2)
    rod(body, (1.42, 0.22, 0.52), (1.42, 0.22, 1.12), 0.035, GUNMETAL, 8)
    gun = Part("door_gun", (1.42, 0.22, 1.18))
    box(gun, (1.56, 0.22, 1.18), (0.48, 0.13, 0.16), GUNMETAL, 0.02)
    rod(gun, (1.78, 0.22, 1.19), (2.55, 0.22, 1.19), 0.028, GUNMETAL, 10)
    rod(gun, (1.80, 0.22, 1.19), (2.20, 0.22, 1.19), 0.045, BLACK, 10)
    lathe(gun, [(0.0, 0.035), (0.07, 0.04)], BLACK, 10, (2.52, 0.22, 1.19), (1, 0, 0))
    box(gun, (1.54, 0.38, 1.13), (0.24, 0.16, 0.18), OLIVE_DARK, 0.02)
    for i in range(7):
        rod(gun, (1.45 + i * 0.022, 0.30, 1.23 - i * 0.002), (1.45 + i * 0.022, 0.24, 1.25), 0.008, BRASS, 6)
    for s in (-0.05, 0.05):
        rod(gun, (1.32, 0.22 + s, 1.18), (1.20, 0.22 + s, 1.12), 0.018, BLACK, 6)
    # Main rotor: two long blades, grips, and the stabiliser bar.
    rotor = Part("rotor", (0, -0.1, 3.70))
    for side in (-1, 1):
        wing(rotor, (side * 0.75, -0.1, 3.70), (side * 6.7, -0.1, 3.76), 0.50, 0.50, 0.07, GREY_DARK, 8)
        wing(rotor, (side * 6.7, -0.1, 3.76), (side * 7.05, -0.1, 3.763), 0.50, 0.44, 0.07, YELLOW, 1)
        box(rotor, (side * 0.45, -0.1, 3.70), (0.6, 0.18, 0.09), GUNMETAL, 0.02)
        rod(rotor, (0, -0.1, 3.62), (0, -0.1 + side * 1.25, 3.62), 0.022, METAL, 6)
        box(rotor, (0, -0.1 + side * 1.3, 3.62), (0.12, 0.18, 0.1), GUNMETAL, 0.04, segments=2)
    lathe(rotor, [(-0.12, 0.14), (0.04, 0.17), (0.12, 0.06)], GUNMETAL, 14, (0, -0.1, 3.72), (0, 0, 1))
    tail = Part("tail_rotor", (-0.30, -8.42, 2.75))
    for side in (-1, 1):
        box(tail, (-0.30, -8.42, 2.75 + side * 0.66), (0.035, 0.21, 1.02), GREY_DARK, 0.012)
        box(tail, (-0.30, -8.42, 2.75 + side * 1.24), (0.037, 0.212, 0.16), YELLOW, 0.01)
    lathe(tail, [(-0.06, 0.09), (0.08, 0.08)], GUNMETAL, 10, (-0.3, -8.42, 2.75), (-1, 0, 0))
    lamp = Part("lamp", (0, -8.45, 3.62))
    lathe(lamp, [(0.0, 0.05), (0.05, 0.045), (0.08, 0.015)], (0.8, 0.05, 0.02, 0.05), 10, (0, -8.45, 3.58), (0, 0, 1))
    far = Part("far")
    far.verts, far.colours, far.faces = list(body.verts), list(body.colours), [list(f) for f in body.faces]
    finish("heli", [body, glass, gun, rotor, tail, lamp, far], dirt=0.8, shade=0.9, rays=14)


# ------------------------------------------------------------------ the jet and what it drops

def canister_shape(part, centre, scale=1.0, colour=METAL):
    c = Vector(centre)
    lathe(part, [(-1.3 * scale, 0.02), (-1.15 * scale, 0.13 * scale), (-0.7 * scale, 0.24 * scale), (0.0, 0.29 * scale),
                 (0.7 * scale, 0.27 * scale), (1.1 * scale, 0.19 * scale), (1.32 * scale, 0.02)], colour, 18, c, (0, 1, 0))
    for y in (-0.45, 0.45):
        lathe(part, [(y * scale - 0.04, 0.3 * scale), (y * scale + 0.04, 0.3 * scale)], GREY_DARK, 18, c, (0, 1, 0), (False, False))
    for a in range(4):
        turn = rot(y=45 + a * 90)
        box(part, c + turn @ Vector((0, -1.05 * scale, 0.19 * scale)), (0.015, 0.34 * scale, 0.22 * scale), GREY_DARK, 0.004, turn)


def jet():
    body = Part("body")
    glass = Part("glass")
    keys = [(8.4, 0.02, -0.02, 0.04, 2.0), (7.8, 0.22, -0.22, 0.22, 2.0), (6.4, 0.55, -0.55, 0.55, 2.2), (4.6, 0.82, -0.72, 0.80, 2.6),
            (2.0, 1.12, -0.80, 0.86, 3.4), (-1.0, 1.18, -0.76, 0.84, 3.6), (-4.0, 0.92, -0.62, 0.76, 3.0), (-6.4, 0.62, -0.46, 0.66, 2.4), (-7.6, 0.50, -0.38, 0.54, 2.0)]
    hull = smoothed(keys, 3)
    skin(body, [section(y, w, lo, hi, p, sides=26) for y, w, lo, hi, p in hull], GREY, (True, False))
    lathe(body, [(0.0, 0.46), (0.35, 0.40)], GUNMETAL, 18, (0, -7.55, 0.08), (0, -1, 0), (False, False))
    lathe(body, [(0.10, 0.36), (0.14, 0.36)], BLACK, 18, (0, -7.55, 0.08), (0, -1, 0))
    canopy = smoothed([(5.6, 0.04, 0.60, 0.66, 2.0), (4.9, 0.40, 0.55, 1.20, 2.0), (3.9, 0.50, 0.55, 1.42, 2.0), (2.7, 0.40, 0.60, 1.25, 2.0), (1.6, 0.10, 0.70, 0.92, 2.0)], 3)
    skin(glass, [section(y, w, lo, hi, p, sides=18) for y, w, lo, hi, p in canopy], BLACK)
    for y in (4.75, 2.9):
        box(body, (0, y, 1.20), (0.86, 0.09, 0.09), GREY_DARK, 0.03)
    spine = smoothed([(2.0, 0.30, 0.6, 1.0, 2.2), (-1.0, 0.34, 0.6, 1.08, 2.2), (-4.0, 0.16, 0.6, 0.9, 2.0)], 3)
    skin(body, [section(y, w, lo, hi, p, sides=14) for y, w, lo, hi, p in spine], GREY_DARK)
    for side in (-1, 1):
        # Intake, wing, its pylons and tip rail, tail plane.
        lathe(body, [(0.0, 0.44), (0.9, 0.52), (3.2, 0.40)], GREY_DARK, 16, (side * 1.08, 2.9, 0.02), (0, -1, 0), (False, True))
        lathe(body, [(0.06, 0.37), (0.10, 0.37)], BLACK, 16, (side * 1.08, 2.9, 0.02), (0, -1, 0))
        wing(body, (side * 1.0, 0.2, -0.05), (side * 6.3, -2.6, 0.12), 3.6, 1.25, 0.24, GREY, 6)
        wing(body, (side * 0.6, -6.0, 0.14), (side * 3.0, -7.5, 0.20), 1.7, 0.7, 0.12, GREY, 3)
        for x, y in ((2.3, -0.9), (3.9, -1.7)):
            box(body, (side * x, y, -0.20), (0.09, 1.1, 0.26), GREY_DARK, 0.02)
        canister_shape(body, (side * 3.9, -1.7, -0.52), 0.8, GREY_DARK)
        rod(body, (side * 6.33, -3.5, 0.12), (side * 6.33, -1.7, 0.12), 0.075, GREY_DARK, 8)
        box(body, (side * 3.6, -1.55, 0.16), (1.1, 0.34, 0.012), GREY_DARK, 0.004, rot(z=side * 27))
    fin = [(-4.4, 0.6), (-6.9, 2.95), (-7.9, 2.95), (-7.35, 0.55)]
    skin(body, [[Vector((x, y, z)) for y, z in fin] for x in (-0.07, 0.07)], GREY)
    box(body, (0, -7.45, 2.98), (0.16, 0.9, 0.09), GREY_DARK, 0.03)
    rod(body, (0, 8.3, 0.01), (0, 9.3, 0.01), 0.018, METAL, 6)
    finish("jet", [body, glass], dirt=0.55, shade=0.8, rays=12)


def canister():
    body = Part("body")
    canister_shape(body, (0, 0, 0), 1.0, METAL)
    finish("canister", [body], dirt=0.9, rays=12)


def shell():
    body = Part("body")
    lathe(body, [(-0.02, 0.03), (0.06, 0.035), (0.14, 0.072), (0.26, 0.078), (0.38, 0.055), (0.44, 0.022), (0.47, 0.018)], OLIVE_DARK, 16, (0, -0.1, 0), (0, 1, 0))
    lathe(body, [(-0.2, 0.022), (-0.02, 0.022)], METAL, 10, (0, -0.1, 0), (0, 1, 0))
    for a in range(6):
        turn = rot(y=a * 60)
        box(body, turn @ Vector((0, -0.26, 0.052)), (0.006, 0.09, 0.062), METAL, 0.001, turn)
    lathe(body, [(0.20, 0.0795), (0.23, 0.0795)], YELLOW, 16, (0, -0.1, 0), (0, 1, 0), (False, False))
    finish("shell", [body], dirt=0.6, rays=10)


def drone():
    body = Part("body")
    hull = smoothed([(1.6, 0.05, -0.05, 0.05, 2.0), (1.2, 0.24, -0.22, 0.22, 2.2), (0.3, 0.30, -0.26, 0.30, 2.4), (-0.8, 0.20, -0.14, 0.22, 2.2), (-2.0, 0.06, 0.0, 0.10, 2.0)], 3)
    skin(body, [section(y, w, lo, hi, p, sides=14) for y, w, lo, hi, p in hull], GREY)
    for side in (-1, 1):
        wing(body, (side * 0.2, 0.15, 0.2), (side * 3.3, -0.05, 0.34), 0.72, 0.38, 0.09, GREY, 4)
        wing(body, (side * 0.05, -1.75, 0.1), (side * 0.85, -2.05, 0.62), 0.44, 0.24, 0.05, GREY_DARK, 2)
        rod(body, (side * 0.18, 0.4, -0.2), (side * 0.42, 0.35, -0.62), 0.02, METAL, 6)
        lathe(body, [(-0.03, 0.09), (0.03, 0.09)], RUBBER, 10, (side * 0.42, 0.35, -0.64), (1, 0, 0))
    lathe(body, [(-0.15, 0.05), (-0.08, 0.15), (0.08, 0.15), (0.15, 0.05)], BLACK, 14, (0, 0.95, -0.3), (0, 0, 1))
    prop = Part("prop", (0, -2.05, 0.05))
    for a in (0, 180):
        turn = rot(y=a)
        box(prop, Vector((0, -2.08, 0.05)) + turn @ Vector((0, 0, 0.34)), (0.09, 0.015, 0.6), BLACK, 0.004, turn)
    finish("drone", [body, prop], dirt=0.5, rays=10)


# ------------------------------------------------------------------ the sentry

def sentry():
    base = Part("base")
    for a in (90, 210, 330):
        d = Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0))
        pipe(base, [Vector((0, 0, 0.52)), d * 0.24 + Vector((0, 0, 0.34)), d * 0.47 + Vector((0, 0, 0.03))], 0.024, DRAB_DARK, 10)
        rod(base, Vector((0, 0, 0.30)), d * 0.27 + Vector((0, 0, 0.31)), 0.009, METAL, 6)
        lathe(base, [(0.0, 0.062), (0.018, 0.055), (0.035, 0.02)], STEEL, 12, d * 0.475, (0, 0, 1))
        rod(base, d * 0.21 + Vector((0, 0, 0.36)), d * 0.29 + Vector((0, 0, 0.29)), 0.034, BLACK, 10)
    lathe(base, [(0.46, 0.055), (0.50, 0.075), (0.56, 0.072), (0.60, 0.05)], STEEL, 16, (0, 0, 0), (0, 0, 1))
    rod(base, (0, 0, 0.22), (0, 0, 0.5), 0.02, METAL, 8)
    head = Part("head", (0, 0, 0.62))
    lathe(head, [(0.585, 0.07), (0.63, 0.085), (0.66, 0.05)], STEEL, 16, (0, 0, 0), (0, 0, 1))
    for x in (-0.11, 0.11):
        box(head, (x, 0, 0.72), (0.025, 0.14, 0.18), DRAB, 0.008)
        lathe(head, [(-0.022, 0.03), (0.022, 0.03)], METAL, 12, (x * 1.18, 0, 0.77), (1, 0, 0))
    box(head, (0, 0, 0.645), (0.24, 0.12, 0.03), DRAB, 0.008)
    gun = Part("gun", (0, 0, 0.78))
    box(gun, (0, 0.02, 0.78), (0.15, 0.44, 0.14), STEEL, 0.018, segments=2)
    box(gun, (0, 0.0, 0.858), (0.11, 0.30, 0.025), DRAB_DARK, 0.006)
    rod(gun, (0, 0.23, 0.79), (0, 0.78, 0.79), 0.021, STEEL, 14)
    rod(gun, (0, 0.24, 0.79), (0, 0.52, 0.79), 0.040, BLACK, 16)
    for i in range(6):
        lathe(gun, [(0.0, 0.043), (0.012, 0.043)], STEEL, 16, (0, 0.27 + i * 0.042, 0.79), (0, 1, 0), (False, False))
    lathe(gun, [(0.0, 0.028), (0.02, 0.031), (0.07, 0.03)], BLACK, 12, (0, 0.76, 0.79), (0, 1, 0))
    rod(gun, (0, 0.23, 0.75), (0, 0.55, 0.75), 0.011, METAL, 8)
    box(gun, (0, -0.23, 0.78), (0.12, 0.08, 0.11), BLACK, 0.02)
    # Ammunition box, belt, sight head with its lens, cable.
    box(gun, (-0.19, 0.0, 0.70), (0.17, 0.26, 0.19), DRAB, 0.016, segments=2)
    box(gun, (-0.19, 0.0, 0.80), (0.175, 0.265, 0.022), DRAB_DARK, 0.006)
    for i in range(8):
        t = i / 7.0
        at = Vector((-0.155 + t * 0.09, 0.05, 0.81 + math.sin(t * math.pi) * 0.04))
        rod(gun, at + Vector((0, -0.045, 0)), at + Vector((0, 0.03, 0)), 0.0085, BRASS, 8, 0.004)
    box(gun, (0.14, 0.02, 0.87), (0.10, 0.17, 0.10), DRAB, 0.02, segments=2)
    lathe(gun, [(0.0, 0.036), (0.035, 0.034)], BLACK, 14, (0.14, 0.105, 0.875), (0, 1, 0))
    lathe(gun, [(0.0, 0.024), (0.004, 0.022)], (0.02, 0.05, 0.09, 0.3), 14, (0.14, 0.141, 0.875), (0, 1, 0))
    pipe(gun, [(0.15, -0.07, 0.87), (0.17, -0.18, 0.80), (0.08, -0.22, 0.70), (0.02, -0.10, 0.68)], 0.010, RUBBER, 8)
    lamp = Part("lamp", (0.14, 0.02, 0.935))
    lathe(lamp, [(0.0, 0.012), (0.012, 0.010), (0.018, 0.003)], (0.8, 0.05, 0.02, 0.05), 10, (0.14, -0.02, 0.92), (0, 0, 1))
    finish("sentry", [base, head, gun, lamp], dirt=0.9, rays=18)


# ------------------------------------------------------------------ the little car

def buggy():
    body = Part("body")
    box(body, (0, 0.0, 0.11), (0.26, 0.54, 0.035), GUNMETAL, 0.01)
    box(body, (0, 0.02, 0.165), (0.22, 0.36, 0.075), OLIVE, 0.022, segments=2)
    box(body, (0, 0.27, 0.13), (0.30, 0.04, 0.035), BLACK, 0.012)
    box(body, (0, -0.27, 0.13), (0.28, 0.04, 0.035), BLACK, 0.012)
    for x in (-0.11, 0.11):
        pipe(body, [(x, -0.19, 0.20), (x, -0.15, 0.30), (x, 0.08, 0.30), (x, 0.17, 0.20)], 0.009, METAL, 8)
    # Blocks of putty taped on, a detonator and its wires.
    for i in range(3):
        box(body, (0, -0.10 + i * 0.078, 0.232), (0.17, 0.068, 0.05), PUTTY, 0.012, segments=2)
    for y in (-0.085, 0.04):
        box(body, (0, y, 0.234), (0.19, 0.032, 0.062), RUBBER, 0.008)
    box(body, (0.0, -0.17, 0.225), (0.08, 0.05, 0.04), BLACK, 0.008)
    for x, c in ((-0.02, RED), (0.0, YELLOW), (0.02, BLACK)):
        pipe(body, [(x, -0.17, 0.247), (x * 2.4, -0.12, 0.29), (x * 1.4, -0.03, 0.27), (x, 0.04, 0.262)], 0.0042, c, 6)
    # Camera on a short mast, and the whip aerial.
    box(body, (0, 0.215, 0.235), (0.085, 0.065, 0.06), BLACK, 0.012)
    lathe(body, [(0.0, 0.026), (0.022, 0.024)], GUNMETAL, 14, (0, 0.247, 0.238), (0, 1, 0))
    lathe(body, [(0.0, 0.017), (0.003, 0.016)], (0.02, 0.05, 0.09, 0.3), 14, (0, 0.270, 0.238), (0, 1, 0))
    rod(body, (0, 0.205, 0.17), (0, 0.205, 0.21), 0.012, METAL, 8)
    pipe(body, [(-0.09, -0.24, 0.13), (-0.095, -0.26, 0.36), (-0.10, -0.31, 0.55), (-0.10, -0.39, 0.70)], 0.0042, BLACK, 6)
    lathe(body, [(-0.012, 0.01), (0.012, 0.01)], RED, 8, (-0.10, -0.39, 0.70), (0, -0.4, 1))
    parts = [body]
    for name, x, y in (("wheel_fl", -0.18, 0.19), ("wheel_fr", 0.18, 0.19), ("wheel_bl", -0.19, -0.19), ("wheel_br", 0.19, -0.19)):
        wheel = Part(name, (x, y, 0.095))
        s = 1 if x > 0 else -1
        lathe(wheel, [(-0.045, 0.07), (-0.035, 0.092), (-0.012, 0.095), (0.012, 0.095), (0.035, 0.092), (0.045, 0.07)], RUBBER, 22, (x, y, 0.095), (1, 0, 0), (False, False))
        lathe(wheel, [(-0.035, 0.058), (-0.030, 0.07), (0.030, 0.07), (0.035, 0.058)], GREY, 16, (x, y, 0.095), (1, 0, 0))
        lathe(wheel, [(0.0, 0.018), (0.022, 0.012)], METAL, 8, (x + s * 0.03, y, 0.095), (s, 0, 0))
        for i in range(14):
            turn = rot(x=i * 360 / 14)
            box(wheel, Vector((x, y, 0.095)) + turn @ Vector((0, 0, 0.095)), (0.075, 0.016, 0.012), RUBBER, 0.003, turn)
        rod(body, (x * 0.55, y, 0.115), (x * 0.8, y, 0.098), 0.014, METAL, 8)
        rod(body, (x * 0.45, y * 0.82, 0.19), (x * 0.74, y, 0.11), 0.016, YELLOW, 8)
        parts.append(wheel)
    finish("buggy", parts, dirt=1.0, rays=18)


# ------------------------------------------------------------------ the crate and its parachute

def crate():
    body = Part("body")
    w, d, h = 1.15, 0.78, 0.66
    box(body, (0, 0, h / 2), (w - 0.05, d - 0.05, h - 0.05), DRAB_DARK, 0.008, cut=0.18)
    # Planks on every face, with gaps.
    for k in range(5):
        x = -w / 2 + 0.115 + k * 0.23
        box(body, (x, 0, h), (0.212, d, 0.028), DRAB, 0.008, cut=0.2)
        for y in (-d / 2, d / 2):
            box(body, (x, y, h / 2), (0.212, 0.028, h - 0.02), DRAB, 0.008, cut=0.2)
    for k in range(3):
        z = 0.11 + k * 0.22
        for x in (-w / 2, w / 2):
            box(body, (x, 0, z), (0.028, d, 0.205), DRAB, 0.008, cut=0.2)
    # Battens, steel corners, straps, rope handles, stencils.
    for x in (-w / 2 + 0.07, w / 2 - 0.07):
        for y in (-d / 2 - 0.02, d / 2 + 0.02):
            box(body, (x, y, h / 2), (0.09, 0.025, h + 0.03), DRAB_DARK, 0.006, cut=0.2)
    for x in (-0.3, 0.3):
        box(body, (x, 0, h + 0.022), (0.065, d + 0.05, 0.012), CANVAS, 0.003, cut=0.2)
        for y in (-d / 2 - 0.022, d / 2 + 0.022):
            box(body, (x, y, h / 2), (0.065, 0.012, h + 0.02), CANVAS, 0.003, cut=0.2)
            box(body, (x, y * 1.012, h * 0.72), (0.085, 0.02, 0.07), METAL, 0.006)
    for x in (-w / 2, w / 2):
        for y in (-d / 2, d / 2):
            for z in (0.035, h - 0.015):
                box(body, (x, y, z), (0.09, 0.09, 0.07), METAL, 0.012)
        s = 1 if x > 0 else -1
        pipe(body, [(x + s * 0.01, -0.16, 0.45), (x + s * 0.07, -0.09, 0.36), (x + s * 0.075, 0.09, 0.36), (x + s * 0.01, 0.16, 0.45)], 0.017, CANVAS_LIGHT, 8)
    for y in (-d / 2 - 0.018, d / 2 + 0.018):
        for i, wide in enumerate((0.09, 0.05, 0.07, 0.04, 0.08)):
            box(body, (-0.14 + i * 0.085, y, 0.40), (wide * 0.8, 0.003, 0.085), YELLOW, 0.0008)
        box(body, (0.0, y, 0.27), (0.42, 0.003, 0.028), YELLOW, 0.0008)
    finish("crate", [body], dirt=1.0, rays=20)


def chute():
    canopy = Part("canopy")
    gores, rows = 16, 9
    top = 6.2
    def at(g, r, sag=0.0):
        a = g / gores * math.tau
        t = r / rows
        radius = math.sin(t * math.pi * 0.5) ** 0.85 * 2.35 * (1.0 - sag * t * 0.10)
        z = top - (1.0 - math.cos(t * math.pi * 0.5)) * 1.55 - sag * 0.06 * t
        return Vector((math.cos(a) * radius, math.sin(a) * radius, z))
    for g in range(gores):
        colour = CANVAS if g % 2 else CANVAS_LIGHT
        cols = [(g, 0.0), (g + 0.25, 0.75), (g + 0.5, 1.0), (g + 0.75, 0.75), (g + 1, 0.0)]
        points = [at(c, r, s) for c, s in cols for r in range(1, rows + 1)]
        faces = []
        for c in range(len(cols) - 1):
            for r in range(rows - 1):
                a = c * rows + r
                faces.append([a, a + rows, a + rows + 1, a + 1])
        canopy.add(points, faces, colour)
        # The same cloth seen from underneath.
        canopy.add([p - Vector((0, 0, 0.012)) for p in points], [f[::-1] for f in faces], tuple(c * 0.55 for c in colour[:3]) + (1.0,))
        pipe(canopy, [at(g, rows), Vector((at(g, rows).x * 0.55, at(g, rows).y * 0.55, 2.6)), Vector((0, 0, 1.3))], 0.008, CANVAS_LIGHT, 4)
    for x in (-0.4, 0.4):
        for y in (-0.28, 0.28):
            pipe(canopy, [(0, 0, 1.3), (x, y, 0.68)], 0.012, CANVAS_LIGHT, 4)
    finish("chute", [canopy], dirt=0.35, shade=0.3, rays=8)


# ------------------------------------------------------------------ in the hand

def handset():
    body = Part("body")
    # A military handset: two round caps on a bowed grip, a push key, and its curly lead.
    spine = [(0, 0.0, -0.085), (0, -0.018, -0.045), (0, -0.026, 0.0), (0, -0.018, 0.045), (0, 0.0, 0.085)]
    pipe(body, spine, 0.020, OLIVE_DARK, 14)
    for z, tilt in ((0.088, -1), (-0.088, 1)):
        lathe(body, [(-0.012, 0.026), (0.0, 0.034), (0.022, 0.034), (0.028, 0.028)], OLIVE_DARK, 20, (0, -0.006, z), (0, 1, tilt * 0.22))
        lathe(body, [(0.027, 0.022), (0.030, 0.020)], BLACK, 20, (0, -0.006, z), (0, 1, tilt * 0.22))
    box(body, (-0.022, -0.024, 0.012), (0.010, 0.022, 0.045), RUBBER, 0.004, segments=2)
    for i in range(3):
        box(body, (0, -0.046, -0.018 + i * 0.018), (0.022, 0.003, 0.006), METAL, 0.001)
    coil = []
    for i in range(90):
        t = i / 89.0
        a = i * 0.9
        coil.append((math.cos(a) * 0.011, -0.004 - t * 0.03 + math.sin(a) * 0.011, -0.11 - t * 0.16))
    pipe(body, coil, 0.0042, RUBBER, 6)
    finish("handset", [body], dirt=0.6, rays=14)


def tablet():
    body = Part("body")
    # Held flat: x across, y away, z up out of the screen.
    box(body, (0, 0, 0), (0.245, 0.170, 0.024), OLIVE_DARK, 0.009, segments=2)
    for x in (-0.118, 0.118):
        for y in (-0.080, 0.080):
            box(body, (x, y, 0.0), (0.036, 0.036, 0.034), RUBBER, 0.012, segments=2)
    box(body, (0, 0.002, 0.0125), (0.196, 0.132, 0.002), SCREEN_DIM, 0.0)
    # A map on the screen: blocks of buildings, grid, one mark.
    random.seed(9)
    for _ in range(14):
        box(body, (random.uniform(-0.082, 0.082), random.uniform(-0.052, 0.052), 0.0139), (random.uniform(0.012, 0.036), random.uniform(0.008, 0.024), 0.0006), SCREEN, 0.0)
    for i in range(-3, 4):
        box(body, (i * 0.028, 0.002, 0.0141), (0.0008, 0.132, 0.0004), SCREEN, 0.0)
    for i in range(-2, 3):
        box(body, (0, 0.002 + i * 0.026, 0.0141), (0.196, 0.0008, 0.0004), SCREEN, 0.0)
    box(body, (0.02, 0.012, 0.0145), (0.017, 0.0022, 0.0004), (0.7, 0.08, 0.03, 0.05), 0.0, rot(z=45))
    box(body, (0.02, 0.012, 0.0145), (0.017, 0.0022, 0.0004), (0.7, 0.08, 0.03, 0.05), 0.0, rot(z=-45))
    for i in range(4):
        lathe(body, [(0.0, 0.0055), (0.004, 0.005)], RUBBER, 10, (0.108, -0.04 + i * 0.026, 0.012), (0, 0, 1))
    rod(body, (-0.085, 0.085, 0.0), (-0.085, 0.135, 0.0), 0.0075, BLACK, 10, 0.005)
    finish("tablet", [body], dirt=0.5, shade=0.6, rays=10)


ALL = {"heli": helicopter, "jet": jet, "canister": canister, "shell": shell, "drone": drone, "sentry": sentry,
       "buggy": buggy, "crate": crate, "chute": chute, "handset": handset, "tablet": tablet}
os.makedirs(OUT, exist_ok=True)
for name, make in ALL.items():
    if not ONLY or name in ONLY:
        make()
