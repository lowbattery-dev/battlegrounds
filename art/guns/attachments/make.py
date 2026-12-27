"""Everything that can be mounted on a gun, built with the guns' own kit and baked with the same photo surfaces.

Gun space as everywhere: x right, y towards the muzzle, z up, metres. Each thing has its own origin:
sights the middle of where they sit on the rail, silencers the muzzle, grips and under-barrel weapons
the underside of the fore-end. Points named in a script are where the game puts glass, barrels and hands.

Run:  GAME=<game folder> blender -b --factory-startup -t 2 -P art/guns/attachments/make.py -- red_dot reflex [--size 512]
      add "--preview shape" for quick grey pictures only.
"""
import os, sys, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import kit
from parts import *

# A working copy has no downloads of its own: SOURCES says where they are.
kit.SOURCES = os.environ.get("SOURCES", kit.SOURCES)
kit.OUT = os.path.join(kit.GAME, "weapons", "attachments", "models")
kit.WORK = os.environ.get("ATTACH_WORK", os.path.join(kit.GAME, "..", "build", "attachments"))

SURFACES["tape"] = dict(SURFACES["cloth"], base=(0.055, 0.058, 0.045), rough=(0.6, 0.85), wear=0.8, bump=1.0)
SURFACES["fibre"] = dict(SURFACES["red_paint"], base=(0.75, 0.05, 0.02), rough=(0.12, 0.25), wear=0.0)
SURFACES["anod"] = dict(SURFACES["paint_black"], base=(0.050, 0.052, 0.056), rough=(0.36, 0.52), wear=0.75)


def clamp(y0, y1, top, half=0.0125, name_side=-1):
    """The claw that holds something onto a rail: two jaws and a cross bolt with a nut on one side."""
    out = [bevel(prism([(y0, -0.002), (y1, -0.002), (y1, top), (y0, top)], half * 0.82), 0.0008, 1)]
    for s in (-1, 1):
        out.append(bevel(box((s * half * 0.9, (y0 + y1) / 2, 0.0015), (0.0045, y1 - y0 - 0.004, 0.011)), 0.0008, 1))
    mid = (y0 + y1) / 2
    out.append(rod((-half - 0.0035, mid, 0.0015), (half + 0.002, mid, 0.0015), 0.0028, n=12))
    out.append(knob((name_side * (half + 0.002), mid, 0.0015), (name_side * (half + 0.0075), mid, 0.0015), 0.0058, 12))
    return out


def round_frame(y, z, inner, outer, deep, n=32):
    """A short open tube along the sight line, to be looked through: no discs close its ends."""
    profile = [(0, inner), (0, outer - 0.0008), (0.0008, outer), (deep - 0.0008, outer), (deep, outer - 0.0008), (deep, inner), (0, inner)]
    rings = [[(r * math.cos(math.tau * i / n), y + d, z + r * math.sin(math.tau * i / n)) for i in range(n)] for d, r in profile]
    return loft(rings, caps=False)


def red_dot(g):
    H = 0.034
    body = [round_frame(-0.028, H, 0.0218, 0.0238, 0.056, 40)]
    g.add("body", "anod", bevel(body[0], 0.0004, 1))
    g.add("body", "paint_black", bevel(round_frame(-0.031, H, 0.0218, 0.0248, 0.005, 40), 0.0006, 1), bevel(round_frame(0.025, H, 0.0218, 0.0250, 0.007, 40), 0.0006, 1))
    g.add("body", "anod", clamp(-0.024, 0.022, H - 0.019))
    for way, r in (((0, 0, 1), 0.0060), ((1, 0, 0), 0.0060)):
        w = Vector(way)
        c = Vector((0, -0.002, H))
        g.add("body", "anod", bevel(rod(c + w * 0.0232, c + w * 0.0275, r + 0.0015, n=20), 0.0005, 1))
        g.add("body", "paint_black", knob(c + w * 0.0272, c + w * 0.0325, r, 12))
        g.add("body", "steel_grey", screw(c + w * 0.0323, way, 0.0024, 0.0005, "slot"))
    g.add("body", "anod", bevel(rod((-0.0305, 0.006, H - 0.008), (-0.0222, 0.006, H - 0.008), 0.0070, n=20), 0.0006, 1))
    g.add("body", "paint_black", knob((-0.034, 0.006, H - 0.008), (-0.030, 0.006, H - 0.008), 0.0062, 16))
    g.add("body", "white_paint", text("KE-2", (-0.0239, -0.012, H + 0.002), 0.0046, (-1, 0, 0)))
    g.point("window", (0, 0.020, H))
    g.point("window_size", (0.0436, 0.0436, 1.0))
    g.point("rear", (0, -0.031, H))


