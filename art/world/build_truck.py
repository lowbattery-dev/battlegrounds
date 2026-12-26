# Models the range's six-wheel army cargo truck and writes it as one .glb. Each material's
# name says what the game should paint it with; the game merges the faces into the map.
# Run from the repo root:
#   blender -b --factory-startup -t 3 -P art/world/build_truck.py -- game/art/world/props/truck.glb
# Everything is written in the game's own axes (x along the truck, nose at -x, y up, z side).
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, Matrix, noise

out = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(47)

MATS = {}


def mat(name):
    if name not in MATS:
        MATS[name] = bpy.data.materials.new(name)
    return MATS[name]


def P(x, y, z):
    return Vector((x, -z, y))


def obj(name, bm, material, bevel=0.0, segments=2, smooth=40.0):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    me.materials.append(mat(material))
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    if bevel > 0.0:
        m = o.modifiers.new("bevel", "BEVEL")
        m.width = bevel
        m.segments = segments
        m.limit_method = "ANGLE"
        m.angle_limit = math.radians(40)
        bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(smooth))
    o.select_set(False)
    return o


def box(x, y, z, sx, sy, sz, material, bevel=0.012, turn=0.0, segments=1):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(sx, sz, sy), verts=bm.verts)
    if turn:
        bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(turn, 3, "Y"))
    bmesh.ops.translate(bm, vec=P(x, y, z), verts=bm.verts)
    return obj("box", bm, material, min(bevel, min(sx, sy, sz) * 0.4) if min(sx, sy, sz) > 0.045 else 0.0, segments)


def prism(outline, z0, z1, material, bevel=0.03, segments=2, taper=1.0):
    """A side outline (x, y) pushed across from z0 to z1. taper narrows the top."""
    bm = bmesh.new()
    top = max(p[1] for p in outline)
    low = min(p[1] for p in outline)
    rings = []
    for z in (z0, z1):
        ring = []
        for x, y in outline:
            k = 1.0 - (1.0 - taper) * (y - low) / max(top - low, 0.001)
            ring.append(bm.verts.new(P(x, y, z * k)))
        rings.append(ring)
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[1])))
    n = len(outline)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((rings[0][j], rings[0][i], rings[1][i], rings[1][j]))
    return obj("prism", bm, material, bevel, segments)


def rod(a, b, radius, material, sides=8, cap=True):
    a, b = P(*a), P(*b)
    d = b - a
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=cap, segments=sides, radius1=radius, radius2=radius, depth=d.length)
    bmesh.ops.rotate(bm, verts=bm.verts, matrix=d.to_track_quat("Z", "Y").to_matrix())
    bmesh.ops.translate(bm, vec=(a + b) / 2, verts=bm.verts)
    return obj("rod", bm, material, 0.0, 1, 50.0)


def revolve(centre, profile, material, sides, smooth=35.0):
    """A shape of (radius, across) pairs turned round an axle lying along z."""
    bm = bmesh.new()
    rings = []
    for r, w in profile:
        rings.append([bm.verts.new(P(centre[0] + math.cos(math.tau * i / sides) * r,
                                     centre[1] + math.sin(math.tau * i / sides) * r, centre[2] + w)) for i in range(sides)])
    for k in range(len(rings) - 1):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]))
    return obj("turned", bm, material, 0.0, 1, smooth)


def wheel(x, y, z, side):
    s = side
    # Tyre: shoulders, side wall bulge and bead.
    revolve((x, y, z), [(0.30, -0.14 * s), (0.36, -0.175 * s), (0.45, -0.185 * s), (0.50, -0.16 * s), (0.515, -0.12 * s),
                        (0.515, 0.12 * s), (0.50, 0.16 * s), (0.45, 0.185 * s), (0.36, 0.175 * s), (0.30, 0.14 * s)], "rubber", 18, 55.0)
    # Chevron tread blocks.
    for i in range(13):
        a = math.tau * i / 13
        for half, offset in ((-1, 0.0), (1, 0.5)):
            b = a + offset * math.tau / 13
            bm = bmesh.new()
            bmesh.ops.create_cube(bm, size=1.0)
            bmesh.ops.scale(bm, vec=(0.04, 0.135, 0.11), verts=bm.verts)
            bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(half * 0.28, 3, "X"))
            bmesh.ops.translate(bm, vec=(0.525, -half * 0.075, 0), verts=bm.verts)
            bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(-b, 3, "Y"))
            bmesh.ops.translate(bm, vec=P(x, y, z), verts=bm.verts)
            obj("lug", bm, "rubber", 0.0, 1, 30.0)
    # Dished rim, hub and nuts.
    revolve((x, y, z), [(0.31, 0.145 * s), (0.30, 0.17 * s), (0.27, 0.165 * s), (0.25, 0.09 * s), (0.17, 0.075 * s),
                        (0.13, 0.11 * s), (0.12, 0.19 * s), (0.085, 0.21 * s), (0.0, 0.215 * s)], "rim", 14, 35.0)
    revolve((x, y, z), [(0.31, -0.14 * s), (0.0, -0.10 * s)], "steel", 8)
    for i in range(8):
        a = math.tau * i / 8
        cx, cy = x + math.cos(a) * 0.185, y + math.sin(a) * 0.185
        rod((cx, cy, z + 0.06 * s), (cx, cy, z + 0.115 * s), 0.022, "steel", 5, False)


