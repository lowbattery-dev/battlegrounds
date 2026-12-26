"""Thrown things, gadgets and the ammunition pouch, made with the gun kit.

Run one:  blender -b --factory-startup -t 2 -P art/gear/models.py -- <name> [--preview shape] --out <pictures>
Set GAME to the game folder to write into; then game/gear/models/import_gear.gd turns them into .res files.

Sizes are real, in metres. z is up and y is away from the thrower (the front of a placed thing). Thrown things
have their origin in the middle, placed things on the floor, the axe where the fist holds it.
"""
import os, sys, math
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.environ.get("REPO", os.path.abspath(os.path.join(HERE, "..", "..")))
sys.path.insert(0, os.path.join(ROOT, "art", "guns"))
import kit
kit.OUT = os.path.join(kit.GAME, "gear", "models")
kit.WORK = os.path.join(HERE, "..", "..", "build", "gear")
from _pistol import *

S = SURFACES
S["drab"] = dict(S["paint_olive"], base=(0.07, 0.085, 0.035), rough=(0.45, 0.66), wear=0.6, bump=0.25)
S["grey_paint"] = dict(S["paint_olive"], base=(0.19, 0.2, 0.19), wear=0.7)
S["yellow"] = dict(S["white_paint"], base=(0.78, 0.54, 0.03), wear=0.35)
S["putty"] = dict(S["polymer_tan"], base=(0.2, 0.16, 0.095), rough=(0.6, 0.8), wear=0.2)
S["tape"] = dict(S["cloth"], base=(0.05, 0.055, 0.045))


def cyl(z0, z1, r, edge=0.0016, n=32):
    return bevel(lathe((0, 0, z0), (0, 0, z1), [(0, r), (z1 - z0, r)], n), edge, 2, 40)


def band(z0, z1, r):
    return lathe((0, 0, z0), (0, 0, z1), [(0, r - 0.0004), (0.0003, r + 0.0003), (z1 - z0 - 0.0003, r + 0.0003), (z1 - z0, r - 0.0004)], 32)


def printed(words, z, size, r, angle=0.0):
    """Stencilled letters wrapped round a can, facing the thrower's left."""
    flat = text(words, (0, 0, 0), size, (0, 0, 1), (1, 0, 0), 0.0)
    for v in flat.data.vertices:
        a = angle - v.co.x / r
        v.co = Vector((-math.cos(a) * (r + 0.0003), math.sin(a) * (r + 0.0003), z + v.co.y))
    return flat


def fuse(g, top):
    """The striker, spoon, pin and pull ring every hand grenade here shares. top is where the can ends."""
    g.add("body", "steel", cyl(top - 0.001, top + 0.012, 0.0095, 0.0006, 24))
    g.add("body", "steel_grey", knob((0, 0, top + 0.012), (0, 0, top + 0.0165), 0.0085, 14, 0.0008))
    g.add("body", "steel", bevel(box((0, 0, top + 0.022), (0.011, 0.018, 0.012)), 0.0014))
    path = [(0, -0.008, top + 0.029), (0, 0.006, top + 0.029), (0, 0.016, top + 0.022), (0, 0.027, top + 0.006), (0, 0.033, top - 0.02), (0, 0.033, top - 0.065)]
    g.add("body", "drab", bevel(sweep(path, flat_section(0.012, 0.0015)), 0.0004))
    z = top + 0.022
    g.add("pin", "steel_grey", rod((-0.009, 0, z), (0.009, 0, z), 0.0012, n=10))
    g.add("pin", "steel_grey", bevel(hoop((-0.009, 0, z), 0.0022, 0.0009, "y", 16, 6), 0.0001, 1))
    g.add("pin", "bright", hoop((-0.021, 0, z - 0.01), 0.012, 0.0013, "y", 20, 6))


def done(g, grip=0.0, front=0.04):
    for name, at in {"sight_rear": (0, -0.01, 0.07), "sight_front": (0, 0.03, 0.07), "muzzle": (0, front, 0.0), "grip": (0, 0, grip)}.items():
        g.point(name, at)
    g.finish(512, hold="NONE", chamber="NONE", flash=0.0, grip_lean=0)


