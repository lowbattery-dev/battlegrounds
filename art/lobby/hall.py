"""Lantern's boathouse, the place behind the lobby and every menu page.

Run (through build/heavy.js):
  blender -b --factory-startup -t 2 -P art/lobby/hall.py -- --preview <folder>   two small Cycles pictures
  blender -b --factory-startup -t 2 -P art/lobby/hall.py -- --bake               build, bake, export

Writes game/art/lobby/: hall.glb (geometry), light.png (the baked light of the large surfaces),
hall.json (materials, lamps and places) and tex/ (the surfaces). Light is stored for a white surface,
as sqrt(value / 4). Small things carry their light in their vertex colours."""
import json
import math
import os
import random
import shutil
import subprocess
import sys
import time

import bpy
import numpy as np
from mathutils import Matrix, Vector, noise as Noise

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import (MATERIALS, PH, DOWN, ROOT, arc, box, chain, grid, material, mesh_object, revolve, rope,
                 rope_coil, scan, surface, to_b, tube, bpy_material, box_uv)

OUT = os.path.normpath(os.path.join(HERE, "..", "..", "game", "art", "lobby"))
WATER = -0.22
RANGE = 4.0
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

# Where things are; the game is told the same in hall.json.
SLIP = (-5.6, 1.15, -12.8, -1.25)  # x from, x to, z from, z to
DOOR = (-5.2, 0.9, 4.4, 5.6)  # x from, x to, height of the doorway, height of the window over it
BACK = -12.8
BENCH = (2.35, 0.92, -1.55)
CHART = (-6.25, 0.86, 1.3)
LIGHTHOUSE = (-17.0, 13.0, -205.0)

LAMPS = []  # name, place, colour, watts, radius, whether the game's shader glints with it


def lamp(place, colour, watts, radius=0.05, glint=True):
    LAMPS.append({"at": list(place), "colour": list(colour), "watts": watts, "radius": radius, "glint": glint})


WARM = (1.0, 0.56, 0.24)
AMBER = (1.0, 0.42, 0.12)
DUSK = (0.22, 0.38, 0.85)
COOL = (0.62, 0.8, 1.0)
RED = (1.0, 0.04, 0.02)
GREEN = (0.05, 1.0, 0.35)


def surfaces():
    material("floor", surface("concrete_floor_worn_001"), 3.2, (0.62, 0.64, 0.66))
    material("stone", surface("byzantine_stone_wall"), 2.2, (0.62, 0.62, 0.64))
    material("coping", surface("castle_wall_slates"), 1.6, (0.62, 0.62, 0.62))
    material("bed", surface("gravel_ground_01"), 1.8, (0.55, 0.62, 0.55))
    material("wet_stone", surface("byzantine_stone_wall"), 1.7, (0.5, 0.6, 0.5), rough=0.4)
    material("wood", surface("weathered_planks"), 1.6, (0.72, 0.66, 0.6))
    material("roof", surface("weathered_planks"), 2.4, (0.3, 0.27, 0.25))
    material("door", surface("weathered_planks"), 1.7, (0.3, 0.42, 0.4))
    material("rust", surface("rusty_metal_02"), 1.1, (0.8, 0.76, 0.72), metal=0.5)
    material("steel", surface("rusty_painted_metal"), 1.6, (0.36, 0.42, 0.44), rough=0.8, metal=0.4)
    material("plate", surface("metal_plate_02"), 1.2, (0.6, 0.62, 0.66), metal=0.7)
    material("chain", surface("rusty_metal_02"), 0.6, (0.5, 0.48, 0.45), rough=0.7, metal=0.7)
    material("pipe", surface("rusty_painted_metal"), 0.9, (0.75, 0.62, 0.5), rough=0.7, metal=0.5)
    material("hull", surface("painted_metal_shutter"), 3.0, (0.95, 1.05, 1.15), rough=0.45)
    material("hull_dark", surface("rusty_painted_metal"), 1.4, (0.2, 0.22, 0.24), rough=0.5)
    material("boot", surface("rusty_painted_metal"), 1.4, (0.55, 0.16, 0.1), rough=0.5)
    material("deck", surface("metal_plate_02"), 1.0, (0.32, 0.36, 0.38), metal=0.3)
    material("rope", surface("hessian_230"), 0.18, (1.15, 0.92, 0.62))
    material("canvas", surface("Fabric061"), 0.5, (0.55, 0.6, 0.45))
    material("oilskin", surface("Fabric061"), 0.45, (1.0, 0.62, 0.12), rough=0.45)
    material("oilskin_dark", surface("Fabric061"), 0.45, (0.16, 0.24, 0.2), rough=0.45)
    material("paint_black", tint=(0.02, 0.022, 0.025), rough=0.4)
    material("paint_white", surface("rusty_painted_metal"), 1.0, (1.5, 1.5, 1.45), rough=0.5)
    material("paint_red", surface("rusty_painted_metal"), 1.0, (0.9, 0.14, 0.08), rough=0.45)
    material("pane", tint=(0.012, 0.018, 0.025), rough=0.08, metal=0.0)
    material("pane_lit", tint=(1.0, 0.62, 0.28), emit=0.9, rough=0.1)
    material("bulb", tint=(1.0, 0.66, 0.32), emit=6.0)
    material("bulb_red", tint=(1.0, 0.05, 0.02), emit=4.5)
    material("bulb_green", tint=(0.08, 1.0, 0.4), emit=3.5)
    material("tube_light", tint=(0.7, 0.85, 1.0), emit=2.6)
    material("sign", tint=(1.0, 0.55, 0.16), emit=2.4)
    material("sign_back", surface("weathered_planks"), 1.2, (0.22, 0.2, 0.19))
    material("paper", tint=(0.58, 0.5, 0.34), rough=0.9)
    material("brass", tint=(0.55, 0.36, 0.12), rough=0.35, metal=0.9)
    material("chart", {"albedo": os.path.join(OUT, "tex", "chart.jpg")}, tint=(0.5, 0.48, 0.46), rough=0.8)
    material("photos", {"albedo": os.path.join(OUT, "tex", "photos.jpg")}, rough=0.45)
    material("tideboard", tint=(0.03, 0.04, 0.035), rough=0.35)
    material("chalk", tint=(0.75, 0.75, 0.7), rough=0.9)


# ---------------------------------------------------------------- the hall itself