def reflex(g):
    H = 0.031
    g.add("body", "anod", clamp(-0.030, 0.022, 0.008, 0.0130))
    g.add("body", "anod", bevel(prism([(-0.038, 0.006), (0.028, 0.006), (0.028, 0.012), (-0.010, 0.015), (-0.038, 0.014)], 0.0165), 0.0012, 2))
    # The window: two posts and a hood, open and thin.
    for s in (-1, 1):
        g.add("body", "anod", bevel(prism([(0.000, 0.010), (0.024, 0.010), (0.020, H + 0.0145), (0.008, H + 0.0145)], 0.0017, s * 0.0178), 0.0007, 1))
        g.add("body", "steel_grey", screw((s * 0.0196, 0.012, 0.017), (s, 0, 0), 0.0026, 0.0006, "hex"))
    g.add("body", "anod", bevel(box((0, 0.014, H + 0.0155), (0.0390, 0.0125, 0.0030)), 0.0012, 2))
    g.add("body", "anod", bevel(box((0, 0.012, H - 0.0150), (0.0340, 0.0060, 0.0040)), 0.0008, 1))
    g.add("body", "dark", box((0, -0.0125, 0.0148), (0.010, 0.006, 0.002)))
    for i, y in enumerate((-0.032, -0.024)):
        g.add("body", "rubber", bevel(rod((-0.0185, y, 0.0100), (-0.0155, y, 0.0100), 0.0034, n=14), 0.0005, 1))
    g.add("body", "steel_grey", screw((0, -0.030, 0.0145), (0, 0, 1), 0.0042, 0.0006, "slot"))
    g.add("body", "white_paint", text("R-1", (0.0168, -0.012, 0.0100), 0.0045, (1, 0, 0), (0, -1, 0)))
    g.point("window", (0, 0.014, H))
    g.point("window_size", (0.0338, 0.0250, 0.0))
    g.point("rear", (0, -0.038, H))


def scope4x(g):
    H = 0.040
    tube = lathe((0, -0.062, H), (0, 0.092, H), [(0, 0.0155), (0.001, 0.0172), (0.030, 0.0172), (0.036, 0.0150), (0.090, 0.0155), (0.116, 0.0222), (0.152, 0.0222), (0.154, 0.0212), (0.154, 0.0180), (0.140, 0.0180)], 36)
    cut(tube, rod((0, -0.07, H), (0, -0.052, H), 0.0138, n=30))
    g.add("body", "anod", bevel(tube, 0.0005, 1, 40))
    g.add("body", "glass", lathe((0, -0.054, H), (0, -0.051, H), [(0, 0), (0.0002, 0.008), (0.0012, 0.0137)], 24))
    g.add("body", "glass", lathe((0, 0.079, H), (0, 0.076, H), [(0, 0), (0.0003, 0.010), (0.0016, 0.0178)], 24))
    g.add("body", "rubber_ribs", bevel(round_frame(-0.070, H, 0.0140, 0.0188, 0.012), 0.0008, 1))
    g.add("body", "anod", bevel(prism([(-0.030, H + 0.004), (0.050, H + 0.004), (0.046, H + 0.0215), (-0.020, H + 0.0215)], 0.0100), 0.0022, 2))
    g.add("body", "fibre", bevel(rod((0, -0.012, H + 0.0222), (0, 0.040, H + 0.0222), 0.0030, n=12), 0.0006, 1))
    g.add("body", "anod", bevel(prism([(-0.040, 0.008), (0.042, 0.008), (0.036, H - 0.012), (-0.034, H - 0.012)], 0.0095), 0.0012, 2))
    g.add("body", "anod", clamp(-0.044, 0.046, 0.009, 0.0135))
    g.add("body", "steel_grey", knob((-0.022, 0.026, 0.0015), (-0.016, 0.026, 0.0015), 0.0058, 12))
    w = Vector((1, 0, 0))
    c = Vector((0, 0.010, H + 0.002))
    g.add("body", "anod", bevel(rod(c + w * 0.012, c + w * 0.022, 0.0075, n=20), 0.0006, 1))
    g.add("body", "steel_grey", screw(c + w * 0.0218, (1, 0, 0), 0.0045, 0.0008, "slot"))
    g.add("body", "white_paint", text("4X32  KE", (-0.0100, 0.000, H - 0.017), 0.0050, (-1, 0, 0)))
    g.point("window", (0, -0.052, H))
    g.point("window_size", (0.027, 0.027, 1.0))
    g.point("rear", (0, -0.070, H))