# ---------------------------------------------------------------- thrown

def sticky(g):
    g.add("body", "drab", bevel(lathe((0, 0, -0.03), (0, 0, 0.03), [(0, 0.019), (0.008, 0.033), (0.02, 0.037), (0.04, 0.037), (0.052, 0.033), (0.06, 0.019)], 28), 0.0012, 1, 25))
    g.add("body", "rubber", band(-0.008, 0.008, 0.0385))
    # Gummy pads all round: what holds on.
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        out = Vector((math.cos(a), math.sin(a), 0))
        g.add("body", "bakelite", bevel(lathe(out * 0.036, out * 0.0465, [(0, 0.0085), (0.006, 0.0075), (0.0105, 0.004)], 10), 0.001, 1))
        g.add("body", "steel_grey", screw((out.x * 0.0255, out.y * 0.0255, 0.0265), (out.x * 0.5, out.y * 0.5, 0.85), 0.0028, 0.001, "plain"))
    g.add("body", "steel", cyl(0.029, 0.037, 0.015, 0.001, 24))
    g.add("body", "red_paint", cyl(0.037, 0.044, 0.0085, 0.0018, 20))
    g.add("body", "yellow", band(-0.018, -0.0145, 0.0362), printed("ADHESIVE CHARGE", 0.0135, 0.0042, 0.037))
    done(g, 0.037, 0.04)


def flash(g):
    body = cyl(-0.048, 0.042, 0.022, 0.001, 32)
    holes(body, [((-0.04, 0, z), (0.04, 0, z)) for z in (-0.03, -0.006, 0.018)] + [((0, -0.04, z), (0, 0.04, z)) for z in (-0.03, -0.006, 0.018)], 0.0075, 16)
    g.add("body", "grey_paint", body)
    g.add("body", "bright", cyl(-0.043, 0.036, 0.0165, 0.0005, 20))
    for z0, z1 in ((-0.062, -0.046), (0.042, 0.056)):
        g.add("body", "steel", bevel(lathe((0, 0, z0), (0, 0, z1), [(0, 0.0268), (z1 - z0, 0.0268)], 6), 0.0022, 2))
    g.add("body", "yellow", printed("FLASH", 0.0305, 0.0075, 0.022))
    fuse(g, 0.056)
    done(g, 0.0, 0.03)


def stun(g):
    g.add("body", "polymer", bevel(lathe((0, 0, -0.055), (0, 0, 0.048), [(0, 0.022), (0.006, 0.03), (0.097, 0.03), (0.103, 0.022)], 28), 0.0014, 2, 25))
    for z in (-0.036, -0.022, -0.008):
        g.add("body", "rubber", band(z, z + 0.008, 0.0306))
    g.add("body", "yellow", band(0.012, 0.022, 0.0303), printed("STUN", 0.034, 0.0085, 0.03))
    fuse(g, 0.048)
    done(g, 0.0, 0.035)


def smoke(g):
    g.add("body", "grey_paint", cyl(-0.058, 0.05, 0.031, 0.002))
    for z in (-0.056,):
        g.add("body", "steel_grey", band(z, z + 0.005, 0.0314))
    g.add("body", "drab", band(0.022, 0.034, 0.0312))
    g.add("body", "white_paint", printed("SMOKE  WHITE", 0.0, 0.0072, 0.031), printed("M-83  HC", -0.014, 0.0056, 0.031), printed("LOT 7-041", -0.028, 0.0046, 0.031))
    for i in range(4):
        a = math.tau * i / 4 + 0.6
        g.add("body", "dark", move(cyl(0.05, 0.0508, 0.0045, 0.0001, 12), (math.cos(a) * 0.019, math.sin(a) * 0.019, 0)))
    fuse(g, 0.05)
    done(g, 0.0, 0.035)


def gas(g):
    g.add("body", "drab", bevel(lathe((0, 0, -0.056), (0, 0, 0.05), [(0, 0.024), (0.008, 0.031), (0.094, 0.031), (0.106, 0.02)], 36), 0.0016, 2, 25))
    g.add("body", "yellow", band(-0.03, -0.016, 0.0312), band(0.018, 0.032, 0.0312))
    g.add("body", "white_paint", printed("IRRITANT  CS", 0.002, 0.0074, 0.031), printed("DO NOT HOLD", -0.044, 0.005, 0.0305))
    fuse(g, 0.05)
    done(g, 0.0, 0.035)