def floor_and_water_side():
    x0, x1, z0, z1 = SLIP
    for name, a, b in (("apron", (-7.0, z1), (6.5, 8.0)), ("quay_r", (x1, z0), (6.5, z1)), ("quay_l", (-7.0, z0), (x0, z1))):
        grid("floor_" + name, (a[0], 0.0, b[1]), (b[0] - a[0], 0, 0), (0, 0, a[1] - b[1]), 6, 6, "floor", "floor")
    # Coping stones along the edges of the slip, each its own size.
    def coping(at_from, at_to, inward):
        p, q = Vector(at_from), Vector(at_to)
        length, along = (q - p).length, (q - p).normalized()
        d = 0.0
        while d < length - 0.05:
            n = min(random.uniform(0.55, 0.95), length - d)
            c = p + along * (d + n / 2) + Vector(inward) * 0.17
            size = (n - 0.015, 0.14, 0.36) if abs(along.x) > 0.5 else (0.36, 0.14, n - 0.015)
            box("coping", (c.x, -0.045 + random.uniform(-0.006, 0.006), c.z), size, "coping", "arch", bevel=0.018)
            d += n
    coping((x0, 0, z1), (x1, 0, z1), (0, 0, 1))
    coping((x1, 0, z0), (x1, 0, z1 + 0.34), (1, 0, 0))
    coping((x0, 0, z0), (x0, 0, z1 + 0.34), (-1, 0, 0))
    # The walls of the slip and its bed: wet stone, weed-dark, seen through the water.
    deep = 2.0
    grid("slip_near", (x1, -deep, z1), (x0 - x1, 0, 0), (0, deep - 0.11, 0), 30, 8, "wet_stone", "under", 0.03)
    grid("slip_right", (x1, -deep, z0), (0, 0, z1 - z0), (0, deep - 0.11, 0), 40, 8, "wet_stone", "under", 0.03)
    grid("slip_left", (x0, -deep, z1), (0, 0, z0 - z1), (0, deep - 0.11, 0), 40, 8, "wet_stone", "under", 0.03)
    grid("slip_bed", (x0, -deep, z1), (x1 - x0, 0, 0), (0, 0.0, z0 - z1), 24, 40, "bed", "under", 0.05)
    # Steps down into the water, right behind where the soldier stands.
    for k in range(6):
        top = -0.13 - 0.2 * k
        z = z1 - 0.36 * k - 0.18
        box("step%d" % k, (-0.65, top - 0.15, z), (3.55, 0.3, 0.37), "coping", "under", bevel=0.02, cut=0.5)
    # The boat slip's two rails, their sleepers, and a chain from a ring down to the bed.
    for x in (-4.3, -3.1):
        tube("rail", [(x, -0.16, -1.3), (x, -0.32, -2.2), (x, -1.75, -9.5), (x, -1.9, -12.5)], 0.055, "rust", "under", 8)
    for i in range(14):
        z = -1.8 - i * 0.65
        y = -0.34 - (-2.2 - z) * 0.196 if z < -2.2 else -0.28
        box("sleeper", (-3.7, y - 0.1, z), (1.7, 0.09, 0.2), "wood", "under", bevel=0.01)
    chain("chain_water", [(-1.75, 0.05, -1.12), (-1.75, 0.03, -1.32), (-1.78, -0.5, -1.75), (-1.95, -1.1, -2.6),
                          (-2.3, -1.85, -3.4), (-2.9, -1.93, -4.4)], 0.085, "chain", "under")
    revolve("ring", (-1.75, 0.02, -1.08), [(0.07, 0), (0.07, 0.03), (0.035, 0.04), (0.0, 0.04)], "rust", "props", 14)
    # Bollards on the coping, one with a rope made fast to the boat.
    for x, z in ((1.35, -3.4), (1.35, -9.6), (-5.8, -4.0), (-5.8, -9.0)):
        revolve("bollard", (x, 0.0, z), [(0.14, 0), (0.14, 0.04), (0.085, 0.06), (0.07, 0.22), (0.12, 0.28),
                                          (0.11, 0.32), (0.0, 0.33)], "rust", "props", 18)
    rope("moor_a", [(1.35, 0.2, -3.4), (1.1, 0.02, -4.2), (0.3, -0.12, -5.0), (-0.9, 0.35, -5.6), (-1.55, 0.56, -5.9)], 0.028)
    rope("moor_b", [(-5.8, 0.2, -9.0), (-5.0, -0.1, -9.6), (-4.1, 0.45, -10.0)], 0.028)


def walls():
    d0, d1, dh, wh = DOOR
    top = 6.4
    def stone(name, a, width, up, mat="stone", bump=0.03):
        nx, ny = max(int(Vector(width).length / 0.25), 1), max(int(Vector(up).length / 0.25), 1)
        grid(name, a, width, up, nx, ny, mat, "arch", bump)
    stone("back_l", (-7.0, 0, BACK), (d0 + 7.0, 0, 0), (0, top, 0))
    stone("back_r", (d1, 0, BACK), (6.5 - d1, 0, 0), (0, top, 0))
    stone("back_top", (d0, wh, BACK), (d1 - d0, 0, 0), (0, top - wh, 0))
    stone("left", (-7.0, 0, 8.0), (0, 0, BACK - 8.0), (0, top, 0), bump=0.02)
    stone("right", (6.5, 0, BACK), (0, 0, 8.0 - BACK), (0, top, 0), bump=0.02)
    grid("front", (6.5, 0, 8.0), (-13.5, 0, 0), (0, top, 0), 4, 2, "stone", "arch")
    # The deep jambs of the doorway.
    for x, side in ((d0, 1), (d1, -1)):
        box("jamb", (x - side * 0.2, dh / 2, BACK - 0.2), (0.4, dh, 0.5), "coping", "arch", bevel=0.03, cut=0.6)
    # Steel lintel and the window over the door, whose bars cut the lighthouse beam into slats.
    for y in (dh + 0.08, wh - 0.05):
        box("lintel", ((d0 + d1) / 2, y, BACK), (d1 - d0 + 0.3, 0.2, 0.3), "steel", "arch", bevel=0.01, cut=0.5)
    for i in range(1, 8):
        x = d0 + (d1 - d0) * i / 8
        box("mullion", (x, (dh + wh) / 2, BACK), (0.07, wh - dh, 0.07), "steel", "arch", cut=0.4)
    for i in range(24):
        rivet((d0 + (d1 - d0) * (i + 0.5) / 24, dh + 0.08, BACK + 0.155), (0, 0, 1))
    # The great doors, swung in and standing open.
    for hinge, way in ((d0, 1), (d1, -1)):
        width = (d1 - d0) / 2
        angle = math.radians(78)
        along = Vector((way * math.cos(angle), 0, math.sin(angle)))
        normal = Vector((math.sin(angle) * way, 0, -math.cos(angle)))
        turn = way * angle * -1
        def at(s, y, off=0.0):
            return Vector((hinge, y, BACK)) + along * s + Vector((normal.x * off, 0, normal.z * off))
        planks = 11
        for i in range(planks):
            c = at(width * (i + 0.5) / planks, dh / 2 + 0.02)
            box("plank", tuple(c), (width / planks - 0.012, dh - 0.06, 0.07), "door", "arch", bevel=0.008, turn=turn)
        for y in (0.45, dh / 2, dh - 0.45):
            c = at(width / 2, y, 0.05)
            box("strap", tuple(c), (width - 0.04, 0.13, 0.025), "rust", "arch", bevel=0.005, turn=turn)
            for i in range(12):
                p = at(width * (i + 0.5) / 12, y, 0.068)
                rivet(tuple(p), tuple(normal))
    # A stone pier that carries the oilskins, the rack and a lamp.
    stone("pier_face", (2.95, 0, -6.45), (3.55, 0, 0), (0, 3.3, 0), bump=0.025)
    stone("pier_end", (2.95, 0, -6.9), (0, 0, 0.45), (0, 3.3, 0), bump=0.015)
    box("pier_cap", (4.72, 3.36, -6.66), (3.65, 0.14, 0.58), "coping", "arch", bevel=0.02, cut=0.6)


def rivet(at, out):
    n = Vector(out).normalized()
    side = n.orthogonal().normalized()
    up = n.cross(side)
    verts, faces = [], []
    for ring, (r, h) in enumerate(((0.022, 0.0), (0.017, 0.012))):
        for k in range(8):
            a = k / 8 * math.tau
            verts.append(tuple(Vector(at) + (side * math.cos(a) + up * math.sin(a)) * r + n * h))
    verts.append(tuple(Vector(at) + n * 0.017))
    for k in range(8):
        j = (k + 1) % 8
        faces.append((k, j, 8 + j, 8 + k))
        faces.append((8 + k, 8 + j, 16))
    mesh_object("rivet", verts, faces, "rust", "props", True)