def arch(x, y, radius, width, z, material, start=15.0, end=165.0, thick=0.045):
    """A mudguard curving over a wheel."""
    outline = []
    steps = 9
    for i in range(steps + 1):
        a = math.radians(start + (end - start) * i / steps)
        outline.append((x + math.cos(a) * (radius + thick), y + math.sin(a) * (radius + thick)))
    for i in range(steps, -1, -1):
        a = math.radians(start + (end - start) * i / steps)
        outline.append((x + math.cos(a) * radius, y + math.sin(a) * radius))
    prism(outline, z - width / 2, z + width / 2, material, 0.008, 1)


# ------------------------------------------------------------ chassis
for z in (-0.46, 0.46):
    box(0.1, 0.82, z, 6.6, 0.2, 0.1, "chassis", 0.01)
for x in (-3.1, -2.0, -0.6, 0.5, 1.8, 3.2):
    box(x, 0.8, 0, 0.12, 0.12, 0.9, "chassis")
for x in (-2.55, 1.2, 2.45):
    rod((x, 0.55, -0.95), (x, 0.55, 0.95), 0.065, "chassis")
    revolve((x, 0.55, 0.0), [(0.0, -0.17), (0.16, -0.1), (0.2, 0.0), (0.16, 0.1), (0.0, 0.17)], "chassis", 10, 60.0)
for z in (-0.6, 0.6):
    for k in range(3):
        box(1.82, 0.74 - k * 0.028, z, 1.5 - k * 0.28, 0.024, 0.09, "chassis", 0.0)
        box(-2.55, 0.74 - k * 0.028, z, 1.0 - k * 0.2, 0.024, 0.09, "chassis", 0.0)

# ------------------------------------------------------------ cab
cab = [(-2.48, 0.95), (-1.0, 0.95), (-1.0, 2.34), (-1.12, 2.42), (-2.18, 2.42), (-2.34, 2.33), (-2.48, 1.72)]
prism(cab, -1.14, 1.14, "paint", 0.07, 3, 0.96)
# Roof hatch and rain gutter.
box(-1.55, 2.43, 0.15, 0.55, 0.05, 0.6, "paint", 0.02)
for z in (-1.105, 1.105):
    rod((-2.3, 2.34, z), (-1.02, 2.34, z), 0.018, "paint_dark", 6)
# Windscreen in two panes, set in a frame on the slope.
slope = math.atan2(2.33 - 1.72, -2.34 + 2.48)


def screen(y0, y1, z0, z1, out, material):
    def at(y, z):
        t = (y - 1.72) / (2.33 - 1.72)
        return P(-2.48 + 0.14 * t - out, y + out * 0.22, z)
    bm = bmesh.new()
    v = [bm.verts.new(at(y0, z0)), bm.verts.new(at(y0, z1)), bm.verts.new(at(y1, z1)), bm.verts.new(at(y1, z0))]
    f = bm.faces.new(v)
    bm.faces.ensure_lookup_table()
    bm.normal_update()
    if f.normal.x > 0:
        f.normal_flip()
    me = bpy.data.meshes.new("pane")
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("pane", me)
    bpy.context.collection.objects.link(o)
    me.materials.append(mat(material))


for z0, z1 in ((-1.0, -0.04), (0.04, 1.0)):
    screen(1.78, 2.27, z0 - 0.03, z1 + 0.03, 0.008, "seal")
    screen(1.82, 2.23, z0, z1, 0.016, "glass")
    # Wiper.
    rod((-2.50, 1.83, z0 + 0.2), (-2.455, 2.12, z0 + 0.55), 0.008, "seal", 5)