def heat(g):
    H = 0.050
    shell_ = prism([(-0.052, H - 0.028), (0.060, H - 0.028), (0.070, H - 0.018), (0.070, H + 0.022), (0.052, H + 0.032), (-0.040, H + 0.032), (-0.052, H + 0.022)], 0.030)
    g.add("body", "paint_olive", bevel(shell_, 0.0045, 3))
    bell = lathe((0, 0.064, H), (0, 0.112, H), [(0, 0.022), (0.006, 0.0285), (0.040, 0.0310), (0.048, 0.0310), (0.048, 0.0262), (0.036, 0.0262)], 36)
    g.add("body", "paint_olive", bevel(bell, 0.0007, 1, 40))
    g.add("body", "glass", lathe((0, 0.101, H), (0, 0.096, H), [(0, 0), (0.0006, 0.014), (0.0030, 0.0261)], 28))
    cup = lathe((0, -0.050, H), (0, -0.090, H), [(0, 0.0170), (0.012, 0.0185), (0.028, 0.0250), (0.040, 0.0262), (0.040, 0.0200), (0.022, 0.0140)], 32)
    g.add("body", "rubber", bevel(cup, 0.001, 1, 40))
    g.add("body", "glass", lathe((0, -0.066, H), (0, -0.063, H), [(0, 0), (0.0003, 0.008), (0.0012, 0.0136)], 20))
    for y in (-0.022, 0.000, 0.022):
        g.add("body", "rubber", bevel(rod((0, y, H + 0.030), (0, y, H + 0.037), 0.0075, n=16), 0.0012, 2))
    g.add("body", "paint_black", knob((0.029, -0.012, H + 0.004), (0.042, -0.012, H + 0.004), 0.0130, 22))
    g.add("body", "steel_grey", screw((0.0418, -0.012, H + 0.004), (1, 0, 0), 0.0040, 0.0006, "slot"))
    g.add("body", "paint_black", bevel(rod((-0.040, 0.018, H + 0.008), (-0.028, 0.018, H + 0.008), 0.0115, n=20), 0.0008, 1))
    for i in range(5):
        g.add("body", "paint_olive", bevel(box((0.0298, 0.018 + i * 0.008, H - 0.006), (0.0024, 0.0036, 0.028)), 0.0008, 1))
    for y in (0.050,):
        for s in (-1, 1):
            g.add("body", "steel_grey", screw((s * 0.0298, y, H + 0.016), (s, 0, 0), 0.0030, 0.0008, "hex"))
    g.add("body", "anod", bevel(prism([(-0.044, 0.006), (0.052, 0.006), (0.048, H - 0.026), (-0.040, H - 0.026)], 0.0150), 0.0015, 2))
    g.add("body", "anod", clamp(-0.042, 0.050, 0.009, 0.0145))
    g.add("body", "white_paint", text("TI-7", (-0.0302, 0.006, H - 0.014), 0.0058, (-1, 0, 0)))
    g.add("body", "red_paint", bevel(rod((-0.031, -0.034, H + 0.012), (-0.029, -0.034, H + 0.012), 0.0030, n=12), 0.0003, 1))
    g.point("window", (0, -0.064, H))
    g.point("window_size", (0.027, 0.027, 1.0))
    g.point("rear", (0, -0.090, H))