def i_beam(name, a, b, size=0.22):
    """A riveted steel girder from a to b (flanges and web)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    mid = (a + b) / 2
    if abs(d.y) > abs(d.x) + abs(d.z):
        for dz in (-size / 2, size / 2):
            box(name, (mid.x, mid.y, mid.z + dz), (size, d.length, 0.028), "steel", "arch", cut=0.5)
        box(name, tuple(mid), (0.03, d.length, size), "steel", "arch", cut=0.5)
        y = a.y + 0.1
        while y < min(b.y, 3.6):
            for dx in (-size * 0.32, size * 0.32):
                rivet((mid.x + dx, y, mid.z + size / 2 + 0.014), (0, 0, 1))
            y += 0.16
    else:
        length = d.length
        turn = math.atan2(-d.z, d.x)
        for dy in (-size / 2, size / 2):
            box(name, (mid.x, mid.y + dy, mid.z), (length, 0.028, size), "steel", "arch", turn=turn, cut=0.7)
        box(name, tuple(mid), (length, size, 0.03), "steel", "arch", turn=turn, cut=0.7)


def steelwork_and_roof():
    # The far right one stands further out, clear of the sign seen from the first page.
    for x, z in ((2.1, -5.0), (1.35, -10.4), (-6.0, -5.0), (-6.0, -10.4)):
        i_beam("column", (x, 0.0, z), (x, 5.6, z))
        box("foot", (x, 0.02, z), (0.38, 0.04, 0.38), "steel", "props", bevel=0.008, cut=0.15)
    for z in (-10.4, -5.0, 0.4):
        i_beam("tie", (-7.0, 5.6, z), (6.5, 5.6, z), 0.28)
        for x in (-4.6, -0.25, 4.1):
            tube("strut", [(x - 1.5, 5.7, z), (x, 6.35, z), (x + 1.5, 5.7, z)], 0.05, "steel", "arch", 6)
    grid("roof", (-7.0, 6.4, BACK), (13.5, 0, 0), (0, 0, 8.0 - BACK), 14, 20, "roof", "arch")


# ---------------------------------------------------------------- the patrol boat

def boat():
    """A grey patrol boat of eight metres, bow toward the hall, her starboard side showing."""
    made = set(bpy.context.scene.collection.objects)
    length, half = 7.8, 1.22

    def beam(s):
        if s < 0.45:
            return half * (0.86 + 0.14 * math.sin(s / 0.45 * math.pi / 2))
        return half * max(1.0 - ((s - 0.45) / 0.55) ** 2.3, 0.02)

    def sheer(s):
        return 0.66 + 0.42 * max(s - 0.35, 0.0) ** 2 * 2.2

    # Cross sections: from the gunwale down to the keel; z runs from stern (0) to bow.
    rows = 44
    levels = [(1.0, None), (1.015, 0.62), (0.99, 0.34), (0.955, 0.13), (0.94, 0.04), (0.9, -0.08),
              (0.6, -0.34), (0.0, -0.5)]
    for side in (-1, 1):
        verts = []
        for i in range(rows + 1):
            s = i / rows
            for w, y in levels:
                top = sheer(s)
                yy = top if y is None else y * top / 0.72 if y > 0.13 else y
                flare = w * beam(s) * (1.0 - max(s - 0.8, 0) * (0.66 - min(yy, 0.66)) * 2.0)
                z = s * length - length / 2 - max(s - 0.85, 0.0) * (top - yy) * 1.5
                verts.append((side * flare, yy, z))
        n = len(levels)
        for band, mat in ((range(0, 3), "hull"), (range(3, 4), "boot"), (range(4, n - 1), "hull_dark")):
            faces = []
            for i in range(rows):
                for j in band:
                    a, b = i * n + j, (i + 1) * n + j
                    f = (a, b, b + 1, a + 1)
                    faces.append(f if side > 0 else f[::-1])
            mesh_object("hull", verts, faces, mat, "arch", True)
        # Rubbing strake and gunwale.
        tube("strake", [(side * beam(i / 30) * 1.02, sheer(i / 30) * 0.72, i / 30 * length - length / 2) for i in range(31)],
             0.05, "paint_black", "props", 8)
        tube("gunwale", [(side * beam(i / 30), sheer(i / 30) + 0.015, i / 30 * length - length / 2) for i in range(31)],
             0.04, "rust", "props", 8)
        rail = [(side * beam(i / 24) * 0.96, sheer(i / 24) + 0.52, i / 24 * length - length / 2) for i in range(12, 25)]
        tube("rail", rail, 0.018, "plate", "props", 7)
        for i in range(12, 25, 2):
            s = i / 24
            z = s * length - length / 2
            tube("post", [(side * beam(s) * 0.96, sheer(s), z), (side * beam(s) * 0.96, sheer(s) + 0.52, z)], 0.015, "plate", "props", 6)
        for s in (0.2, 0.42, 0.62):
            z = s * length - length / 2
            x = side * (beam(s) * 1.02 + 0.1)
            revolve("fender", (x, 0.02, z), [(0.0, 0), (0.09, 0.03), (0.115, 0.14), (0.115, 0.38), (0.09, 0.5), (0.0, 0.53)],
                    "paint_white" if s == 0.42 else "paint_black", "props", 14)
            tube("lanyard", [(x, 0.54, z), (side * beam(s), sheer(s), z)], 0.008, "rope", "props", 5)
    # The transom and the deck.
    stern = [(w * beam(0) * d, (sheer(0) if y is None else y * sheer(0) / 0.72 if y > 0.13 else y), -length / 2)
             for d in (1, -1) for w, y in (levels if d == 1 else levels[::-1])]
    mesh_object("transom", stern, [tuple(range(len(stern)))], "hull", "arch")
    deck = []
    for i in range(rows + 1):
        s = i / rows
        for k in (-1.0, -0.5, 0.0, 0.5, 1.0):
            deck.append((k * beam(s) * 0.985, sheer(s) - 0.04 + 0.03 * (1 - k * k), s * length - length / 2))
    faces = [(i * 5 + j, (i + 1) * 5 + j, (i + 1) * 5 + j + 1, i * 5 + j + 1) for i in range(rows) for j in range(4)]
    mesh_object("deck", deck, faces, "deck", "arch", True)
    # Wheelhouse: raked front, windows all round (one side lit), roof, mast and lamps.
    base = sheer(0.4) - 0.04

    def house(y0, y1, w0, w1, za0, zb0, za1, zb1, mat, name="house"):
        v = [(-w0, y0, za0), (w0, y0, za0), (w0, y0, zb0), (-w0, y0, zb0),
             (-w1, y1, za1), (w1, y1, za1), (w1, y1, zb1), (-w1, y1, zb1)]
        f = [(4, 5, 1, 0), (5, 6, 2, 1), (6, 7, 3, 2), (7, 4, 0, 3), (7, 6, 5, 4)]
        mesh_object(name, v, f, mat, "arch")

    house(base, base + 0.62, 0.82, 0.8, -1.55, 0.95, -1.55, 0.9, "hull")
    house(base + 0.62, base + 1.14, 0.8, 0.72, -1.5, 0.9, -1.4, 0.5, "hull")
    house(base + 1.14, base + 1.24, 0.82, 0.8, -1.55, 0.72, -1.55, 0.7, "paint_white", "roof_house")

    def pane(corners, mat, flip=False):
        mesh_object("pane", corners, [(3, 2, 1, 0) if flip else (0, 1, 2, 3)], mat, "props")

    def on_front(x, t):
        return (x * (1 - 0.09 * t), base + 0.64 + 0.47 * t, 0.9 - 0.39 * t + 0.012)

    for i, (x0, x1) in enumerate(((-0.72, -0.28), (-0.22, 0.22), (0.28, 0.72))):
        pane([on_front(x0, 0.08), on_front(x1, 0.08), on_front(x1, 0.88), on_front(x0, 0.88)], "pane_lit" if i == 0 else "pane")
    for side in (-1, 1):
        for i, (z0, z1) in enumerate(((-1.38, -0.78), (-0.68, -0.1), (0.0, 0.52))):
            x = side * 0.79
            x2 = side * 0.735
            pane([(x + side * 0.006, base + 0.68, z0), (x + side * 0.006, base + 0.68, z1),
                  (x2 + side * 0.008, base + 1.07, z1 - 0.06), (x2 + side * 0.008, base + 1.07, z0)],
                 "pane_lit" if i == 1 else "pane", side > 0)
    roof = base + 1.24
    tube("mast", [(0, roof, -0.7), (0, roof + 1.15, -0.9)], 0.035, "plate", "props", 8)
    tube("yard", [(-0.55, roof + 0.72, -0.82), (0.55, roof + 0.72, -0.82)], 0.018, "plate", "props", 6)
    box("radar", (0, roof + 0.96, -0.82), (0.62, 0.07, 0.11), "paint_white", "props", bevel=0.02, cut=0.1)
    revolve("dome", (0, roof, 0.15), [(0.17, 0), (0.17, 0.07), (0.11, 0.15), (0.0, 0.17)], "paint_white", "props", 18)
    revolve("search", (0.45, roof, 0.45), [(0.05, 0), (0.035, 0.08), (0.1, 0.1), (0.1, 0.24), (0.0, 0.25)], "plate", "props", 14)
    lens = arc((0.45, roof + 0.17, 0.555), 0.08, 0, math.tau, 14, "xy")[:-1]
    mesh_object("search_lens", lens, [tuple(range(len(lens)))], "pane_lit", "props")
    for side, mat in ((-1, "bulb_green"), (1, "bulb_red")):
        box("navbox", (side * 0.83, roof - 0.13, 0.42), (0.05, 0.12, 0.2), "paint_black", "props", cut=0.08)
        box("nav", (side * 0.875, roof - 0.13, 0.45), (0.05, 0.075, 0.09), mat, "props", bevel=0.012)
    box("mastlamp", (0, roof + 1.19, -0.9), (0.07, 0.09, 0.07), "bulb", "props", bevel=0.015)
    # Deck gear, the lifebuoy on the house and the number on the bow.
    revolve("winch", (0, sheer(0.75) - 0.03, 1.95), [(0.2, 0), (0.17, 0.1), (0.09, 0.14), (0.09, 0.3), (0.13, 0.33), (0.0, 0.34)],
            "rust", "props", 16)
    rope_coil("deck_coil", (0.35, sheer(0.68) - 0.03, 1.4), 0.24, 3.0, 0.022)
    box("hatch", (0, sheer(0.6) + 0.02, 1.25), (0.5, 0.14, 0.45), "plate", "props", bevel=0.02, cut=0.15)
    scan("lifebuoy", (0.845, base + 0.02, -1.18), turn=math.pi / 2, scale=0.82, keep=1500)
    number = text("7", 0.46, "paint_white", "props")
    number.location = to_b(beam(0.74) * 1.0 + 0.012, 0.37, 0.74 * length - length / 2)
    number.rotation_euler = (math.pi / 2, 0, math.radians(90 - 14))
    # Put her in the slip.
    bpy.context.view_layer.update()
    place = Matrix.Translation(to_b(-2.75, WATER, -7.9)) @ Matrix.Rotation(math.radians(17), 4, "Z")
    for o in set(bpy.context.scene.collection.objects) - made:
        o.matrix_world = place @ o.matrix_world
    bpy.context.view_layer.update()
    turn = Matrix.Rotation(math.radians(17), 3, "Z")

    def world(x, y, z):
        p = to_b(-2.75, WATER, -7.9) + turn @ to_b(x, y, z)
        return (p.x, p.z, -p.y)

    lamp(world(1.0, roof - 0.13, 0.55), RED, 6.0)
    lamp(world(-1.0, roof - 0.13, 0.55), GREEN, 5.0)
    lamp(world(0, roof + 1.3, -0.9), WARM, 24.0)
    lamp(world(1.05, base + 0.9, -0.35), AMBER, 9.0)
    # A work light on the foredeck, so that she is seen against the evening.
    lamp(world(1.5, base + 1.5, 1.4), WARM, 34.0)


def text(body, size, mat, group, depth=0.006):
    curve = bpy.data.curves.new("text", "FONT")
    curve.body = body
    curve.size = size
    curve.align_x = "CENTER"
    curve.align_y = "CENTER"
    curve.extrude = depth
    obj = bpy.data.objects.new("text", curve)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(obj)
    bpy.data.objects.remove(obj)
    out = bpy.data.objects.new("letters", me)
    bpy.context.scene.collection.objects.link(out)
    out["group"] = group
    me.materials.append(bpy_material(mat))
    box_uv(out, 1.0)
    return out


# ---------------------------------------------------------------- what stands about

def cage_lamp(at, out, colour=WARM, watts=60.0, bulb="bulb"):
    """A bulkhead lamp in a wire cage on a wall or girder; "out" points away from it."""
    n = Vector(out).normalized()
    side = n.cross(Vector((0, 1, 0))).normalized()
    at = Vector(at)
    yaw = math.atan2(n.x, n.z)
    box("lampbase", tuple(at + n * 0.02), (0.17, 0.25, 0.05), "rust", "props", bevel=0.015, turn=yaw, cut=0.1)
    c = at + n * 0.095
    for y, r in ((-0.1, 0.035), (-0.075, 0.065), (0.0, 0.075), (0.07, 0.068), (0.1, 0.045)):
        ring = [c + Vector((0, y, 0)) + (side * math.cos(a) + n * math.sin(a)) * r for a in
                (k / 16 * math.tau for k in range(16))]
        tube("cage", ring, 0.0045, "rust", "glass", 5, closed=True)
    for k in range(7):
        a = k / 6 * math.pi
        d = side * math.cos(a) + n * math.sin(a)
        tube("cagebar", [c + Vector((0, -0.105, 0)) + d * 0.02, c + Vector((0, -0.07, 0)) + d * 0.068,
                         c + Vector((0, 0.0, 0)) + d * 0.078, c + Vector((0, 0.075, 0)) + d * 0.069,
                         c + Vector((0, 0.11, 0)) + d * 0.03], 0.0045, "rust", "glass", 5)
    revolve("bulb", tuple(c + Vector((0, -0.065, 0))), [(0.0, 0), (0.032, 0.015), (0.042, 0.065), (0.03, 0.12),
                                                        (0.02, 0.14)], bulb, "glass", 14)
    lamp(tuple(at + n * 0.2), colour, watts, 0.04)


def coat(at, mat, yaw=0.0, length=1.15, seed=1):
    """An oilskin on its hook: shoulders, folds that deepen downward, sleeves and hood."""
    rnd = random.Random(seed)
    at = Vector(at)
    turn = Matrix.Rotation(yaw, 3, "Y")
    rows, around = 26, 40
    verts, faces = [], []
    phase = rnd.uniform(0, 6)
    for j in range(rows + 1):
        t = j / rows
        y = -t * length
        wide = 0.06 + 0.2 * min(t / 0.13, 1.0) ** 0.6 + 0.05 * t
        deep = 0.035 + 0.075 * min(t / 0.2, 1.0) + 0.02 * t
        for k in range(around):
            a = k / around * math.tau
            fold = 1.0 + (0.3 * math.sin(a * 6 + phase + t * 2.0) + 0.16 * math.sin(a * 11 - t * 5.0)) * min(t * 1.4, 1.0)
            x = math.cos(a) * wide * (1.0 + (fold - 1.0) * 0.3)
            z = math.sin(a) * deep * fold + deep
            if abs(x) < 0.015 and z > deep:
                z -= 0.02
            p = turn @ Vector((x, y + Noise.noise(Vector((a * 2, t * 3, seed))) * 0.02 * t, z))
            verts.append(tuple(at + p))
    for j in range(rows):
        for k in range(around):
            a, b = j * around + k, j * around + (k + 1) % around
            faces.append((a, b, b + around, a + around))
    mesh_object("coat", verts, faces, mat, "props", True)
    for side in (-1, 1):
        line, radii = [], []
        for i in range(14):
            t = i / 13
            p = Vector((side * (0.21 + 0.07 * math.sin(t * 2.4)), -0.1 - t * 0.66, 0.1 + 0.05 * math.sin(t * 3.0)))
            line.append(tuple(at + turn @ p))
            radii.append(0.085 - 0.03 * t + 0.012 * math.sin(t * 17 + seed))
        tube("sleeve", line, 0.07, mat, "props", 14, radii=radii)
    revolve("hood", tuple(at + turn @ Vector((0, -0.2, 0.17))), [(0.0, 0), (0.08, 0.02), (0.125, 0.09), (0.11, 0.18),
                                                                 (0.05, 0.23), (0.0, 0.24)], mat, "props", 18)
    box("hook", tuple(at + turn @ Vector((0, 0.04, 0.05))), (0.03, 0.04, 0.12), "brass", "props", bevel=0.008)


def bench():
    bx, by, bz = BENCH
    for i in range(5):
        box("top%d" % i, (bx, by - 0.03, bz - 0.3 + i * 0.15), (1.9, 0.06, 0.144), "wood", "arch", bevel=0.008, cut=0.6)
    for dx in (-0.88, 0.88):
        for dz in (-0.32, 0.32):
            box("leg", (bx + dx, (by - 0.06) / 2, bz + dz), (0.07, by - 0.06, 0.07), "steel", "props", bevel=0.008, cut=0.2)
    box("shelf_low", (bx, 0.28, bz), (1.8, 0.035, 0.66), "wood", "arch", bevel=0.006, cut=0.6)
    box("apron_front", (bx, by - 0.12, bz + 0.34), (1.86, 0.11, 0.025), "steel", "arch", cut=0.6)
    lamp_obj = scan("desk_lamp_arm_01", (bx + 0.62, by, bz - 0.2), turn=math.radians(-55), keep=3500)
    lamp((bx + 0.33, by + 0.42, bz - 0.06), WARM, 30.0, 0.06)
    scan("ammo_box", (bx - 0.68, by, bz - 0.14), turn=0.35, keep=1800)
    scan("ammo_box", (bx - 0.66, by + 0.17, bz - 0.14), turn=0.2, scale=0.9, keep=1500)
    scan("vintage_radio_transceiver", (bx + 0.1, by, bz - 0.19), turn=-0.12, scale=0.75, keep=5000)
    scan("metal_toolbox", (bx - 0.3, 0.3, bz), turn=0.2, keep=2500)
    scan("ammo_box", (bx + 0.45, 0.3, bz + 0.05), turn=1.4, keep=1200)
    rope_coil("bench_coil", (bx + 0.7, by, bz + 0.16), 0.14, 4.0, 0.013)
    # A rolled chart, a spanner, a hammer, a screwdriver and spent cases.
    tube("roll", [(bx - 0.5, by + 0.035, bz + 0.2), (bx + 0.05, by + 0.035, bz + 0.12)], 0.034, "paper", "props", 14)
    tube("tie", [(bx - 0.24, by + 0.035, bz + 0.162), (bx - 0.21, by + 0.035, bz + 0.158)], 0.037, "paint_red", "props", 14)
    tube("spanner", [(bx + 0.18, by + 0.01, bz + 0.26), (bx + 0.42, by + 0.01, bz + 0.2)], 0.01, "plate", "props", 8)
    for p in ((bx + 0.18, by + 0.012, bz + 0.26), (bx + 0.42, by + 0.012, bz + 0.2)):
        tube("jaw", arc(p, 0.026, 0.5, 5.5, 10, "xz"), 0.009, "plate", "props", 6)
    tube("haft", [(bx - 0.1, by + 0.018, bz + 0.28), (bx - 0.36, by + 0.018, bz + 0.3)], 0.016, "wood", "props", 10)
    box("head", (bx - 0.37, by + 0.025, bz + 0.3), (0.04, 0.045, 0.12), "chain", "props", bevel=0.008)
    for i in range(14):
        x, z = bx - 0.15 + random.uniform(-0.12, 0.12), bz + 0.05 + random.uniform(-0.06, 0.08)
        a = random.uniform(0, math.tau)
        tube("case", [(x, by + 0.006, z), (x + math.cos(a) * 0.04, by + 0.006, z + math.sin(a) * 0.04)], 0.0055, "brass", "props", 7)


def stove_and_pipes():
    sx, sz = 2.3, -3.6
    scan("barrel_stove", (sx, 0, sz), turn=math.radians(20), keep=5000)
    scan("vintage_electric_kettle", (sx - 0.06, 0.9, sz + 0.02), turn=math.radians(200), keep=4000)
    lamp((sx - 0.1, 0.32, sz + 0.42), (1.0, 0.3, 0.05), 14.0, 0.08)
    tube("flue", [(sx + 0.12, 0.86, sz - 0.1), (sx + 0.14, 2.2, sz - 0.12), (sx + 0.5, 2.6, sz - 0.2),
                  (sx + 0.55, 5.8, sz - 0.2)], 0.075, "rust", "props", 16)
    # The heating pipe with its valve, where the steam comes out.
    tube("heat", [(1.8, 0.0, -4.55), (1.8, 1.42, -4.55), (1.95, 1.56, -4.55), (2.9, 1.56, -5.6), (3.0, 1.56, -6.3),
                  (6.45, 1.56, -6.3)], 0.055, "pipe", "props", 14)
    for y in (0.35, 1.3):
        revolve("flange", (1.8, y, -4.55), [(0.0, 0), (0.085, 0), (0.085, 0.035), (0.0, 0.035)], "rust", "props", 16)
    tube("stem", [(1.8, 1.0, -4.55), (1.62, 1.0, -4.43)], 0.022, "rust", "props", 10)
    wheel = Vector((1.62, 1.0, -4.43))
    n = Vector((-0.83, 0, 0.55)).normalized()
    side = n.cross(Vector((0, 1, 0))).normalized()
    ring = [wheel + (side * math.cos(k / 20 * math.tau) + Vector((0, 1, 0)) * math.sin(k / 20 * math.tau)) * 0.09 for k in range(20)]
    tube("wheel", ring, 0.012, "paint_red", "props", 8, closed=True)
    for k in range(3):
        a = k / 3 * math.pi
        d = (side * math.cos(a) + Vector((0, 1, 0)) * math.sin(a)) * 0.09
        tube("spoke", [wheel - d, wheel + d], 0.007, "paint_red", "props", 6)
    tube("gauge_stem", [(1.8, 1.42, -4.55), (1.72, 1.66, -4.49)], 0.014, "brass", "props", 8)
    revolve("gauge", (1.72, 1.62, -4.47), [(0.0, 0), (0.06, 0.01), (0.06, 0.07), (0.0, 0.08)], "brass", "props", 16)
    for y in (2.9, 3.15):
        tube("run", [(6.45, y, -6.25), (1.7, y, -6.25), (1.55, y, -6.4), (1.55, y, -12.7)], 0.04, "pipe", "props", 10)


def pier_things():
    z = -6.42
    box("hookrail", (3.55, 2.02, z + 0.01), (1.15, 0.09, 0.04), "wood", "props", bevel=0.008, cut=0.15)
    coat((3.25, 1.92, z + 0.03), "oilskin", 0.0, 1.15, 3)
    coat((3.86, 1.9, z + 0.03), "oilskin_dark", 0.12, 1.05, 8)
    for x, s in ((3.2, 0), (3.42, 1), (3.82, 0), (4.02, 1)):
        revolve("boot", (x, 0.0, z + 0.22), [(0.0, 0.0), (0.075, 0.0), (0.07, 0.08), (0.055, 0.16), (0.062, 0.36), (0.072, 0.38),
                                           (0.05, 0.37)], "paint_black", "props", 14)
        box("toe", (x, 0.035, z + 0.31), (0.11, 0.07, 0.14), "paint_black", "props", bevel=0.03, cut=0.05)
    # Our guns hang on this rack; the game puts them on the pegs.
    box("rack_back", (4.9, 1.55, z + 0.02), (1.5, 1.3, 0.04), "wood", "arch", bevel=0.01, cut=0.4)
    for y in (1.1, 1.5, 1.9):
        for x in (4.45, 5.2):
            tube("peg", [(x, y, z + 0.04), (x, y, z + 0.14), (x, y + 0.035, z + 0.15)], 0.012, "brass", "props", 8)
    scan("lifebuoy", (4.9, 2.35, z + 0.02), keep=2500)
    cage_lamp((3.55, 2.55, z), (0, 0, 1), WARM, 55.0)
    cage_lamp((5.85, 2.55, z), (0, 0, 1), WARM, 30.0)
    scan("wooden_military_crate", (4.9, 0, z + 0.45), turn=0.06, keep=4000)
    scan("metal_jerrycan_green", (5.85, 0, z + 0.3), turn=0.4, keep=1800)
    scan("life_jacket", (5.9, 0.55, z + 0.06), scale=0.9, keep=1800)


def tide_board():
    """Chalked tide times on a black board by the door."""
    x, y, z = 1.95, 1.75, BACK + 0.06
    box("board", (x, y, z), (0.95, 1.2, 0.05), "tideboard", "arch", cut=0.4)
    for dx, size in ((-0.51, (0.07, 1.3, 0.08)), (0.51, (0.07, 1.3, 0.08))):
        box("frame", (x + dx, y, z), size, "wood", "props", bevel=0.01, cut=0.3)
    for dy in (-0.63, 0.63):
        box("frame", (x, y + dy, z), (1.09, 0.07, 0.08), "wood", "props", bevel=0.01, cut=0.3)
    for i, line in enumerate(("TIDES", "HIGH  05.12", "LOW   11.40", "HIGH  17.36", "LOW   23.55", "WIND  SW 6")):
        t = text(line, 0.14 if i == 0 else 0.1, "chalk", "props", 0.001)
        t.location = to_b(x, y + 0.42 - i * 0.17, z + 0.028)
        t.rotation_euler = (math.pi / 2, 0, 0)


def lantern_sign():
    """Lantern's sign: a storm lantern drawn in light over the name."""
    x, y, z = 2.9, 3.3, BACK + 0.09
    box("plate", (x, y - 0.05, z - 0.04), (2.2, 1.85, 0.05), "sign_back", "arch", bevel=0.015, cut=0.5)
    def line(points, r=0.025, closed=False):
        tube("neon", [(x + px, y + py, z + 0.02) for px, py in points], r, "sign", "glass", 8, closed=closed)
    line([(-0.2, -0.02), (0.2, -0.02), (0.2, 0.07), (-0.2, 0.07)], closed=True)
    line([(-0.14, 0.07), (-0.19, 0.22), (-0.17, 0.4), (-0.11, 0.52)])
    line([(0.14, 0.07), (0.19, 0.22), (0.17, 0.4), (0.11, 0.52)])
    line([(-0.2, 0.52), (0.2, 0.52), (0.11, 0.64), (-0.11, 0.64)], closed=True)
    line([(math.cos(a) * 0.19, 0.64 + math.sin(a) * 0.14) for a in (math.pi * k / 10 for k in range(11))], 0.017)
    line([(0.0, 0.12), (-0.055, 0.22), (0.0, 0.4), (0.055, 0.22)], 0.02, True)
    for a in (-0.35, 0.05, 0.45):
        for side in (-1, 1):
            line([(side * 0.3 * math.cos(a), 0.3 + 0.3 * math.sin(a)), (side * 0.52 * math.cos(a), 0.3 + 0.52 * math.sin(a))], 0.016)
    name = text("LANTERN", 0.43, "sign", "glass", 0.012)
    name.location = to_b(x, y - 0.5, z + 0.02)
    name.rotation_euler = (math.pi / 2, 0, 0)
    lamp((x, y, z + 0.35), AMBER, 55.0, 0.4)