for side in (-1, 1):
    z = side * 1.135
    # Side window with a rounded seal, door shut lines, hinges and handle.
    glass = [(-2.2, 1.78), (-1.3, 1.78), (-1.3, 2.22), (-2.08, 2.22)]
    prism([(-2.25, 1.73), (-1.25, 1.73), (-1.25, 2.27), (-2.12, 2.27)], z - 0.012 * side, z + 0.004 * side, "seal", 0.0)
    prism(glass, z, z + 0.012 * side, "glass", 0.0)
    for x0, y0, x1, y1 in ((-2.34, 1.02, -2.34, 1.68), (-1.16, 1.02, -1.16, 2.3), (-2.34, 1.02, -1.16, 1.02), (-2.34, 1.68, -2.2, 2.3)):
        rod((x0, y0, side * 1.145), (x1, y1, side * (1.145 - 0.02 * (y1 > 2.0))), 0.009, "seal", 5)
    box(-1.34, 1.6, side * 1.165, 0.15, 0.035, 0.035, "steel", 0.008)
    for y in (1.2, 1.55):
        box(-2.31, y, side * 1.155, 0.05, 0.12, 0.03, "paint_dark", 0.006)
    # Mirror on two struts.
    rod((-2.38, 2.05, side * 1.12), (-2.55, 2.0, side * 1.38), 0.016, "seal", 6)
    rod((-2.42, 1.62, side * 1.12), (-2.55, 1.85, side * 1.38), 0.016, "seal", 6)
    box(-2.56, 1.92, side * 1.4, 0.07, 0.36, 0.17, "paint_dark", 0.02, 0.0, 2)
    box(-2.522, 1.92, side * 1.4, 0.006, 0.31, 0.135, "glass", 0.0)
    # Grab handle and step.
    rod((-1.08, 1.35, side * 1.17), (-1.08, 2.0, side * 1.16), 0.016, "steel", 6)
    box(-1.75, 0.72, side * 1.1, 0.72, 0.045, 0.3, "steel", 0.008)
    for x in (-2.05, -1.45):
        rod((x, 0.72, side * 1.02), (x, 0.97, side * 1.0), 0.02, "chassis", 6)

# ------------------------------------------------------------ bonnet, grille, wings, bumper
hood = [(-3.42, 1.08), (-2.46, 1.0), (-2.46, 1.74), (-2.62, 1.76), (-3.34, 1.66), (-3.42, 1.56)]
prism(hood, -0.66, 0.66, "paint", 0.09, 3, 0.9)
box(-2.95, 1.755, 0, 0.82, 0.02, 0.03, "seal", 0.0, -0.13)
for side in (-1, 1):
    for i in range(6):
        box(-3.12 + i * 0.085, 1.4, side * 0.632, 0.035, 0.24, 0.015, "seal", 0.0, 0.0)
    box(-2.62, 1.52, side * 0.635, 0.09, 0.05, 0.035, "steel", 0.006)
    # Wings: a curve over the wheel and a flat top carrying the lamp.
    arch(-2.55, 0.55, 0.6, 0.46, side * 0.92, "paint", 18.0, 162.0)
    box(-3.02, 1.12, side * 0.9, 0.34, 0.05, 0.46, "paint", 0.015)
    # Headlamps in their pods, with wire guards.
    rod((-3.2, 1.28, side * 0.86), (-3.38, 1.28, side * 0.86), 0.115, "paint_dark", 14)
    rod((-3.375, 1.28, side * 0.86), (-3.405, 1.28, side * 0.86), 0.092, "lens", 14)
    for dy in (-0.05, 0.05):
        rod((-3.425, 1.28 + dy, side * 0.74), (-3.425, 1.28 + dy, side * 0.98), 0.009, "steel", 5)
    for dz in (-0.12, 0.12):
        rod((-3.425, 1.16, side * 0.86 + dz), (-3.425, 1.40, side * 0.86 + dz), 0.009, "steel", 5)
    rod((-3.15, 1.18, side * 0.86), (-3.15, 1.56, side * 0.86), 0.012, "seal", 5)
    box(-3.15, 1.6, side * 0.86, 0.09, 0.07, 0.1, "amber", 0.015)
# Grille: a frame and upright slats.
box(-3.44, 1.33, 0, 0.05, 0.56, 1.04, "paint", 0.015)
box(-3.462, 1.33, 0, 0.02, 0.45, 0.9, "seal", 0.0)
for i in range(9):
    box(-3.478, 1.33, -0.4 + i * 0.1, 0.025, 0.45, 0.035, "paint_dark", 0.006)
