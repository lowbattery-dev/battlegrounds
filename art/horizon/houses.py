# Renders the fronts of the houses that look over Drydock's south wall into one picture: eight
# different fronts, real brick and plaster (Poly Haven, CC0), windows set back into the wall with
# sills and frames, curtains, boards, shutters and doors; then weathers them (streaks under the
# sills and eaves, splashed feet). Alpha below 1 marks a lit pane. Also writes where every
# window sits, for the game to hang sills, pipes and washing on.
#   blender -b --factory-startup -t 2 -P art/horizon/houses.py -- textures_dir out.png fronts.gd
import bpy, sys, math, random
import numpy as np
from mathutils import Vector

TEX, OUT, TABLE = sys.argv[sys.argv.index("--") + 1:][:3]
PPM = 64          # pixels per metre
CELL = 8.0        # each front has a square of this side
rnd = random.Random(12)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

materials = {}


def lin(c):
    return tuple(((v / 255.0 + 0.055) / 1.055) ** 2.4 if v > 10 else v / 255.0 / 12.92 for v in c)


def flat(colour, rough=0.85):
    key = ("flat", colour, rough)
    if key not in materials:
        m = bpy.data.materials.new("f")
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = lin(colour) + (1.0,)
        b.inputs["Roughness"].default_value = rough
        b.inputs["Specular IOR Level"].default_value = 0.1
        materials[key] = m
    return materials[key]


def picture(name, kind):
    import os
    for f in ("%s/%s/%s_%s_1k.jpg" % (TEX, name, name, kind), "%s/%s/%s_%s.jpg" % (TEX, name, name, kind.split("_")[0])):
        if os.path.exists(f):
            return bpy.data.images.load(f)
    raise IOError(name)