def chart_table():
    cx, cy, cz = CHART
    box("table", (cx, cy - 0.04, cz), (1.35, 0.07, 1.0), "wood", "arch", bevel=0.012, cut=0.4)
    for dx in (-0.6, 0.6):
        for dz in (-0.42, 0.42):
            box("tleg", (cx + dx, (cy - 0.07) / 2, cz + dz), (0.08, cy - 0.07, 0.08), "wood", "props", bevel=0.01, cut=0.2)
    y = cy - 0.003
    mesh_object("chart_sheet", [(cx - 0.52, y, cz - 0.38), (cx + 0.5, y, cz - 0.36), (cx + 0.49, y, cz + 0.37),
                                (cx - 0.53, y, cz + 0.36)], [(3, 2, 1, 0)], "chart", "arch",
                uvs=[(0, 1), (1, 1), (1, 0), (0, 0)])
    for i, (px, pz, turn) in enumerate(((-0.42, -0.24, 0.12), (-0.16, 0.2, -0.2), (0.12, -0.2, 0.06), (0.3, 0.14, 0.25),
                                        (-0.4, 0.19, -0.05))):
        c, s = math.cos(turn), math.sin(turn)
        def p(a, b):
            return (cx + px + a * c - b * s, y + 0.004 + i * 0.0006, cz + pz + a * s + b * c)
        mesh_object("photo", [p(-0.085, -0.065), p(0.085, -0.065), p(0.085, 0.065), p(-0.085, 0.065)], [(3, 2, 1, 0)],
                    "photos", "props", uvs=[(i / 5, 1), ((i + 1) / 5, 1), ((i + 1) / 5, 0), (i / 5, 0)])
        revolve("pin", (cx + px, y + 0.004, cz + pz - 0.04), [(0.004, 0), (0.004, 0.012), (0.012, 0.015), (0.009, 0.026),
                                                               (0.0, 0.028)], "paint_red" if i % 2 == 0 else "brass", "props", 10)
    scan("Lantern_01", (cx + 0.5, cy, cz - 0.3), turn=0.4, keep=4000)
    lamp((cx + 0.38, cy + 0.36, cz - 0.1), WARM, 16.0, 0.05)
    tube("dividers", [(cx + 0.06, y + 0.012, cz + 0.24), (cx + 0.24, y + 0.012, cz + 0.02), (cx + 0.19, y + 0.012, cz + 0.27)],
         0.006, "brass", "props", 8)
    tube("pencil", [(cx - 0.05, y + 0.012, cz + 0.33), (cx - 0.24, y + 0.012, cz + 0.29)], 0.006, "paint_red", "props", 7)
    cage_lamp((-6.97, 2.2, 0.7), (1, 0, 0), WARM, 40.0)
    scan("vintage_radio_transceiver", (cx - 0.35, cy, cz - 0.36), turn=0.25, scale=0.6, keep=3000)