def vzoom(g):
    H = 0.042
    back, tube, front = 0.0205, 0.0150, 0.0250
    body = lathe((0, -0.085, H), (0, 0.130, H), [(0, back - 0.0022), (0.001, back), (0.030, back), (0.036, back * 0.95), (0.044, back), (0.056, tube), (0.142, tube), (0.172, front * 0.97), (0.214, front), (0.215, front - 0.0026)], 32)
    cut(body, rod((0, -0.095, H), (0, -0.074, H), back - 0.0024, n=28), rod((0, 0.110, H), (0, 0.140, H), front - 0.0026, n=28))
    g.add("body", "anod", bevel(body, 0.0004, 1, 40))
    g.add("body", "glass", lathe((0, -0.0775, H), (0, -0.075, H), [(0, 0), (0.0002, back * 0.45), (0.0014, back - 0.0024)], 24))
    g.add("body", "glass", lathe((0, 0.1165, H), (0, 0.1135, H), [(0, 0), (0.0003, front * 0.5), (0.0018, front - 0.0026)], 24))
    g.add("body", "dark", rod((0, -0.0735, H), (0, -0.0731, H), back - 0.0023, n=24), rod((0, 0.1088, H), (0, 0.1084, H), front - 0.0025, n=24))
    for way in ((0, 0, 1), (1, 0, 0)):
        w, c = Vector(way), Vector((0, -0.002, H))
        g.add("body", "anod", bevel(rod(c + w * (tube * 0.6), c + w * (tube + 0.0050), 0.0098, n=18), 0.0006, 1, 40))
        g.add("body", "anod", knob(c + w * (tube + 0.0050), c + w * (tube + 0.0160), 0.0086, 12))
        g.add("body", "steel_grey", screw(c + w * (tube + 0.0158), way, 0.0048, 0.0006, "slot"))
    g.add("body", "anod", bevel(box((0, -0.002, H), (tube * 2.05, 0.026, tube * 2.05)), 0.0045, 2))
    for y in (-0.040, 0.040):
        g.add("body", "steel_grey", bevel(rod((0, y - 0.0075, H), (0, y + 0.0075, H), tube + 0.0030, n=24), 0.0006, 1, 40))
    g.add("body", "paint_black", knob((0, -0.062, H), (0, -0.046, H), 0.0212, 14, 0.0009))
    g.add("body", "steel_grey", bevel(box((-0.022, -0.054, H + 0.013), (0.020, 0.0065, 0.0075)), 0.0018, 2))
    g.add("body", "white_paint", text("9 3", (0.0, -0.038, H + 0.0158), 0.0046, (0, 0, 1), (1, 0, 0)))
    for y in (-0.040, 0.040):
        g.add("body", "anod", bevel(box((0, y, (H - 0.015) / 2 + 0.004), (0.016, 0.016, H - 0.016)), 0.0012, 1))
    g.add("body", "anod", bevel(box((0, 0, 0.0075), (0.020, 0.108, 0.005)), 0.001, 1))
    g.add("body", "anod", clamp(-0.050, -0.026, 0.006), clamp(0.028, 0.052, 0.006)[:3])
    g.point("window", (0, -0.078, H))
    g.point("window_size", (0.036, 0.036, 1.0))
    g.point("rear", (0, -0.085, H))


def collar(g):
    """The zoom ring and throw lever that turn a rifle's own scope into a variable one. Origin on the sight line."""
    g.add("body", "paint_black", bevel(round_frame(-0.012, 0.0, 0.0168, 0.0226, 0.024, 36), 0.0006, 1))
    g.add("body", "anod", knob((0, -0.008, 0), (0, 0.008, 0), 0.0240, 30, 0.0010))
    g.add("body", "steel_grey", bevel(box((-0.0285, 0.0, 0.0150), (0.022, 0.0075, 0.0085)), 0.002, 2))
    g.add("body", "steel_grey", knob((-0.040, 0.0, 0.0150), (-0.050, 0.0, 0.0188), 0.0052, 14))
    g.add("body", "white_paint", text("3 - 9", (0.0, 0.0, 0.0241), 0.0052, (0, 0, 1), (1, 0, 0)))