box(-3.56, 0.84, 0, 0.2, 0.26, 2.24, "paint_dark", 0.035, 0.0, 2)
for side in (-1, 1):
    box(-3.44, 0.83, side * 0.46, 0.22, 0.14, 0.14, "chassis")
    # Tow shackles.
    for a, b in (((-3.66, 0.86, side * 0.62), (-3.72, 0.74, side * 0.62)), ((-3.72, 0.74, side * 0.7), (-3.66, 0.86, side * 0.7)),
                 ((-3.72, 0.74, side * 0.62), (-3.72, 0.74, side * 0.7))):
        rod(a, b, 0.022, "steel", 5, False)
    box(-3.665, 0.92, side * 0.95, 0.025, 0.07, 0.14, "lens", 0.004)

# ------------------------------------------------------------ tank, tool box, exhaust, spare wheel
rod((-0.82, 0.78, 0.88), (0.12, 0.78, 0.88), 0.25, "paint", 18)
for x in (-0.65, -0.05):
    rod((x - 0.025, 0.78, 0.88), (x + 0.025, 0.78, 0.88), 0.262, "chassis", 18)
rod((-0.3, 1.02, 0.92), (-0.3, 1.08, 0.92), 0.05, "steel", 8)
box(-0.35, 0.74, -0.88, 0.8, 0.42, 0.42, "paint", 0.03, 0.0, 2)
box(-0.35, 0.86, -1.095, 0.7, 0.012, 0.012, "seal", 0.0)
for x in (-0.55, -0.15):
    box(x, 0.84, -1.1, 0.06, 0.09, 0.02, "steel", 0.004)
rod((-0.82, 0.95, -0.98), (-0.82, 2.55, -0.98), 0.065, "rust", 10)
rod((-0.82, 1.35, -0.98), (-0.82, 2.0, -0.98), 0.092, "rust", 12)
rod((-0.82, 2.55, -0.98), (-0.74, 2.66, -0.98), 0.065, "rust", 10)

# ------------------------------------------------------------ cargo bed
box(1.3, 1.11, 0, 3.76, 0.1, 2.34, "chassis", 0.012)
for side in (-1, 1):
    z = side * 1.14
    for k in range(3):
        box(1.3, 1.25 + k * 0.175, z, 3.7, 0.165, 0.06, "paint", 0.012)
    box(1.3, 1.74, z, 3.76, 0.06, 0.09, "paint_dark", 0.012)
    for x in (-0.52, 0.4, 1.3, 2.2, 3.12):
        box(x, 1.44, z + side * 0.04, 0.07, 0.62, 0.035, "paint_dark", 0.008)
    for x in (-0.1, 0.85, 1.75, 2.66):
        rod((x, 1.16, z + side * 0.045), (x + 0.16, 1.16, z + side * 0.045), 0.026, "chassis", 6)
    # Rear wings and mud flaps.
    box(1.82, 1.14, side * 0.98, 2.4, 0.04, 0.46, "paint_dark", 0.008)
    box(3.1, 0.66, side * 0.98, 0.025, 0.62, 0.44, "rubber", 0.006)
    box(3.2, 1.0, side * 0.92, 0.05, 0.11, 0.24, "paint_dark", 0.012)
    box(3.232, 1.0, side * 0.96, 0.012, 0.075, 0.09, "red", 0.003)
    box(3.232, 1.0, side * 0.86, 0.012, 0.075, 0.07, "amber", 0.003)
# Headboard and tailgate.
box(-0.55, 1.55, 0, 0.07, 0.85, 2.3, "paint", 0.015)
for k in range(3):
    box(3.15, 1.25 + k * 0.175, 0, 0.06, 0.165, 2.22, "paint", 0.012)
box(3.15, 1.74, 0, 0.09, 0.06, 2.3, "paint_dark", 0.012)
for z in (-0.95, -0.35, 0.35, 0.95):
    box(3.19, 1.44, z, 0.035, 0.6, 0.07, "paint_dark", 0.008)
    rod((3.19, 1.14, z - 0.09), (3.19, 1.14, z + 0.09), 0.026, "chassis", 6)
rod((3.18, 0.72, -0.8), (3.18, 0.72, 0.8), 0.05, "chassis", 8)

# ------------------------------------------------------------ spare wheel behind the cab
revolve((-0.78, 1.95, 0.35), [(0.24, -0.1), (0.4, -0.14), (0.47, -0.1), (0.48, 0.1), (0.4, 0.14), (0.24, 0.1)], "rubber", 20, 50.0)
revolve((-0.78, 1.95, 0.35), [(0.24, -0.09), (0.14, -0.04), (0.0, -0.05)], "rim", 14)