def quays():
    # Right quay: crates, drums, gas, the compressor far back.
    scan("wooden_crate_01", (2.95, 0, -4.9), turn=0.5, keep=2500)
    scan("wooden_military_crate", (3.6, 0, -2.6), turn=-1.35, keep=3500)
    scan("ammo_box", (3.55, 0.42, -2.55), turn=-1.0, keep=1200)
    scan("propane_tank", (2.95, 0, -3.95), keep=2000)
    scan("barrel_03", (4.6, 0, -4.4), keep=1500)
    scan("barrel_03", (5.3, 0, -4.9), turn=1.7, keep=1500)
    scan("old_military_compressor", (3.6, 0, -10.6), turn=-0.7, keep=8000)
    scan("barrel_03", (2.3, 0, -12.0), turn=0.6, keep=1000)
    scan("barrel_03", (5.9, 0, -11.6), turn=2.6, keep=1000)
    scan("wooden_crate_01", (2.1, 0, -9.2), turn=-0.3, keep=1800)
    rope_coil("quay_coil", (1.95, 0, -2.75), 0.27, 4.5, 0.026)
    # Left quay and wall.
    scan("ocean_buoy", (-6.4, 0, -11.2), turn=0.5, keep=3000)
    scan("barrel_03", (-6.5, 0, -7.6), keep=1000)
    scan("wooden_military_crate", (-6.45, 0, -5.6), turn=1.62, keep=3000)
    scan("lifebuoy", (-6.93, 1.45, -3.0), turn=math.pi / 2, keep=2000)
    rope_coil("left_coil", (-6.3, 0, -2.2), 0.3, 4.0, 0.028)
    # Old tyres hung as fenders along the slip.
    for x, z, t in ((1.1, -5.9, 1), (1.1, -8.4, 1), (-5.55, -6.0, -1), (-5.55, -8.4, -1), (-5.55, -11.0, -1)):
        tyre = scan("old_tyre", (x, -0.45, z), turn=math.pi / 2, scale=0.75, keep=1500)
        tube("tyre_rope", [(x, 0.0, z), (x + 0.12 * t, 0.05, z)], 0.012, "rope", "props", 6)
    # Lamps: on the walls, on the girders, a red one by the door, a tube far back, one overhead.
    cage_lamp((2.1, 2.4, -4.87), (0, 0, 1), WARM, 65.0)
    cage_lamp((-6.96, 2.5, -4.6), (1, 0, 0), WARM, 70.0)
    cage_lamp((-6.96, 2.5, -9.8), (1, 0, 0), WARM, 70.0)
    cage_lamp((6.46, 2.5, -9.0), (-1, 0, 0), WARM, 40.0)
    cage_lamp((1.28, 2.55, BACK + 0.02), (0, 0, 1), RED, 22.0, "bulb_red")
    cage_lamp((-6.2, 2.7, BACK + 0.02), (0, 0, 1), WARM, 35.0)
    box("tube_body", (5.1, 4.3, BACK + 0.06), (1.5, 0.11, 0.09), "paint_white", "props", bevel=0.015, cut=0.2)
    tube("tube", [(4.4, 4.23, BACK + 0.13), (5.8, 4.23, BACK + 0.13)], 0.026, "tube_light", "glass", 10)
    lamp((5.1, 4.12, BACK + 0.4), COOL, 60.0, 0.5)
    scan("caged_hanging_light", (BENCH[0] + 0.1, 2.75, BENCH[2] - 0.05), turn=0.0, keep=4000)
    lamp((BENCH[0] + 0.1, 2.62, BENCH[2] - 0.05), WARM, 45.0, 0.25)
    # Near the camera: a block and hook on a chain, large and soft at the edge of the first page.
    chain("fore_chain", [(0.0, 3.2, 3.25), (0.0, 1.68, 3.25)], 0.075, "chain", "fore")
    box("block", (0.0, 1.62, 3.25), (0.075, 0.12, 0.045), "rust", "fore", bevel=0.02, cut=0.05)
    tube("fore_hook", [(0.0, 1.57, 3.25), (0.0, 1.5, 3.25)] + arc((-0.028, 1.5, 3.25), 0.028, 0, -4.2, 10, "xy"),
         0.011, "rust", "fore", 8)


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    surfaces()
    floor_and_water_side()
    walls()
    steelwork_and_roof()
    boat()
    bench()
    stove_and_pipes()
    pier_things()
    tide_board()
    lantern_sign()
    chart_table()
    quays()