def clipon(g):
    """A thermal unit that sits in front of a rifle's own scope. Origin on the sight line, at its back face."""
    shell_ = prism([(0.0, -0.030), (0.080, -0.030), (0.090, -0.020), (0.090, 0.022), (0.072, 0.032), (0.008, 0.032), (0.0, 0.022)], 0.030)
    g.add("body", "paint_olive", bevel(shell_, 0.005, 3))
    bell = lathe((0, 0.086, 0), (0, 0.118, 0), [(0, 0.022), (0.006, 0.0280), (0.026, 0.0295), (0.032, 0.0295), (0.032, 0.0245), (0.022, 0.0245)], 36)
    g.add("body", "paint_olive", bevel(bell, 0.0007, 1, 40))
    g.add("body", "glass", lathe((0, 0.110, 0), (0, 0.105, 0), [(0, 0), (0.0006, 0.013), (0.0028, 0.0244)], 28))
    g.add("body", "rubber", bevel(round_frame(-0.012, 0.0, 0.0190, 0.0250, 0.014), 0.0012, 1))
    for y in (0.022, 0.046):
        g.add("body", "rubber", bevel(rod((0, y, 0.030), (0, y, 0.038), 0.0085, n=16), 0.0012, 2))
    g.add("body", "paint_black", knob((0.029, 0.042, 0.002), (0.041, 0.042, 0.002), 0.0125, 22))
    for i in range(5):
        g.add("body", "paint_olive", bevel(box((-0.0298, 0.030 + i * 0.008, -0.004), (0.0024, 0.0036, 0.030)), 0.0008, 1))
    for y in (0.012, 0.074):
        for s in (-1, 1):
            g.add("body", "steel_grey", screw((s * 0.0298, y, 0.016), (s, 0, 0), 0.0030, 0.0008, "hex"))
    g.add("body", "anod", bevel(box((0, 0.045, -0.040), (0.022, 0.060, 0.022)), 0.002, 2))
    g.add("body", "steel_grey", knob((-0.011, 0.045, -0.040), (-0.020, 0.045, -0.040), 0.0075, 14))
    g.add("body", "white_paint", text("TI-4", (0.0305, 0.070, -0.012), 0.0065, (1, 0, 0), (0, -1, 0)))
    g.point("window", (0, -0.010, 0.0))


def _silencer(g, r, length, grooves, words):
    profile = [(0, r * 0.55), (0, r * 0.66), (0.010, r * 0.66), (0.012, r * 0.92), (0.016, r)]
    step = (length - 0.050) / grooves
    for i in range(grooves):
        a = 0.028 + i * step
        profile += [(a, r), (a + 0.0012, r - 0.0009), (a + 0.0028, r - 0.0009), (a + 0.0040, r)]
    profile += [(length - 0.004, r), (length, r - 0.0035), (length, 0.0062), (length - 0.012, 0.0055)]
    g.add("body", "anod", bevel(lathe((0, -0.012, 0), (0, 1, 0), profile, 36), 0.0004, 1, 40))
    g.add("body", "steel_grey", knob((0, -0.010, 0), (0, 0.001, 0), r * 0.80, 28, 0.0009))
    g.add("body", "dark", rod((0, length - 0.0245, 0), (0, length - 0.0240, 0), 0.0058, n=20))
    g.add("body", "white_paint", text(words, (-r - 0.0001, length * 0.62, 0), 0.0048, (-1, 0, 0)))
    g.point("tip", (0, length - 0.012, 0))


def silencer_small(g):
    _silencer(g, 0.0158, 0.130, 2, "9MM  KE")


def silencer_medium(g):
    _silencer(g, 0.0190, 0.180, 3, "5.56  QD  KE")


def silencer_large(g):
    _silencer(g, 0.0222, 0.250, 5, "7.62  QD  KE")