# ------------------------------------------------------------ canvas cover
# Across: straight sides, rounded shoulders, a low crown.
SECTION = [(-1.17, 1.70), (-1.19, 1.98), (-1.185, 2.28), (-1.13, 2.52), (-0.98, 2.68), (-0.72, 2.76), (-0.36, 2.81), (0.0, 2.83),
           (0.36, 2.81), (0.72, 2.76), (0.98, 2.68), (1.13, 2.52), (1.185, 2.28), (1.19, 1.98), (1.17, 1.70)]
HOOPS = [-0.48, 0.42, 1.32, 2.22, 3.1]
xs = []
for i in range(len(HOOPS) - 1):
    for k in range(6):
        xs.append(HOOPS[i] + (HOOPS[i + 1] - HOOPS[i]) * k / 6.0)
xs.append(HOOPS[-1])
bm = bmesh.new()
rows = []
for x in xs:
    near = min(abs(x - h) for h in HOOPS) / 0.45
    row = []
    for i, (z, y) in enumerate(SECTION):
        # The cloth sags between the hoops and creases where it is tied down.
        inward = 0.055 * math.sin(near * math.pi / 2) * (0.25 if i in (0, len(SECTION) - 1) else 1.0)
        crease = noise.noise(Vector((x * 2.6, z * 2.2, y * 3.1))) * 0.03 + noise.noise(Vector((x * 8.0, z * 3.0, y * 2.0))) * 0.012
        low = (1.0 if i in (0, 1, 13, 14) else 0.0) * math.sin(x * 11.0) * 0.014
        side = math.copysign(1.0, z) if abs(z) > 0.9 else 0.0
        drop = inward if abs(z) < 0.9 else inward * 0.2
        row.append(bm.verts.new(P(x, y - drop + crease * (0.6 if abs(z) < 0.9 else 0.0), z - side * (inward - crease - low))))
    rows.append(row)
for r in range(len(rows) - 1):
    for i in range(len(SECTION) - 1):
        bm.faces.new((rows[r][i], rows[r][i + 1], rows[r + 1][i + 1], rows[r + 1][i]))
obj("canvas", bm, "canvas", 0.0, 1, 50.0)
# Front and back curtains, gathered in folds.
for x, way in ((-0.47, -1.0), (3.09, 1.0)):
    bm = bmesh.new()
    cols = []
    for i, (z, y) in enumerate(SECTION):
        col = []
        for k in range(5):
            t = k / 4.0
            fold = math.sin(z * 14.0) * 0.03 * math.sin(t * math.pi) + noise.noise(Vector((z * 3.0, t * 4.0, x))) * 0.03
            yy = 1.70 + (y - 1.70) * t
            col.append(bm.verts.new(P(x + way * fold, yy, z * 0.99)))
        cols.append(col)
    for i in range(len(cols) - 1):
        for k in range(4):
            bm.faces.new((cols[i][k], cols[i + 1][k], cols[i + 1][k + 1], cols[i][k + 1]))
    obj("curtain", bm, "canvas_dark", 0.0, 1, 60.0)
# The rolled-up flap and its straps over the back, seams over every hoop and lashings.
rod((3.14, 2.55, -0.95), (3.14, 2.55, 0.95), 0.085, "canvas", 10)
for z in (-0.6, 0.0, 0.6):
    rod((3.215, 2.66, z), (3.235, 2.45, z), 0.016, "strap", 5)
    rod((3.11, 2.45, z), (3.11, 1.8, z), 0.012, "strap", 5)
for h in HOOPS:
    for i in range(len(SECTION) - 1):
        a, b = SECTION[i], SECTION[i + 1]
        k = 1.008
        rod((h, 2.2 + (a[1] - 2.2) * k, a[0] * k), (h, 2.2 + (b[1] - 2.2) * k, b[0] * k), 0.016, "canvas_dark", 5, False)
for side in (-1, 1):
    for i in range(10):
        x = -0.3 + i * 0.37
        rod((x, 1.82, side * 1.205), (x + 0.03, 1.68, side * 1.19), 0.008, "strap", 4)

# ------------------------------------------------------------ wheels
for x in (-2.55, 1.2, 2.45):
    for side in (-1, 1):
        wheel(x, 0.55, side * 1.02, side)

for o in bpy.context.scene.objects:
    o.select_set(True)
bpy.context.view_layer.objects.active = bpy.context.scene.objects[0]
bpy.ops.object.join()
o = bpy.context.view_layer.objects.active
o.name = "truck"
o.data.name = "truck"
o.data.calc_loop_triangles()
print("TRUCK", len(o.data.loop_triangles), "tris")
os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(out), export_format="GLB", export_yup=True,
                          export_materials="EXPORT", export_tangents=False, export_texcoords=False)