# ---------------------------------------------------------------- light

def lights():
    scene = bpy.context.scene
    world = bpy.data.worlds.new("dusk")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (*DUSK, 1.0)
    bg.inputs["Strength"].default_value = 0.6
    for i, row in enumerate(LAMPS):
        light = bpy.data.lights.new("lamp%d" % i, "POINT")
        light.color = row["colour"]
        light.energy = row["watts"]
        light.shadow_soft_size = row["radius"]
        obj = bpy.data.objects.new(light.name, light)
        obj.location = to_b(row["at"])
        scene.collection.objects.link(obj)

    def area(name, place, size, colour, watts, aim):
        light = bpy.data.lights.new(name, "AREA")
        light.shape = "RECTANGLE"
        light.size, light.size_y = size
        light.color = colour
        light.energy = watts
        obj = bpy.data.objects.new(name, light)
        obj.location = to_b(place)
        obj.rotation_euler = (to_b(aim) - to_b(place)).to_track_quat("-Z", "Y").to_euler()
        obj.visible_camera = False
        scene.collection.objects.link(obj)

    # The evening sky through the doorway and its window, and a faint share from roof lights.
    area("door_sky", (-2.15, 2.6, BACK - 1.2), (6.4, 4.6), DUSK, 420.0, (-2.15, 0.6, -4.0))
    area("sky_high", (-2.15, 5.4, BACK - 0.6), (6.0, 1.2), (0.3, 0.46, 0.9), 90.0, (-1.0, 0.0, -6.0))
    area("fill", (-1.0, 6.2, 1.0), (7.0, 6.0), (0.4, 0.52, 0.8), 45.0, (-1.0, 0.0, 0.0))