def grip_(g):
    g.add("body", "anod", clamp(-0.028, 0.028, 0.004, 0.0135))
    # Upside down: the clamp grips the rail from below.
    for obj in g.parts["body"]:
        turn(obj, 180, "Y")
    g.add("body", "anod", bevel(prism([(-0.022, -0.004), (0.022, -0.004), (0.016, -0.016), (-0.018, -0.016)], 0.0130), 0.0015, 2))
    g.add("body", "polymer_stipple", grip((-0.001, -0.014), lean=6.0, length=0.082, width=0.0150, depth=0.0165, swell=1.08, power=2.3, fingers=3))
    g.add("body", "polymer", bevel(lathe((0, -0.0098, -0.094), (0, -0.0110, -0.104), [(0, 0.0165), (0.006, 0.0165), (0.010, 0.0120), (0.010, 0.0)], 28), 0.0008, 1))
    g.add("body", "steel_grey", screw((0.0125, 0.008, -0.010), (1, 0, 0), 0.0032, 0.0008, "hex"))
    g.point("palm", (0, -0.006, -0.054))


def launcher(g):
    Z = -0.033
    # The frame hugs the fore-end; its trigger hangs just ahead of where a magazine would be.
    g.add("body", "anod", bevel(prism([(-0.095, -0.004), (0.085, -0.004), (0.085, -0.014), (0.030, -0.016), (0.030, -0.050), (-0.030, -0.056), (-0.095, -0.040)], 0.0165), 0.0022, 2))
    g.add("body", "anod", bevel(lathe((0, -0.052, Z), (0, 0.030, Z), [(0, 0.0180), (0.004, 0.0252), (0.078, 0.0252), (0.082, 0.0215), (0.082, 0.020)], 36), 0.0006, 1, 40))
    g.add("body", "steel_grey", pins([(-0.070, -0.022), (-0.040, -0.014), (0.060, -0.009)], 0.0165, 0.0028))
    g.add("body", "steel", trigger_guard(-0.098, -0.050, -0.042, 0.034, 0.011, 0.0022, True))
    t = trigger(0.0, 0.012, -0.015, 0.0030)
    move(t, (0, -0.072, -0.052))
    g.add("ub_trigger", "steel_grey", t)
    g.add("body", "anod", bevel(prism([(-0.052, -0.050), (-0.040, -0.052), (-0.046, -0.074), (-0.058, -0.072)], 0.004), 0.001, 1))
    barrel = pipe((0, 0.030, Z), (0, 0.268, Z), 0.0238, 0.0202, 36, 0.20)
    g.add("ub_tube", "anod", bevel(barrel, 0.0006, 1, 40))
    g.add("ub_tube", "dark", rod((0, 0.070, Z), (0, 0.071, Z), 0.0204, n=28))
    g.add("ub_tube", "polymer_ribs", bevel(lathe((0, 0.050, Z), (0, 0.170, Z), [(0, 0.0238), (0.004, 0.0266), (0.114, 0.0266), (0.120, 0.0238)], 36), 0.0008, 1, 40))
    g.add("ub_tube", "steel_grey", bevel(round_frame(0.250, Z, 0.0232, 0.0262, 0.018, 36), 0.0007, 1))
    g.add("body", "steel", bevel(box((-0.022, -0.010, -0.010), (0.004, 0.030, 0.012)), 0.001, 1))
    g.add("body", "steel", bevel(prism([(0.000, -0.012), (0.004, -0.012), (0.004, 0.024), (0.000, 0.024)], 0.0016, -0.030), 0.0006, 1))
    g.add("body", "steel_grey", screw((-0.025, -0.010, -0.010), (-1, 0, 0), 0.0042, 0.001, "hex"))
    g.add("body", "white_paint", text("40MM  KE-203", (-0.0167, -0.060, -0.028), 0.0052, (-1, 0, 0)))
    g.point("tube_mouth", (0, 0.268, Z))
    g.point("trigger_pivot", (0, -0.072, -0.040))
    g.point("breech", (0, 0.030, Z))
    g.point("palm", (0, 0.100, Z - 0.0266))