def decoy(g):
    g.add("body", "polymer_green", bevel(box((0, 0, -0.006), (0.052, 0.034, 0.092)), 0.006, 3))
    # Speaker slots in the face the thrower sees.
    g.add("body", "dark", box((0, -0.0172, -0.02), (0.038, 0.0012, 0.04)))
    for i in range(6):
        g.add("body", "steel_grey", bevel(box((0, -0.0182, -0.037 + i * 0.0068), (0.036, 0.0022, 0.0026)), 0.0006))
    g.add("body", "steel", bevel(box((-0.012, -0.0172, 0.02), (0.012, 0.004, 0.016)), 0.0012))
    g.add("body", "red_paint", screw((0.012, -0.017, 0.022), (0, -1, 0), 0.0045, 0.0025, "plain"))
    for x, z in ((-0.02, 0.034), (0.02, 0.034), (-0.02, -0.046), (0.02, -0.046)):
        g.add("body", "steel_grey", screw((x, -0.017, z), (0, -1, 0), 0.0022, 0.0009, "cross"))
    g.add("body", "rubber", rod((0.016, 0, 0.04), (0.016, 0, 0.056), 0.0055, n=16))
    g.add("body", "steel", rod((0.016, 0, 0.056), (0.024, 0, 0.104), 0.0017, n=8))
    g.add("body", "tape", bevel(box((0, 0, -0.006), (0.0535, 0.0355, 0.008)), 0.001))
    g.add("body", "yellow", text("DECOY", (-0.0262, 0, -0.022), 0.009, (-1, 0, 0), (0, -1, 0)))
    done(g, -0.006, 0.02)


def axe(g):
    path = [(0, -0.012, -0.085), (0, -0.004, -0.03), (0, 0.002, 0.06), (0, 0.0, 0.14), (0, -0.002, 0.20), (0, 0.0, 0.262)]
    rings = []
    for (x, y, z), (hx, hy) in zip(path, [(0.0125, 0.0185), (0.0105, 0.015), (0.0112, 0.0158), (0.0098, 0.014), (0.0105, 0.0155), (0.012, 0.018)]):
        rings.append([(x + hx * math.cos(a), y + hy * math.sin(a), z) for a in (math.tau * i / 20 for i in range(20))])
    g.add("body", "wood", bevel(loft(rings), 0.0015, 2, 40))
    # Cord wrapped round the grip.
    for i in range(12):
        z = -0.06 + i * 0.0094
        ring = [(0.0122 * math.cos(a), 0.0166 * math.sin(a), z + 0.002 * math.sin(a)) for a in (math.tau * k / 14 for k in range(15))]
        g.add("body", "tape", sweep(ring, round_section(0.0026, 5), up=(0, 0, 1), closed_ends=False))
    head = prism([(-0.024, 0.212), (0.016, 0.214), (0.05, 0.196), (0.074, 0.17), (0.086, 0.205), (0.083, 0.245), (0.068, 0.272), (0.02, 0.254), (-0.024, 0.256)], 0.0085)
    g.add("body", "steel", bevel(head, 0.0028, 2))
    # The ground edge, bright where it has been sharpened.
    edge = prism([(0.0735, 0.17), (0.0945, 0.205), (0.0915, 0.246), (0.0675, 0.273), (0.079, 0.242), (0.082, 0.208)], 0.0022)
    g.add("body", "bright", bevel(edge, 0.0012, 1))
    g.add("body", "steel_grey", bevel(box((0, -0.036, 0.234), (0.015, 0.026, 0.034)), 0.003, 2))
    g.add("body", "steel_grey", screw((0.0085, 0.0, 0.234), (1, 0, 0), 0.0055, 0.0014, "plain"), screw((-0.0085, 0.0, 0.234), (-1, 0, 0), 0.0055, 0.0014, "plain"))
    done(g, 0.0, 0.09)


# ---------------------------------------------------------------- gadgets