# ---------------------------------------------------------------- output

def join(group):
    objs = [o for o in bpy.context.scene.collection.objects if o.type == "MESH" and o.get("group") == group]
    if not objs:
        return None
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = group
    obj.data.name = group
    return obj


def cycles(samples):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.max_bounces = 3
    scene.cycles.diffuse_bounces = 3
    scene.cycles.glossy_bounces = 1
    scene.cycles.transparent_max_bounces = 4
    scene.cycles.sample_clamp_indirect = 4.0
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.adaptive_threshold = 0.02


def preview(folder):
    """Two small pictures from about where the game's camera stands."""
    lights()
    cycles(24)
    scene = bpy.context.scene
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = 960, 540
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.exposure = 0.3
    cam = bpy.data.cameras.new("cam")
    cam.sensor_fit = "VERTICAL"
    obj = bpy.data.objects.new("cam", cam)
    scene.collection.objects.link(obj)
    scene.camera = obj
    bpy.data.objects.new("x", None)
    for name, place, aim, fov in (("main", (-0.7, 1.3, 4.7), (-0.7, 0.98, 0.0), 30), ("wide", (-3.0, 2.6, 6.5), (0.0, 0.8, -6.0), 50)):
        cam.angle_y = math.radians(fov)
        obj.location = to_b(place)
        obj.rotation_euler = (to_b(aim) - to_b(place)).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = folder + "/pre_" + name + ".png"
        bpy.ops.render.render(write_still=True)