def shotgun(g):
    B, T = -0.024, -0.049
    g.add("body", "anod", bevel(prism([(-0.095, -0.004), (0.040, -0.004), (0.055, -0.012), (0.055, -0.058), (-0.030, -0.064), (-0.095, -0.046)], 0.0158), 0.0025, 2))
    g.add("body", "dark", box((0.0150, -0.006, -0.025), (0.0022, 0.050, 0.016)))
    g.add("body", "steel", bevel(pipe((0, 0.050, B), (0, 0.235, B), 0.0115, 0.0093, 28, 0.03), 0.0005, 1))
    g.add("body", "steel", bevel(rod((0, 0.050, T), (0, 0.200, T), 0.0098, n=24), 0.0005, 1))
    g.add("body", "steel_grey", knob((0, 0.198, T), (0, 0.214, T), 0.0112, 24))
    g.add("body", "steel_grey", bevel(box((0, 0.190, (B + T) / 2), (0.012, 0.010, abs(B - T) - 0.008)), 0.001, 1))
    g.add("body", "steel", trigger_guard(-0.098, -0.048, -0.052, 0.032, 0.011, 0.0022))
    t = trigger(0.0, 0.012, -0.015, 0.0030)
    move(t, (0, -0.070, -0.062))
    g.add("ub_trigger", "steel_grey", t)
    g.add("body", "steel_grey", pins([(-0.075, -0.030), (-0.035, -0.012), (0.030, -0.040)], 0.0158, 0.0028))
    g.add("body", "white_paint", text("12 GA  KE", (-0.0160, -0.035, -0.040), 0.0056, (-1, 0, 0)))
    pump = lathe((0, 0.082, T), (0, 0.168, T), [(0, 0.0130), (0.004, 0.0175), (0.082, 0.0175), (0.086, 0.0130), (0.086, 0.0100)], 32)
    g.add("ub_pump", "polymer_ribs", bevel(pump, 0.0008, 1, 40))
    for s in (-1, 1):
        g.add("ub_pump", "steel", bevel(box((s * 0.0130, 0.060, T + 0.010), (0.0035, 0.060, 0.008)), 0.0008, 1))
    g.point("tube_mouth", (0, 0.235, B))
    g.point("trigger_pivot", (0, -0.070, -0.050))
    g.point("breech", (0, -0.005, -0.060))
    g.point("palm", (0, 0.125, T - 0.0175))


def round40(g):
    """One 40 mm grenade, base at the origin, nose along +y."""
    g.add("body", "brass", bevel(lathe((0, 0, 0), (0, 1, 0), [(0, 0.0196), (0.003, 0.0204), (0.004, 0.0192), (0.040, 0.0196), (0.042, 0.0190)], 32), 0.0005, 1))
    g.add("body", "paint_olive", bevel(lathe((0, 0.040, 0), (0, 1, 0), [(0, 0.0198), (0.010, 0.0198), (0.022, 0.0180), (0.034, 0.0130), (0.042, 0.0060), (0.044, 0.0)], 32), 0.0004, 1))
    g.add("body", "brass", round_frame(0.0445, 0.0, 0.0155, 0.0187, 0.004, 28))
    g.add("body", "steel_grey", rod((0, -0.0004, 0), (0, 0.0006, 0), 0.0050, n=18))


def shell12(g):
    g.add("body", "brass", lathe((0, 0, 0), (0, 1, 0), [(0, 0.0100), (0.0010, 0.0106), (0.0020, 0.0106), (0.0024, 0.0096), (0.0160, 0.0096)], 24))
    body = lathe((0, 0.0155, 0), (0, 1, 0), [(0, 0.0095), (0.045, 0.0095), (0.047, 0.0086), (0.046, 0.0046), (0.0455, 0.0)], 24)
    g.add("body", "red_paint", body)


def tape(g):
    """A wrap of tape one metre square and one metre tall, to be scaled round two magazines."""
    def ring(z, grow):
        out = []
        for i in range(48):
            a = math.tau * i / 48
            c, s = math.cos(a), math.sin(a)
            out.append(((0.5 + grow) * math.copysign(abs(c) ** 0.25, c), (0.5 + grow) * math.copysign(abs(s) ** 0.25, s), z))
        return out
    g.add("body", "tape", loft([ring(-0.5, -0.03), ring(-0.42, 0.0), ring(-0.05, 0.0), ring(0.0, 0.025), ring(0.05, 0.0), ring(0.42, 0.0), ring(0.5, -0.03)]))