def tripwire(g):
    rings = []
    for z in (0.05, 0.135):
        front = [(x, 0.022 - (x / 0.11) ** 2 * 0.02, z) for x in (-0.108 + 0.216 * i / 14 for i in range(15))]
        back = [(x, y - 0.034, z) for x, y, z in reversed(front)]
        rings.append(front + back)
    g.add("body", "drab", bevel(loft(rings), 0.004, 2, 40))
    g.add("body", "yellow", text("FRONT TOWARD ENEMY", (0, 0.0228, 0.1), 0.0128, (0, 1, 0), (-1, 0, 0), 0.0006))
    g.add("body", "steel", bevel(box((0, -0.008, 0.142), (0.05, 0.018, 0.012)), 0.002))
    for x in (-0.085, 0.085):
        # The two heads the beams come from.
        g.add("body", "steel_grey", move(cyl(0.135, 0.158, 0.012, 0.0015, 20), (x, -0.006, 0)))
        g.add("body", "glass", bevel(rod((x, 0.0045, 0.149), (x, 0.0085, 0.149), 0.0055, n=14), 0.0006))
        for way in (-1, 1):
            g.add("body", "steel", rod((x * 0.8, -0.006, 0.058), (x * 1.05, way * 0.05 - 0.006, 0.002), 0.0028, n=8))
    done(g, 0.09, 0.03)


def charge(g):
    g.add("body", "putty", bevel(box((0, 0, 0.022), (0.092, 0.15, 0.044)), 0.007, 3))
    for y in (-0.048, 0.048):
        g.add("body", "tape", bevel(box((0, y, 0.022), (0.096, 0.026, 0.047)), 0.004, 2))
    g.add("body", "polymer", bevel(box((0, -0.004, 0.056), (0.052, 0.058, 0.024)), 0.004, 2))
    g.add("body", "steel_grey", screw((-0.018, -0.026, 0.068), (0, 0, 1), 0.003), screw((0.018, 0.018, 0.068), (0, 0, 1), 0.003))
    g.add("body", "steel", rod((0.018, -0.022, 0.068), (0.024, -0.03, 0.128), 0.0016, n=8))
    for dx, surface in ((-0.014, "red_paint"), (0.0, "dark")):
        path = smooth_path([(dx, 0.022, 0.058), (dx - 0.006, 0.045, 0.072), (dx + 0.008, 0.06, 0.048), (dx, 0.066, 0.038)], 6)
        g.add("body", surface, sweep(path, round_section(0.0022, 6), up=(1, 0, 0)))
    g.add("body", "white_paint", text("COMPOSITION C\nCHARGE DEMOLITION", (-0.0465, 0, 0.022), 0.0072, (-1, 0, 0), (0, -1, 0), 0.0004))
    done(g, 0.03, 0.08)


def sensor(g):
    for i in range(3):
        a = math.tau * i / 3 + math.pi / 2
        out = Vector((math.cos(a), math.sin(a), 0))
        g.add("body", "steel", rod((0, 0, 0.085), tuple(out * 0.085 + Vector((0, 0, 0.004))), 0.005, 0.0036, n=10))
        g.add("body", "rubber", move(cyl(0.0, 0.008, 0.009, 0.002, 14), out * 0.086))
    g.add("body", "steel_grey", cyl(0.072, 0.098, 0.018, 0.002, 24))
    g.add("body", "drab", cyl(0.098, 0.16, 0.048, 0.006, 32))
    g.add("body", "steel", band(0.108, 0.116, 0.0484), band(0.142, 0.15, 0.0484))
    for i in range(12):
        a = math.tau * i / 12
        g.add("body", "dark", move(box((0, 0, 0), (0.008, 0.008, 0.018)), (math.cos(a) * 0.046, math.sin(a) * 0.046, 0.129)))
    g.add("body", "glass", bevel(lathe((0, 0, 0.16), (0, 0, 0.176), [(0, 0.024), (0.008, 0.02), (0.016, 0.006)], 24), 0.001))
    g.add("body", "steel", rod((0.032, 0, 0.155), (0.04, 0, 0.235), 0.0017, n=8))
    done(g, 0.11, 0.05)