def textured(name, tile, value=1.0, sat=1.0, tint=(1, 1, 1), bump=1.0):
    key = (name, tile, value, sat, tint)
    if key not in materials:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        nt = m.node_tree
        b = nt.nodes["Principled BSDF"]
        b.inputs["Roughness"].default_value = 0.92
        b.inputs["Specular IOR Level"].default_value = 0.05
        coords = nt.nodes.new("ShaderNodeUVMap")
        mapping = nt.nodes.new("ShaderNodeMapping")
        mapping.inputs["Scale"].default_value = (1.0 / tile, 1.0 / tile, 1.0)
        nt.links.new(coords.outputs["UV"], mapping.inputs["Vector"])
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = picture(name, "diff")
        nt.links.new(mapping.outputs["Vector"], t.inputs["Vector"])
        hsv = nt.nodes.new("ShaderNodeHueSaturation")
        hsv.inputs["Saturation"].default_value = sat
        hsv.inputs["Value"].default_value = value
        nt.links.new(t.outputs["Color"], hsv.inputs["Color"])
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        mix.inputs["B"].default_value = (tint[0], tint[1], tint[2], 1.0)
        nt.links.new(hsv.outputs["Color"], mix.inputs["A"])
        nt.links.new(mix.outputs["Result"], b.inputs["Base Color"])
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = picture(name, "nor_gl")
        n.image.colorspace_settings.name = "Non-Color"
        nt.links.new(mapping.outputs["Vector"], n.inputs["Vector"])
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = bump
        nt.links.new(n.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
        materials[key] = m
    return materials[key]


def quad(points, material, uvs=None):
    mesh = bpy.data.meshes.new("q")
    mesh.from_pydata([tuple(p) for p in points], [], [list(range(len(points)))])
    layer = mesh.uv_layers.new(name="UVMap")
    for i, p in enumerate(points):
        layer.data[i].uv = uvs[i] if uvs else (p[0], p[2])
    mesh.materials.append(material)
    o = bpy.data.objects.new("q", mesh)
    scene.collection.objects.link(o)
    return o


def rect(x0, z0, x1, z1, y, material):
    """A face towards the viewer; y is how deep into the wall."""
    return quad([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], material)


def box(x0, z0, x1, z1, y0, y1, material):
    """A block from depth y0 (nearest the viewer) to y1."""
    rect(x0, z0, x1, z1, y0, material)
    quad([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], material)
    quad([(x0, y1, z0), (x1, y1, z0), (x1, y0, z0), (x0, y0, z0)], material)
    quad([(x0, y1, z0), (x0, y0, z0), (x0, y0, z1), (x0, y1, z1)], material)
    quad([(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], material)


def wall(x0, z0, w, h, holes, material):
    """The wall in pieces round its openings (x, z, w, h from its own corner)."""
    xs = sorted({0.0, w} | {v for o in holes for v in (o[0], o[0] + o[2])})
    zs = sorted({0.0, h} | {v for o in holes for v in (o[1], o[1] + o[3])})
    for i in range(len(xs) - 1):
        for k in range(len(zs) - 1):
            cx, cz = (xs[i] + xs[i + 1]) / 2, (zs[k] + zs[k + 1]) / 2
            if any(o[0] < cx < o[0] + o[2] and o[1] < cz < o[1] + o[3] for o in holes):
                continue
            rect(x0 + xs[i], z0 + zs[k], x0 + xs[i + 1], z0 + zs[k + 1], 0.0, material)


def reveals(x0, z0, x1, z1, depth, material):
    quad([(x0, 0, z0), (x0, depth, z0), (x0, depth, z1), (x0, 0, z1)], material, [(0, z0), (depth, z0), (depth, z1), (0, z1)])
    quad([(x1, depth, z0), (x1, 0, z0), (x1, 0, z1), (x1, depth, z1)], material, [(0, z0), (depth, z0), (depth, z1), (0, z1)])
    quad([(x0, 0, z1), (x0, depth, z1), (x1, depth, z1), (x1, 0, z1)], material, [(x0, 0), (x0, depth), (x1, depth), (x1, 0)])
    quad([(x0, depth, z0), (x0, 0, z0), (x1, 0, z0), (x1, depth, z0)], material, [(x0, 0), (x0, depth), (x1, depth), (x1, 0)])


def glass(x0, z0, x1, z1, depth):
    """Panes as they look from across a street: dark, the pale sky lying slantwise in the top."""
    nx, nz = 12, 20
    split = rnd.uniform(0.35, 0.75)
    for i in range(nx):
        for k in range(nz):
            u0, u1 = i / nx, (i + 1) / nx
            v0, v1 = k / nz, (k + 1) / nz
            v = (v0 + v1) / 2 + ((u0 + u1) / 2 - 0.5) * 0.45
            sky = max(0.0, min(1.0, (v - split) * 3.0))
            c = tuple(int(a + (b - a) * sky) for a, b in zip((26, 31, 34), (112, 130, 148)))
            rect(x0 + (x1 - x0) * u0, z0 + (z1 - z0) * v0, x0 + (x1 - x0) * u1, z0 + (z1 - z0) * v1, depth,
                 flat(c, 0.4))


def curtain(x0, z0, x1, z1, depth, colour):
    """A hanging cloth in folds."""
    steps = max(4, int((x1 - x0) / 0.06))
    for i in range(steps):
        a, b = i / steps, (i + 1) / steps
        fold = 0.035 * math.sin(a * steps * 1.3 + x0 * 7), 0.035 * math.sin(b * steps * 1.3 + x0 * 7)
        xa, xb = x0 + (x1 - x0) * a, x0 + (x1 - x0) * b
        quad([(xa, depth + fold[0] - 0.04, z0 + 0.03 * math.sin(a * 9)), (xb, depth + fold[1] - 0.04, z0 + 0.03 * math.sin(b * 9)),
              (xb, depth + fold[1] - 0.04, z1), (xa, depth + fold[0] - 0.04, z1)], flat(colour, 1.0))


def frame(x0, z0, x1, z1, depth, material, mullions=1, transom=0.66, thick=0.06):
    y0, y1 = depth - 0.055, depth - 0.005
    for bar in ((x0, z0, x0 + thick, z1), (x1 - thick, z0, x1, z1), (x0, z0, x1, z0 + thick), (x0, z1 - thick, x1, z1)):
        box(*bar, y0, y1, material)
    for i in range(1, mullions + 1):
        x = x0 + (x1 - x0) * i / (mullions + 1)
        box(x - thick * 0.4, z0, x + thick * 0.4, z1, y0, y1, material)
    if transom:
        z = z0 + (z1 - z0) * transom
        box(x0, z - thick * 0.35, x1, z + thick * 0.35, y0 + 0.01, y1, material)


WHITE = (196, 192, 180)
STONE = (150, 144, 130)
BROWN = (86, 66, 50)
GREEN = (72, 90, 76)
CURTAINS = [(190, 184, 168), (148, 76, 62), (96, 110, 128), (176, 156, 112), (206, 202, 192)]

lit_panes = []    # cell pixel rectangles that glow
sills = []        # per front: (x, z, w) of every sill
tables = []


def window(front, x0, z0, ox, oz, w, h, style, reveal, sill_colour=STONE, frame_colour=WHITE, mullions=1, transom=0.66):
    """style: plain, curtain, half, net, board, lit, shutters, bars, blind, open."""
    ax, az = x0 + ox, z0 + oz
    bx, bz = ax + w, az + h
    depth = 0.17
    reveals(ax, az, bx, bz, depth, reveal)
    if style == "lit":
        rect(ax, az, bx, bz, depth, flat((196, 158, 104)))
        curtain(ax, az, ax + w * 0.3, bz, depth, (150, 96, 58))
        box(ax + w * 0.55, az, ax + w * 0.72, az + h * 0.42, depth - 0.02, depth, flat((88, 58, 40)))
        lit_panes.append((ax, az, bx, bz))
    else:
        glass(ax, az, bx, bz, depth)
    colour = CURTAINS[rnd.randrange(len(CURTAINS))]
    if style == "curtain":
        curtain(ax, az, ax + w * 0.36, bz, depth, colour)
        curtain(bx - w * 0.3, az, bx, bz, depth, colour)
    elif style == "half":
        curtain(ax, az, ax + w * 0.56, bz, depth, colour)
    elif style == "net":
        curtain(ax, az, bx, az + h * 0.6, depth, (178, 178, 170))
    elif style == "blind":
        drop = rnd.uniform(0.3, 0.65)
        k = bz
        while k > bz - h * drop:
            box(ax, k - 0.05, bx, k - 0.008, depth - 0.05, depth - 0.02, flat((182, 172, 148)))
            k -= 0.058
    frame(ax, az, bx, bz, depth, flat(frame_colour), mullions, transom)
    if style == "open":
        # One casement swung out, seen nearly edge on, the dark of the room behind.
        rect(ax + 0.06, az + 0.06, ax + w * 0.5, bz - 0.06, depth - 0.01, flat((14, 15, 16)))
        quad([(ax + w * 0.5, depth - 0.06, az + 0.05), (ax + w * 0.36, depth - 0.42, az + 0.02),
              (ax + w * 0.36, depth - 0.42, bz - 0.02), (ax + w * 0.5, depth - 0.06, bz - 0.05)], flat((84, 100, 112), 0.3))
    if style == "board":
        k = az + 0.02
        while k < bz - 0.16:
            tall = rnd.uniform(0.17, 0.24)
            tilt = rnd.uniform(-0.035, 0.035)
            y = -0.03 + rnd.uniform(-0.012, 0.012)
            planks = textured("weathered_planks", 1.6, rnd.uniform(0.85, 1.15), 0.7)
            quad([(ax - 0.07, y, k + tilt), (bx + 0.07, y, k - tilt), (bx + 0.07, y, k - tilt + tall - 0.025),
                  (ax - 0.07, y, k + tilt + tall - 0.025)], planks,
                 [(0, k), (w, k), (w, k + tall), (0, k + tall)])
            for nx in (ax, bx - 0.02):
                box(nx, k + tall * 0.4, nx + 0.025, k + tall * 0.4 + 0.025, y - 0.012, y, flat((40, 34, 30)))
            k += tall
    if style == "shutters":
        for side, sx in ((-1, ax - w * 0.5 - 0.02), (1, bx + 0.02)):
            sw = w * 0.5
            sag = rnd.uniform(-0.03, 0.03) if rnd.random() < 0.3 else 0.0
            box(sx, az + sag, sx + sw, bz + sag, -0.05, -0.012, textured("wood_shutter", 1.0, 0.75, 0.35, (0.55, 0.75, 0.62)))
            k = az + 0.08
            while k < bz - 0.08:
                box(sx + 0.05, k + sag, sx + sw - 0.05, k + sag + 0.04, -0.072, -0.05, flat(GREEN))
                k += 0.085
    if style == "bars":
        x = ax + 0.09
        while x < bx - 0.05:
            box(x, az, x + 0.022, bz, -0.01, 0.012, flat((46, 38, 34)))
            x += 0.14
        for k in (az + 0.12, bz - 0.14):
            box(ax - 0.04, k, bx + 0.04, k + 0.028, -0.02, 0.005, flat((46, 38, 34)))
    box(ax - 0.09, az - 0.085, bx + 0.09, az, -0.09, 0.04, flat(sill_colour))
    box(ax - 0.07, bz, bx + 0.07, bz + 0.15, -0.022, 0.05, flat(sill_colour))
    front.append((ox - 0.09, oz - 0.085, w + 0.18))


def door(front, x0, z0, ox, w, h, colour, reveal, fanlight=True):
    ax, bx = x0 + ox, x0 + ox + w
    reveals(ax, z0, bx, z0 + h, 0.2, reveal)
    top = h - 0.45 if fanlight else h
    rect(ax, z0, bx, z0 + top, 0.2, flat(colour, 0.6))
    for px in (ax + 0.12, ax + w * 0.56):
        for pz, ph in ((z0 + 0.22, 0.55), (z0 + 0.95, top - 1.15)):
            box(px, pz, px + w * 0.32, pz + ph, 0.175, 0.2, flat(tuple(int(c * 0.78) for c in colour), 0.6))
    box(ax + w * 0.82, z0 + 1.0, ax + w * 0.88, z0 + 1.08, 0.13, 0.2, flat((150, 122, 60), 0.3))
    if fanlight:
        glass(ax, z0 + top + 0.06, bx, z0 + h, 0.19)
        frame(ax, z0 + top, bx, z0 + h, 0.19, flat(WHITE), 2, 0.0, 0.05)
    box(ax - 0.06, z0, bx + 0.06, z0 + 0.09, -0.22, 0.2, flat(STONE))
    box(ax - 0.1, z0 + h, bx + 0.1, z0 + h + 0.18, -0.04, 0.06, flat(STONE))


def shutter_door(x0, z0, ox, w, h, reveal):
    ax, bx = x0 + ox, x0 + ox + w
    reveals(ax, z0, bx, z0 + h, 0.16, reveal)
    rect(ax, z0, bx, z0 + h, 0.16, textured("rusted_shutter", 2.0, 0.8, 0.55))
    box(ax - 0.08, z0 + h - 0.02, bx + 0.08, z0 + h + 0.28, -0.1, 0.1, textured("rusty_painted_metal", 1.5, 0.8, 0.6))
    for x in (ax - 0.05, bx):
        box(x, z0, x + 0.05, z0 + h, -0.01, 0.16, flat((62, 58, 54)))


# ---- the eight fronts: (width, height, wall material, reveal material, contents) -------------

def build(index, x0, z0):
    front = []
    if index == 0:      # red-brown brick, two floors, one window boarded
        w, h = 7.4, 6.3
        m = textured("red_brick_03", 1.9, 1.0, 0.62, (0.86, 0.82, 0.8))
        holes = [(0.7, 0.95, 1.05, 1.45), (5.55, 0.95, 1.05, 1.45), (0.7, 3.75, 1.05, 1.55), (3.15, 3.75, 1.05, 1.55),
                 (5.55, 3.75, 1.05, 1.55)]
        styles = ["curtain", "net", "board", "half", "plain"]
        wall(x0, z0, w, h, holes + [(3.1, 0.0, 1.15, 2.6)], m)
        for (a, b, c, d), s in zip(holes, styles):
            window(front, x0, z0, a, b, c, d, s, m)
        door(front, x0, z0, 3.1, 1.15, 2.6, (52, 66, 60), m)
        box(x0, z0 + 3.05, x0 + w, z0 + 3.22, -0.045, 0.0, textured("concrete_wall_008", 2.0, 0.85))
        box(x0, z0 + h - 0.3, x0 + w, z0 + h - 0.14, -0.06, 0.0, m)
    elif index == 1:    # old grey plaster, fallen away to the brick in one corner
        w, h = 6.6, 5.5
        m = textured("worn_plaster_wall", 3.2, 1.05, 0.5, (0.92, 0.91, 0.88))
        holes = [(0.6, 0.85, 1.5, 1.3), (4.5, 0.85, 1.5, 1.3), (0.8, 3.25, 1.2, 1.35), (2.9, 3.25, 0.8, 1.35), (4.6, 3.25, 1.2, 1.35)]
        styles = ["blind", "half", "curtain", "plain", "open"]
        wall(x0, z0, w, h, holes + [(2.7, 0.0, 1.0, 2.25)], m)
        for (a, b, c, d), s in zip(holes, styles):
            window(front, x0, z0, a, b, c, d, s, m, (128, 124, 116), (150, 146, 134), 1 if c > 0.9 else 0)
        door(front, x0, z0, 2.7, 1.0, 2.25, (94, 70, 52), m, False)
        bare = textured("worn_brick_wall", 2.2, 0.9, 0.7)
        edge = [(0.0, 0.0), (2.1, 0.0), (1.7, 0.3), (2.0, 0.62), (1.1, 0.75), (0.75, 1.0), (0.0, 0.82)]
        quad([(x0 + px, -0.004, z0 + pz) for px, pz in edge], bare)
        quad([(x0 + w - px, -0.004, z0 + h - pz * 1.2) for px, pz in reversed(edge)], bare)
    elif index == 2:    # cream render, shutters, a light left on
        w, h = 7.8, 5.9
        m = textured("painted_plaster_wall", 3.0, 0.95, 0.55, (1.0, 0.94, 0.8))
        holes = [(1.0, 0.95, 0.95, 1.35), (5.7, 0.95, 0.95, 1.35), (1.0, 3.55, 0.95, 1.45), (3.45, 3.55, 0.95, 1.45), (5.9, 3.55, 0.95, 1.45)]
        styles = ["shutters", "lit", "shutters", "curtain", "shutters"]
        wall(x0, z0, w, h, holes + [(3.35, 0.0, 1.15, 2.55)], m)
        for (a, b, c, d), s in zip(holes, styles):
            window(front, x0, z0, a, b, c, d, s, m, (168, 160, 142), (108, 92, 74))
        door(front, x0, z0, 3.35, 1.15, 2.55, (112, 58, 46), m)
        box(x0, z0, x0 + w, z0 + 0.55, -0.03, 0.0, textured("dirty_concrete", 2.0, 0.75))
    elif index == 3:    # a tall works house of dark brick, many small panes, a loading door
        w, h = 7.9, 6.7
        m = textured("factory_brick", 2.0, 0.95, 0.6, (0.86, 0.84, 0.82))
        holes = [(0.55, 1.1, 0.9, 1.25), (1.95, 1.1, 0.9, 1.25), (0.55, 3.1, 0.9, 1.25), (1.95, 3.1, 0.9, 1.25),
                 (6.45, 3.1, 0.9, 1.25), (0.55, 5.0, 0.9, 1.05), (1.95, 5.0, 0.9, 1.05), (3.55, 5.0, 0.9, 1.05),
                 (5.05, 5.0, 0.9, 1.05), (6.45, 5.0, 0.9, 1.05)]
        styles = ["plain", "board", "plain", "net", "plain", "plain", "plain", "plain", "board", "blind"]
        wall(x0, z0, w, h, holes + [(3.5, 0.0, 2.2, 3.1)], m)
        for (a, b, c, d), s in zip(holes, styles):
            window(front, x0, z0, a, b, c, d, s, m, (118, 108, 96), (70, 74, 70), 2, 0.55)
        shutter_door(x0, z0, 3.5, 2.2, 3.1, m)
        for x in (0.12, 3.05, 6.0, 7.62):
            box(x0 + x, z0, x0 + x + 0.16, z0 + h, -0.07, 0.0, m)
    elif index == 4:    # a low grey-white cottage with an air unit
        w, h = 6.2, 4.9
        m = textured("plastered_wall_04", 3.0, 0.92, 0.4, (0.9, 0.9, 0.87))
        holes = [(0.6, 0.9, 1.6, 1.15), (4.35, 0.9, 1.2, 1.15), (0.9, 3.05, 1.0, 1.1), (4.3, 3.05, 1.0, 1.1)]
        styles = ["net", "curtain", "half", "plain"]
        wall(x0, z0, w, h, holes + [(2.75, 0.0, 1.0, 2.2)], m)
        for (a, b, c, d), s in zip(holes, styles):
            window(front, x0, z0, a, b, c, d, s, m, (120, 118, 110), BROWN, 2 if c > 1.4 else 1, 0.0)
        door(front, x0, z0, 2.75, 1.0, 2.2, (70, 82, 96), m, False)
        box(x0 + 2.6, z0 + 3.1, x0 + 3.5, z0 + 3.7, -0.3, 0.0, flat((158, 158, 150), 0.5))
        for k in range(6):
            box(x0 + 2.66, z0 + 3.16 + k * 0.085, x0 + 3.14, z0 + 3.19 + k * 0.085, -0.31, -0.3, flat((66, 68, 68)))
    elif index == 5:    # a shut shop under brown brick
        w, h = 7.6, 6.1
        m = textured("worn_brick_wall", 2.4, 1.0, 0.55, (0.95, 0.9, 0.84))
        holes = [(0.8, 3.7, 1.0, 1.5), (2.6, 3.7, 1.0, 1.5), (4.4, 3.7, 1.0, 1.5), (6.0, 3.7, 0.9, 1.5)]
        styles = ["curtain", "plain", "blind", "half"]
        wall(x0, z0, w, h, holes + [(0.55, 0.0, 4.1, 2.5), (5.6, 0.0, 1.1, 2.55)], m)
        for (a, b, c, d), s in zip(holes, styles):
            window(front, x0, z0, a, b, c, d, s, m, (158, 150, 134), (176, 170, 154))
        shutter_door(x0, z0, 0.55, 4.1, 2.5, m)
        door(front, x0, z0, 5.6, 1.1, 2.55, (66, 50, 42), m)
        box(x0 + 0.3, z0 + 2.82, x0 + 4.9, z0 + 3.3, -0.07, 0.0, textured("weathered_planks", 2.0, 0.6, 0.4, (0.6, 0.72, 0.7)))
    elif index == 6:    # slate-blue paint gone chalky, bars below
        w, h = 6.4, 5.8
        m = textured("painted_plaster_wall", 2.6, 0.72, 0.45, (0.78, 0.86, 0.9))
        holes = [(0.7, 1.0, 1.05, 1.2), (4.6, 1.0, 1.05, 1.2), (0.7, 3.5, 1.05, 1.45), (2.7, 3.5, 1.05, 1.45), (4.6, 3.5, 1.05, 1.45)]
        styles = ["bars", "bars", "half", "open", "net"]
        wall(x0, z0, w, h, holes + [(2.65, 0.0, 1.1, 2.45)], m)
        for (a, b, c, d), s in zip(holes, styles):
            window(front, x0, z0, a, b, c, d, s, m, (146, 142, 132), (190, 188, 178))
        door(front, x0, z0, 2.65, 1.1, 2.45, (60, 64, 66), m)
        box(x0, z0, x0 + w, z0 + 0.8, -0.035, 0.0, textured("dirty_concrete", 2.0, 0.6))
    else:               # a blind side wall: old brick, patched, a painted-out board, one small window
        w, h = 5.4, 5.2
        m = textured("worn_brick_wall", 2.6, 0.82, 0.62)
        wall(x0, z0, w, h, [(3.6, 3.3, 0.75, 0.9)], m)
        window(front, x0, z0, 3.6, 3.3, 0.75, 0.9, "net", m, (130, 122, 108), (170, 164, 150), 0, 0.0)
        rect(x0 + 0.6, z0 + 2.4, x0 + 2.9, z0 + 3.9, -0.006, textured("painted_plaster_wall", 2.0, 0.8, 0.25, (0.95, 0.9, 0.8)))
        patch = textured("worn_plaster_wall", 2.5, 0.9, 0.4)
        quad([(x0 + px, -0.008, z0 + pz) for px, pz in
              [(3.1, 0.0), (5.4, 0.0), (5.4, 2.1), (4.7, 1.9), (4.3, 2.4), (3.6, 1.7), (3.3, 0.9)]], patch)
    return w, h, front


dims = []
for i in range(8):
    x0, z0 = (i % 4) * CELL, (1 - i // 4) * CELL
    # Behind everything, so that the edges of a front never fade into nothing in the small copies.
    rect(x0, z0, x0 + CELL, z0 + CELL, 0.5, flat((96, 90, 82)))
    w, h, front = build(i, x0, z0)
    dims.append((w, h))
    tables.append((w, h, front))

camera = bpy.data.cameras.new("c")
camera.type = "ORTHO"
camera.ortho_scale = CELL * 4
cam = bpy.data.objects.new("c", camera)
cam.location = (CELL * 2, -20.0, CELL)
cam.rotation_euler = (math.radians(90), 0, 0)
scene.collection.objects.link(cam)
scene.camera = cam
world = bpy.data.worlds.new("w")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs["Color"].default_value = (0.86, 0.9, 0.96, 1.0)
bg.inputs["Strength"].default_value = 0.8
sun = bpy.data.lights.new("s", "SUN")
sun.energy = 1.6
sun.color = (1.0, 0.93, 0.82)
sun.angle = math.radians(4)
so = bpy.data.objects.new("s", sun)
so.rotation_euler = (math.radians(52), math.radians(-28), 0)
scene.collection.objects.link(so)

scene.render.engine = "CYCLES"
scene.cycles.samples = 12
scene.cycles.use_denoising = True
scene.cycles.max_bounces = 2
scene.render.resolution_x = 4 * int(CELL) * PPM
scene.render.resolution_y = 2 * int(CELL) * PPM
scene.view_settings.view_transform = "Standard"
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = OUT
bpy.ops.render.render(write_still=True)

# ---- weathering ----------------------------------------------------------------------------
img = bpy.data.images.load(OUT)
W, H = img.size
a = np.empty(W * H * 4, np.float32)
img.pixels.foreach_get(a)
a = a.reshape(H, W, 4)          # row 0 is the foot
rng = np.random.default_rng(4)


def noise(h, w, cell_y, cell_x):
    """Smooth blotches: random corners, cells of this many pixels."""
    gy, gx = h // cell_y + 2, w // cell_x + 2
    g = rng.random((gy, gx))
    y = np.arange(h) / cell_y
    x = np.arange(w) / cell_x
    yi, xi = y.astype(int), x.astype(int)
    fy, fx = (y - yi)[:, None], (x - xi)[None, :]
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    return (g[yi][:, xi] * (1 - fy) * (1 - fx) + g[yi + 1][:, xi] * fy * (1 - fx)
            + g[yi][:, xi + 1] * (1 - fy) * fx + g[yi + 1][:, xi + 1] * fy * fx)


soot = np.array([0.46, 0.43, 0.38])
for i, (w, h, front) in enumerate(tables):
    cx, cz = (i % 4) * int(CELL) * PPM, (1 - i // 4) * int(CELL) * PPM
    wp, hp = int(w * PPM), int(h * PPM)
    part = a[cz:cz + hp, cx:cx + wp, :3]
    up = np.arange(hp)[:, None] / PPM
    grime = np.zeros((hp, wp))
    # Under the eaves, ragged.
    grime += np.clip((up - (h - 1.0)) / 1.0, 0, 1) * (0.35 + 0.65 * noise(hp, wp, 90, 14)) * 0.75
    # Splashed foot.
    grime += np.clip((0.75 - up) / 0.75, 0, 1) * (0.3 + 0.7 * noise(hp, wp, 16, 20)) * 0.7
    # Big soft differences over the whole wall.
    grime += (noise(hp, wp, 110, 90) - 0.45) * 0.3
    # Streaks running down from the ends of every sill, and under its middle.
    streak = noise(hp, wp, 70, 3)
    for sx, sz, sw in front:
        top = int(sz * PPM)
        for at, wide, strength in ((sx + 0.04, 0.09, 0.9), (sx + sw - 0.04, 0.09, 0.8), (sx + sw * 0.5, sw * 0.8, 0.35)):
            lo = max(0, top - int(rng.uniform(0.5, 1.3) * PPM))
            xa, xb = max(0, int((at - wide / 2) * PPM)), min(wp, int((at + wide / 2) * PPM))
            if top <= lo or xb <= xa:
                continue
            fall = np.linspace(0.0, 1.0, top - lo)[:, None] ** 1.6
            grime[lo:top, xa:xb] += fall * streak[lo:top, xa:xb] * strength
    grime = np.clip(grime, 0, 0.85)[..., None]
    part *= 1 - grime * (1 - soot)
    # A hair of grain so that nothing is smooth.
    part *= (0.95 + 0.1 * noise(hp, wp, 2, 2))[..., None]

# Lit panes: the warm pixels inside them give their own light.
for ax, az, bx, bz in lit_panes:
    ys, ye = int(az * PPM), int(bz * PPM)
    xs, xe = int(ax * PPM), int(bx * PPM)
    part = a[ys:ye, xs:xe]
    warm = (part[..., 0] > part[..., 2] * 1.45) & (part[..., 0] > 0.35)
    part[..., 3] = np.where(warm, 0.45, 1.0)

out = bpy.data.images.new("o", W, H, alpha=True)
out.pixels.foreach_set(np.clip(a, 0, 1).astype(np.float32).ravel())
out.filepath_raw = OUT
out.file_format = "PNG"
out.save()

with open(TABLE, "w", newline="\n") as f:
    f.write("class_name DrydockHouseFronts\nextends Object\n")
    f.write("## Where things sit on the eight fronts in houses.png. Written by art/horizon/houses.py.\n\n")
    f.write("## Width and height in metres of each front.\nconst SIZES: Array[Vector2] = [%s]\n"
            % ", ".join("Vector2(%.2f, %.2f)" % d for d in dims))
    f.write("## Every sill: left end, height, length.\nconst SILLS := [\n")
    for w, h, front in tables:
        f.write("\t[%s],\n" % ", ".join("Vector3(%.2f, %.2f, %.2f)" % s for s in front))
    f.write("]\n")