def loader(g):
    """A speed loader holding six rounds in a ring, noses along +y, base of the rounds at the origin."""
    for i in range(6):
        a = math.tau * i / 6
        cartridge(g, "body", (math.sin(a) * 0.0122, 0.0, math.cos(a) * 0.0122), ".357")
    g.add("body", "polymer", bevel(lathe((0, -0.012, 0), (0, 1, 0), [(0, 0.0130), (0.002, 0.0188), (0.014, 0.0188), (0.015, 0.0150)], 32), 0.0008, 1))
    g.add("body", "steel_grey", knob((0, -0.026, 0), (0, -0.011, 0), 0.0085, 18))
    g.add("body", "steel", rod((0, 0.0, 0), (0, 0.022, 0), 0.0030, n=12))


def rapid(g):
    """A flat, drilled competition trigger, red at the face. Origin where the finger rests."""
    body = prism([(-0.0045, 0.017), (0.0030, 0.017), (0.0022, 0.000), (0.0042, -0.018), (0.0075, -0.022), (0.0000, -0.022), (-0.0042, -0.012)], 0.0036)
    cut(body, rod((-0.01, -0.0008, -0.006), (0.01, -0.0008, -0.006), 0.0022, n=16), rod((-0.01, -0.0010, 0.004), (0.01, -0.0010, 0.004), 0.0018, n=16))
    g.add("body", "red_paint", bevel(body, 0.0009, 2))
    g.add("body", "steel_grey", pins([(-0.0004, 0.0122)], 0.0036, 0.0018))


def riser(g):
    """A block of rail 10 mm tall, 90 long, to be scaled to the height a sight needs."""
    g.add("body", "anod", bevel(prism([(-0.045, -0.001), (0.045, -0.001), (0.045, 0.010), (-0.045, 0.010)], 0.0105), 0.0012, 2))
    for y in (-0.030, 0.0, 0.030):
        g.add("body", "dark", box((0, y, 0.0045), (0.0218, 0.012, 0.0045)))
    for y in (-0.038, 0.038):
        for s in (-1, 1):
            g.add("body", "steel_grey", screw((s * 0.0104, y, 0.0045), (s, 0, 0), 0.0030, 0.0008, "hex"))


def sidemount(g):
    """The plate and arm that carry a sight on an AK's left side. Origin on the receiver's left face, level with
    the middle of the plate; the arm reaches up and over to a short rail 10 mm below its own top."""
    g.add("body", "steel", bevel(prism([(-0.060, -0.014), (0.052, -0.014), (0.060, 0.006), (-0.052, 0.006)], 0.0022, -0.0020), 0.0008, 1))
    for y in (-0.040, 0.010, 0.042):
        g.add("body", "steel_grey", screw((-0.0042, y, -0.004), (-1, 0, 0), 0.0040, 0.0010, "slot"))
    g.add("body", "steel", bevel(prism([(-0.050, 0.000), (0.040, 0.000), (0.030, 0.034), (-0.040, 0.034)], 0.0025, -0.0062), 0.0008, 1))
    g.add("body", "steel_grey", bevel(rod((-0.009, -0.052, -0.006), (-0.015, -0.020, -0.012), 0.0030, n=12), 0.0008, 1))
    g.add("body", "steel_grey", knob((-0.006, -0.054, -0.006), (-0.012, -0.054, -0.006), 0.0062, 12))


BUILD = {"red_dot": red_dot, "reflex": reflex, "scope4x": scope4x, "heat": heat, "vzoom": vzoom, "collar": collar, "clipon": clipon,
    "silencer_small": silencer_small, "silencer_medium": silencer_medium, "silencer_large": silencer_large, "grip": grip_,
    "launcher": launcher, "shotgun": shotgun, "round40": round40, "shell12": shell12, "tape": tape, "loader": loader,
    "rapid": rapid, "riser": riser, "sidemount": sidemount}

if __name__ == "__main__":
    wanted = [a for a in kit.ARGS if a in BUILD] or list(BUILD)
    for name in wanted:
        gun = Gun(name)
        BUILD[name](gun)
        gun.finish(512)