def beacon(g):
    g.add("body", "drab", bevel(lathe((0, 0, 0.0), (0, 0, 0.07), [(0, 0.062), (0.012, 0.066), (0.05, 0.05), (0.07, 0.034)], 8), 0.004, 2, 30))
    g.add("body", "steel_grey", cyl(0.068, 0.082, 0.022, 0.002, 24))
    g.add("body", "steel", cyl(0.08, 0.2, 0.007, 0.001, 16))
    g.add("body", "yellow", band(0.11, 0.124, 0.0076), band(0.14, 0.154, 0.0076))
    g.add("body", "glass", cyl(0.2, 0.232, 0.017, 0.003, 24))
    g.add("body", "steel", cyl(0.192, 0.2, 0.022, 0.002, 24), cyl(0.232, 0.24, 0.022, 0.002, 24))
    for i in range(4):
        a = math.tau * i / 4 + 0.4
        g.add("body", "steel_grey", rod((math.cos(a) * 0.02, math.sin(a) * 0.02, 0.198), (math.cos(a) * 0.02, math.sin(a) * 0.02, 0.234), 0.0018, n=8))
    g.add("body", "steel", bevel(box((0, -0.052, 0.034), (0.03, 0.014, 0.022)), 0.002))
    g.add("body", "red_paint", screw((0, -0.059, 0.034), (0, -1, 0), 0.0055, 0.003, "plain"))
    done(g, 0.11, 0.05)


def clacker(g):
    g.add("body", "drab", bevel(box((0, 0, -0.012), (0.036, 0.072, 0.034)), 0.007, 3))
    lever = sweep([(0, -0.03, 0.006), (0, -0.01, 0.026), (0, 0.022, 0.03), (0, 0.038, 0.02)], flat_section(0.024, 0.006))
    g.add("body", "steel", bevel(lever, 0.0016, 2))
    g.add("body", "steel_grey", rod((-0.015, -0.03, 0.007), (0.015, -0.03, 0.007), 0.0035, n=12))
    g.add("body", "rubber", rod((0, 0.034, -0.012), (0, 0.05, -0.012), 0.007, n=14))
    g.add("body", "rubber", sweep(smooth_path([(0, 0.048, -0.012), (0, 0.066, -0.026), (0.008, 0.07, -0.06), (0.02, 0.055, -0.085)], 6), round_section(0.0028, 6), up=(1, 0, 0)))
    g.add("body", "yellow", text("FIRE", (-0.0182, 0, -0.01), 0.01, (-1, 0, 0), (0, -1, 0), 0.0004))
    done(g, -0.029, 0.05)


def pack(g):
    g.add("body", "cloth", bevel(box((0, 0, 0.05), (0.15, 0.075, 0.1)), 0.02, 4))
    g.add("body", "cloth", bevel(box((0, -0.004, 0.104), (0.156, 0.086, 0.016)), 0.007, 3), bevel(box((0, -0.042, 0.082), (0.156, 0.01, 0.05)), 0.004, 2))
    for x in (-0.045, 0.045):
        g.add("body", "tape", bevel(box((x, -0.048, 0.066), (0.022, 0.006, 0.09)), 0.002))
        g.add("body", "steel", bevel(box((x, -0.052, 0.048), (0.028, 0.006, 0.018)), 0.002))
    for i in range(5):
        x = -0.05 + i * 0.025
        g.add("body", "brass", lathe((x, 0.012, 0.09), (x, 0.012, 0.142), [(0, 0.0055), (0.034, 0.0055), (0.038, 0.0042), (0.042, 0.0042)], 14))
        g.add("body", "copper", lathe((x, 0.012, 0.131), (x, 0.012, 0.15), [(0, 0.004), (0.008, 0.0036), (0.019, 0.0006)], 12))
    g.add("body", "yellow", text("5.56  BALL", (0, -0.0478, 0.09), 0.014, (0, -1, 0), (1, 0, 0), 0.0008))
    done(g, 0.08, 0.05)


ALL = [sticky, flash, stun, smoke, gas, decoy, axe, tripwire, charge, sensor, beacon, clacker, pack]
wanted = [a for a in ARGS if not a.startswith("--")][:1]
for make in ALL:
    if make.__name__ in wanted:
        make(Gun(make.__name__))
