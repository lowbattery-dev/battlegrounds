"""Strela-3 shoulder-launched missile: long green tube, grip-stock, round coolant bottle, frame sights."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _heavy import *

# Real sizes (m): launch tube 1.42 long, 76 mm bore, about 90 mm outside. The grip-stock clips under it,
# with the ball-shaped battery and coolant unit in front. The sights stand on the left of the tube, so
# they are on the centre plane and the tube is to the right.
g = Gun("strela3")
X, AXIS = 0.0500, 0.0950
R = 0.0425
BACK, FRONT = -0.660, 0.760
SIGHT = 0.1800
FORESIGHT, REARSIGHT = 0.300, -0.085


def turned(y0, y1, outer, inner, n=32, edge=0.0008):
    """A length of tube or a collar round the bore, with chamfered ends."""
    c = min(0.0014, (y1 - y0) * 0.3)
    return bevel(lathe((X, y0, AXIS), (X, y1, AXIS), [(0, inner), (0, outer - c), (c, outer), (y1 - y0 - c, outer), (y1 - y0, outer - c), (y1 - y0, inner)], n), edge, 1, 40)


def around(angle, out, y):
    a = math.radians(angle)
    return (X + math.cos(a) * out, y, AXIS + math.sin(a) * out)


# ---------------------------------------------------------------- the tube, its thick ends and bands
g.add("body", "paint_olive", turned(BACK, FRONT, R, 0.0385))
g.add("body", "dark", rod((X, 0.620, AXIS), (X, 0.622, AXIS), 0.0387, n=36), rod((X, -0.480, AXIS), (X, -0.482, AXIS), 0.0387, n=36))
for y0, y1, grow in ((FRONT - 0.060, FRONT, 0.0062), (BACK, BACK + 0.055, 0.0062), (0.392, 0.418, 0.0030), (-0.300, -0.274, 0.0030), (0.610, 0.622, 0.0022), (-0.520, -0.508, 0.0022)):
    g.add("body", "paint_olive", turned(y0, y1, R + grow, R - 0.002))
for y in (FRONT - 0.050, FRONT - 0.012, BACK + 0.012, BACK + 0.045):
    g.add("body", "paint_olive", turned(y - 0.004, y + 0.004, R + 0.0086, R + 0.004))
for y in (0.398, -0.294):
    g.add("body", "steel", turned(y, y + 0.014, R + 0.0048, R + 0.002))
    g.add("body", "steel_grey", bevel(box(around(215, R + 0.0085, y + 0.007), (0.010, 0.022, 0.016), (0, 35, 0)), 0.0016, 2))
    g.add("body", "steel_grey", screw(around(215, R + 0.0135, y + 0.007), (-0.82, 0, -0.57), 0.0040, 0.0012, "hex"))
# The raised cable channel along the top right, and the plug on it.
g.add("body", "paint_olive", bevel(sweep([around(55, R + 0.0025, y) for y in (-0.260, 0.380)], flat_section(0.014, 0.0070), up=(-0.82, 0, 0.57)), 0.0018, 2))
for y in (-0.150, 0.050, 0.250):
    g.add("body", "steel_grey", screw(around(55, R + 0.0060, y), (0.57, 0, 0.82), 0.0040, 0.0010, "slot"))
# The front cover, unclipped and hanging on its wire.
lid = lathe((X, FRONT + 0.008, AXIS - 2 * R - 0.008), (X, FRONT + 0.022, AXIS - 2 * R - 0.008), [(0, R - 0.004), (0.003, R + 0.006), (0.011, R + 0.006), (0.014, R - 0.004)], 36)
g.add("body", "polymer_green", bevel(turn(lid, -22, "X", (X, FRONT, AXIS - R - 0.004)), 0.0010, 2, 40))
g.add("body", "steel", sweep(smooth_path([(X, FRONT - 0.020, AXIS - R - 0.004), (X, FRONT + 0.006, AXIS - R - 0.018), (X, FRONT + 0.008, AXIS - R - 0.032)], 5), round_section(0.0014, 8)))

# ---------------------------------------------------------------- the seeker in the mouth of the tube, gone once fired
g.add("projectile", "steel_grey", turned(0.700, 0.748, 0.0378, 0.0280, 40, 0.0006))
g.add("projectile", "glass", lathe((X, 0.744, AXIS), (X, 0.800, AXIS), [(0, 0.0345), (0.006, 0.0335), (0.014, 0.0295), (0.022, 0.0225), (0.028, 0.0125), (0.0305, 0.0)], 36))
g.add("projectile", "bright", turned(0.744, 0.750, 0.0372, 0.0345, 40, 0.0004))

# ---------------------------------------------------------------- the grip-stock clipped under the tube
UNDER = AXIS - R
block = prism([(-0.128, UNDER + 0.006), (-0.116, 0.0150), (-0.072, 0.0060), (0.070, 0.0060), (0.112, 0.0200), (0.152, 0.0300), (0.162, UNDER + 0.006)], 0.0200, X)
cut(block, *[bevel(box((X + s * 0.0215, 0.020, 0.030), (0.006, 0.120, 0.022)), 0.005, 3) for s in (-1, 1)])
g.add("body", "paint_olive", bevel(block, 0.0030, 3))
for s in (-1, 1):
    for y, z in ((-0.104, 0.030), (-0.060, 0.016), (0.072, 0.016), (0.138, 0.040)):
        g.add("body", "steel_grey", screw((X + s * 0.0200, y, z), (s, 0, 0), 0.0042, 0.0009, "hex"))
    g.add("body", "steel", bevel(box((X + s * 0.0180, 0.028, 0.0300), (0.0030, 0.060, 0.0120)), 0.0012, 2))
for y in (-0.112, 0.146):
    g.add("body", "steel", turned(y - 0.010, y + 0.010, R + 0.0035, R - 0.001))
# Selector and the ready lamp's switch on the left.
g.add("body", "steel", bevel(prism([(-0.094, 0.026), (-0.062, 0.028), (-0.056, 0.036), (-0.062, 0.042), (-0.094, 0.038)], 0.0026, X - 0.0222), 0.0010, 2))
g.add("body", "red_paint", screw((X - 0.0250, -0.066, 0.035), (-1, 0, 0), 0.0034, 0.0012, "plain"))
g.add("body", "white_paint", text("SAFE   ARM", (X - 0.0188, 0.032, 0.0345), 0.0066, (-1, 0, 0), (0, -1, 0), 0.0001))

handle = grip((-0.046, 0.012), lean=17, length=0.108, width=0.0160, depth=0.0235, fingers=3)
move(handle, (X, 0, 0))
g.add("body", "polymer_green", handle)
panel = keep(move(grip((-0.046, 0.012), lean=17, length=0.108, width=0.0165, depth=0.0235, fingers=3), (X, 0, 0)),
             side([(-0.060, -0.012), (-0.034, -0.018), (-0.050, -0.076), (-0.086, -0.080)], X))
g.add("body", "polymer_green_checker", panel)
g.add("body", "steel", move(guard_bow([(-0.030, 0.008), (-0.031, -0.016), (-0.018, -0.030), (0.012, -0.033), (0.038, -0.028), (0.050, -0.012), (0.054, 0.008)], 0.0120, 0.0040), (X, 0, 0)))
g.add("trigger", "steel_grey", move(trigger(0.0, 0.009, -0.020, 0.0035), (X, 0, 0)))
a = math.radians(17)
foot = (-0.046 - math.sin(a) * 0.107, 0.012 - math.cos(a) * 0.107)
g.add("body", "steel", bevel(loft([oval((X, foot[0] - math.sin(a) * d, foot[1] - math.cos(a) * d), 0.0172, 0.0285, n=28, power=2.8, tilt=73) for d in (0.0, 0.0070)]), 0.0016, 2))

# ---------------------------------------------------------------- the ball: battery and coolant, screwed in at an angle
BALL = (X - 0.004, 0.188, -0.001)
RADIUS = 0.0440
neck = Vector((0.0, -0.40, 0.92)).normalized()
centre = Vector(BALL)
profile = [(RADIUS - RADIUS * math.cos(math.pi * i / 18), RADIUS * math.sin(math.pi * i / 18)) for i in range(19)]
g.add("body", "paint_black", bevel(lathe(centre - neck * RADIUS, centre + neck * RADIUS, profile, 36), 0.0004, 1, 40))
g.add("body", "steel", knob(centre + neck * (RADIUS - 0.004), centre + neck * (RADIUS + 0.014), 0.0185, 20, 0.0012))
g.add("body", "steel_grey", rod(centre + neck * (RADIUS + 0.012), centre + neck * (RADIUS + 0.030), 0.0105, n=20))
g.add("body", "steel", lathe(centre - neck * 0.004, centre + neck * 0.004, [(0, RADIUS - 0.001), (0, RADIUS + 0.0012), (0.008, RADIUS + 0.0012), (0.008, RADIUS - 0.001)], 36))
g.add("body", "brass", screw(centre - neck * (RADIUS - 0.001), -neck, 0.0090, 0.0030, "hex"))
g.add("body", "white_paint", text("9B17  0386", (BALL[0] - RADIUS - 0.0008, BALL[1], BALL[2] - 0.012), 0.0085, (-1, 0, 0), (0, -1, 0), 0.0001))

# ---------------------------------------------------------------- frame sights on the left of the tube
def mount(y, top):
    """A clamp round the tube with an arm out to the sight line."""
    g.add("body", "steel", turned(y - 0.012, y + 0.012, R + 0.0036, R - 0.001))
    ring = lambda yy: [(-0.0090, yy, top), (0.0090, yy, top), (X - R * 0.62, yy, AXIS + R * 0.80), (X - R * 0.92, yy, AXIS + R * 0.36)]
    g.add("body", "steel", bevel(loft([ring(y - 0.010), ring(y + 0.010)]), 0.0014, 2))
    g.add("body", "steel_grey", rod((-0.0130, y, top + 0.003), (0.0130, y, top + 0.003), 0.0044, n=14))


mount(FORESIGHT, 0.1400)
frame = [(-0.0190, FORESIGHT, 0.1440), (-0.0190, FORESIGHT, SIGHT + 0.0090), (-0.0130, FORESIGHT, SIGHT + 0.0160), (0.0130, FORESIGHT, SIGHT + 0.0160),
         (0.0190, FORESIGHT, SIGHT + 0.0090), (0.0190, FORESIGHT, 0.1440)]
g.add("body", "steel", bevel(sweep(frame, flat_section(0.0040, 0.0034), up=(0, 1, 0)), 0.0007, 1))
g.add("body", "steel", rod((0, FORESIGHT, 0.142), (0, FORESIGHT, SIGHT), 0.0019, 0.0013, n=12))
for s in (-1, 1):
    g.add("body", "steel", rod((s * 0.0170, FORESIGHT, SIGHT - 0.008), (s * 0.0062, FORESIGHT, SIGHT - 0.008), 0.0007, n=8))

mount(REARSIGHT, 0.1420)
g.add("body", "steel", notch(REARSIGHT, SIGHT, 0.0125, 0.0068, 0.0068, SIGHT - 0.1450, 0.0042))
for s in (-1, 1):
    g.add("body", "steel", bevel(box((s * 0.0140, REARSIGHT, SIGHT - 0.006), (0.0030, 0.0090, 0.026)), 0.0009, 1))
# The lamp that lights when the seeker has a lock.
g.add("body", "steel_grey", rod((-0.021, REARSIGHT, 0.158), (-0.021, REARSIGHT - 0.010, 0.158), 0.0062, n=18))
g.add("body", "red_paint", lathe((-0.021, REARSIGHT - 0.0098, 0.158), (-0.021, REARSIGHT - 0.0145, 0.158), [(0, 0.0046), (0.002, 0.0042), (0.0038, 0.0024), (0.0046, 0.0)], 16))
g.add("body", "steel", bevel(box((-0.0145, REARSIGHT, 0.155), (0.010, 0.0085, 0.011)), 0.0014, 2))

# ---------------------------------------------------------------- sling and stencils
for y in (0.520, -0.400):
    g.add("body", "steel", turned(y - 0.008, y + 0.008, R + 0.0026, R - 0.001))
    g.add("body", "steel_grey", bevel(box(around(200, R + 0.0055, y), (0.008, 0.018, 0.022), (0, 20, 0)), 0.0016, 2))
g.add("body", "cloth", strap([around(200, R + 0.008, 0.520), (-0.004, 0.450, 0.046), (0.004, 0.330, 0.016), (0.006, 0.200, -0.070),
    (0.006, -0.100, -0.072), (-0.002, -0.300, 0.020), around(200, R + 0.008, -0.400)]))
for words, y, angle, high, colour in (
        ("9M36  STRELA-3", 0.175, 160, 0.0125, "white_paint"), ("No 84-1173   05-81", 0.175, 141, 0.0085, "white_paint"),
        ("FRONT  >>", 0.575, 165, 0.0105, "white_paint"), ("BACK BLAST", -0.455, 150, 0.0125, "yellow_paint"),
        ("KEEP CLEAR", -0.455, 172, 0.0100, "yellow_paint")):
    g.add("body", colour, stencil(words, y, angle, R, high, AXIS, X))
for y in (0.440, 0.450):
    g.add("body", "yellow_paint", turned(y, y + 0.005, R + 0.0002, R - 0.001, 32, 0.0001))

for name, at in {"sight_rear": (0, REARSIGHT, SIGHT), "sight_front": (0, FORESIGHT, SIGHT), "muzzle": (X, FRONT, AXIS), "breech": (X, BACK, AXIS),
                 "grip": (X, -0.063, -0.038), "guard": (X, 0.340, AXIS - R), "load_point": (X, 0.300, AXIS - R), "trigger_pivot": (X, 0.002, 0.011)}.items():
    g.point(name, at)
finish(g, 2048, hold="TUBE", feed="SWAP", chamber="NONE", locks_open=False, flash=1.8, hip_offset=(-0.016, 0, -0.026),
    eye_relief=0.22, grip_lean=17, guard_half=R)