def bake_lightmap(objs, size, samples):
    image = bpy.data.images.new("light", size, size, alpha=False, float_buffer=True)
    for o in objs:
        for mat in o.data.materials:
            nodes = mat.node_tree.nodes
            node = nodes.get("bake") or nodes.new("ShaderNodeTexImage")
            node.name = "bake"
            node.image = image
            nodes.active = node
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
        o.data.uv_layers.active = o.data.uv_layers["Light"]
    bpy.context.view_layer.objects.active = objs[0]
    cycles(samples)
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, margin=6, use_clear=True)
    px = np.empty(size * size * 4, dtype=np.float32)
    image.pixels.foreach_get(px)
    return image, px.reshape(size, size, 4)


def unwrap(objs, margin):
    """One shared second set of coordinates for these objects, without overlaps."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
        layer = o.data.uv_layers.get("Light") or o.data.uv_layers.new(name="Light")
        o.data.uv_layers.active = layer
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=margin, area_weight=0.0, correct_aspect=True,
                             scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")


def denoise(image, size):
    """Intel's denoiser from the compositor, over the baked light."""
    scene = bpy.context.scene
    tree = bpy.data.node_groups.new("clean", "CompositorNodeTree")
    scene.compositing_node_group = tree
    tree.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    source = tree.nodes.new("CompositorNodeImage")
    source.image = image
    clean = tree.nodes.new("CompositorNodeDenoise")
    out = tree.nodes.new("NodeGroupOutput")
    tree.links.new(source.outputs[0], clean.inputs[0])
    tree.links.new(clean.outputs[0], out.inputs[0])
    scene.render.resolution_x, scene.render.resolution_y = size, size
    scene.render.resolution_percentage = 100
    if scene.camera is None:
        cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
        scene.collection.objects.link(cam)
        scene.camera = cam
    # An empty view layer would still be rendered: keep it cheap.
    scene.cycles.samples = 1
    path = os.path.join(bpy.app.tempdir, "clean.exr")
    scene.render.image_settings.file_format = "OPEN_EXR"
    scene.render.image_settings.color_depth = "16"
    scene.view_settings.view_transform = "Standard"
    for o in scene.collection.objects:
        o.hide_render = o.type == "MESH"
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    for o in scene.collection.objects:
        o.hide_render = False
    scene.compositing_node_group = None
    result = bpy.data.images.load(path)
    px = np.empty(size * size * 4, dtype=np.float32)
    result.pixels.foreach_get(px)
    return px.reshape(size, size, 4)


def save_png(path, rgb):
    """8-bit PNG of values already in 0..1, written without any colour management."""
    import struct
    import zlib
    h, w, _ = rgb.shape
    data = (np.clip(rgb, 0, 1) * 255.0 + 0.5).astype(np.uint8)[::-1]
    raw = np.empty((h, w * 3 + 1), dtype=np.uint8)
    raw[:, 0] = 1
    flat = data.reshape(h, w * 3)
    raw[:, 1:4] = flat[:, 0:3]
    raw[:, 4:] = flat[:, 3:] - flat[:, :-3]

    def chunk(tag, body):
        return struct.pack(">I", len(body)) + tag + body + struct.pack(">I", zlib.crc32(tag + body) & 0xFFFFFFFF)

    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw.tobytes(), 9)) + chunk(b"IEND", b""))


def vertex_light(obj, samples):
    me = obj.data
    colours = me.color_attributes.new("light", "FLOAT_COLOR", "CORNER")
    me.color_attributes.active_color = colours
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    cycles(samples)
    bpy.context.scene.cycles.use_adaptive_sampling = False
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, target="VERTEX_COLORS")
    colours = me.color_attributes["light"]
    n = len(colours.data)
    px = np.empty(n * 4, dtype=np.float32)
    colours.data.foreach_get("color", px)
    px = px.reshape(n, 4)
    px[:, :3] = np.sqrt(np.clip(px[:, :3] / RANGE, 0, 1))
    px[:, 3] = 1.0
    colours.data.foreach_set("color", px.ravel())


def textures():
    """Copy every picture the materials use into the game, small enough for the budget."""
    tex = os.path.join(OUT, "tex")
    os.makedirs(tex, exist_ok=True)
    used = {m.name for o in bpy.context.scene.collection.objects if o.type == "MESH" for m in o.data.materials}
    table = {}
    for name in sorted(used):
        row = dict(MATERIALS[name])
        for key in ("albedo", "normal", "orm", "rough_map", "glow"):
            path = row.get(key, "")
            if not path:
                row.pop(key, None)
                continue
            if path.startswith(OUT.replace("\\", "/")) or path.startswith(OUT):
                row[key] = os.path.basename(path)
                continue
            stem = os.path.splitext(os.path.basename(path))[0].lower().replace("_1k-jpg", "").replace("_1k", "")
            out = os.path.join(tex, stem + ".jpg")
            large = name in ("floor", "stone") and key != "orm"
            if not os.path.exists(out):
                subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-vf", "scale=%d:-2" % (1024 if large else 512),
                                "-q:v", "4", out], check=True)
            row[key] = stem + ".jpg"
        table[name] = row
    return table


def export(table):
    meta = {"materials": table, "lamps": LAMPS, "water": WATER, "slip": SLIP, "door": DOOR, "back": BACK,
            "bench": BENCH, "chart": CHART, "lighthouse": LIGHTHOUSE, "range": RANGE}
    with open(os.path.join(OUT, "hall.json"), "w") as f:
        json.dump(meta, f, indent=1)
    bpy.ops.object.select_all(action="DESELECT")
    for o in bpy.context.scene.collection.objects:
        if o.type == "MESH":
            o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "hall.glb"), export_format="GLB", use_selection=True,
                              export_image_format="NONE", export_materials="EXPORT", export_vertex_color="ACTIVE",
                              export_all_vertex_colors=False, export_tangents=False, export_cameras=False,
                              export_lights=False, export_yup=True)


def main():
    start = time.time()
    os.makedirs(OUT, exist_ok=True)
    build()
    if "--preview" in ARGS:
        preview(ARGS[ARGS.index("--preview") + 1])
        print("preview in", time.time() - start)
        return
    groups = {name: join(name) for name in ("floor", "arch", "under", "props", "glass", "fore")}
    table = textures()
    lights()
    large = [groups["floor"], groups["arch"], groups["under"]]
    unwrap(large, 0.0016)
    tris = {k: sum(len(p.vertices) - 2 for p in o.data.polygons) for k, o in groups.items()}
    print("triangles", tris, "built in", time.time() - start)
    # Lamp glass and cages must not wall their own light in.
    groups["glass"].visible_shadow = False
    groups["glass"].visible_diffuse = False
    groups["fore"].visible_shadow = False
    groups["fore"].visible_diffuse = False
    size = 2048
    image, _ = bake_lightmap(large, size, 20 if "--quick" not in ARGS else 8)
    print("lightmap baked", time.time() - start)
    clean = denoise(image, size)
    save_png(os.path.join(OUT, "light.png"), np.sqrt(np.clip(clean[:, :, :3] / RANGE, 0, 1)))
    print("lightmap denoised", time.time() - start)
    lights_off = [o for o in bpy.context.scene.collection.objects if o.type == "CAMERA"]
    for o in lights_off:
        bpy.data.objects.remove(o)
    for name in ("props", "glass", "fore"):
        vertex_light(groups[name], 64 if "--quick" not in ARGS else 8)
        print(name, "vertex light", time.time() - start)
    for name in ("floor", "arch", "under"):
        o = groups[name]
        o.data.uv_layers.active = o.data.uv_layers["UVMap"]
        o.data.uv_layers["UVMap"].active_render = True
    export(table)
    print("done", time.time() - start)


main()
