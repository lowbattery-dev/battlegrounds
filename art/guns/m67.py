"""M67 fragmentation grenade: olive steel ball, fuse, spoon lever, pin and pull ring. 0.064 m across."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _pistol import *

# In metres: ball 0.064 across, 0.090 tall over the fuse, origin in the middle of the ball, fuse up.
# The lever lies down the front (+y); the pin crosses the fuse and its ring hangs on the left.
R = 0.0320
NECK_Z = 0.0300
TOP = 0.0560

g = Gun("m67")
SURFACES["drab"] = dict(SURFACES["paint_olive"], base=(0.072, 0.086, 0.034), rough=(0.46, 0.66), wear=0.55, bump=0.25)
SURFACES["spoon_drab"] = dict(SURFACES["drab"], base=(0.066, 0.076, 0.032), wear=1.0)
SURFACES["yellow"] = dict(SURFACES["white_paint"], base=(0.80, 0.56, 0.03), wear=0.2)


def on_ball(angle, height, out):
    """A point on (or "out" metres off) the ball: angle round from the left side towards the front, height up."""
    lat = height / R
    r = R + out
    return Vector((-math.cos(angle) * math.cos(lat) * r, math.sin(angle) * math.cos(lat) * r, math.sin(lat) * r))


def printed(words, angle, height, size):
    """Stencilled letters wrapped round the ball."""
    flat = text(words, (0, 0, 0), size, (0, 0, 1), (1, 0, 0), 0.0)
    for v in flat.data.vertices:
        v.co = on_ball(angle + v.co.x / (R * math.cos(height / R)), height + v.co.y, 0.00022)
    return flat


# ---------------------------------------------------------------- ball
profile = []
for i in range(33):
    a = -math.pi / 2 + math.pi * i / 32
    profile.append((R + R * math.sin(a) * 0.985, max(R * math.cos(a), 0.0001)))
ball = lathe((0, 0, -R), (0, 0, R), profile, 56)
g.add("body", "drab", ball)
# The pressed seam round the middle.
seam = lathe((0, 0, -0.0009), (0, 0, 0.0009), [(0, R - 0.0004), (0.0004, R + 0.00035), (0.0014, R + 0.00035), (0.0018, R - 0.0004)], 56)
g.add("body", "drab", seam)
g.add("body", "yellow", printed("GRENADE HAND FRAG", 0.0, 0.0090, 0.0050), printed("DELAY  M67", 0.0, 0.0028, 0.0050), printed("COMP B", 0.0, -0.0068, 0.0046), printed("LOT KA-12-4", 0.0, -0.0130, 0.0040))
# The yellow band of a live high-explosive grenade, round the shoulder.
band_low, band_high = 0.0205, 0.0232
band = lathe((0, 0, band_low), (0, 0, band_high), [(0, math.sqrt(R * R - band_low ** 2) + 0.0001), (band_high - band_low, math.sqrt(R * R - band_high ** 2) + 0.0002)], 56)
g.add("body", "yellow", band)

# ---------------------------------------------------------------- fuse
g.add("body", "steel", bevel(lathe((0, 0, NECK_Z - 0.002), (0, 0, NECK_Z + 0.0075), [(0, 0.0125), (0.0050, 0.0125), (0.0060, 0.0112), (0.0095, 0.0112)], 36), 0.0004, 1, 40))
g.add("body", "steel_grey", knob((0, 0, NECK_Z + 0.0070), (0, 0, NECK_Z + 0.0115), 0.0098, 14, 0.0009))
body = prism([(-0.0095, 0.0405), (0.0080, 0.0405), (0.0105, 0.0440), (0.0105, 0.0520), (0.0060, TOP - 0.0012), (-0.0050, TOP - 0.0012), (-0.0095, 0.0515)], 0.0064)
g.add("body", "steel", bevel(body, 0.0016, 2))
g.add("body", "steel_grey", screw((0, -0.0040, TOP - 0.0013), (0, 0, 1), 0.0034, 0.0006, "slot"))
# Hinge of the striker at the back.
g.add("body", "steel_grey", bevel(rod((-0.0075, -0.0092, 0.0510), (0.0075, -0.0092, 0.0510), 0.0018, n=12), 0.0003, 1))

# ---------------------------------------------------------------- spoon: over the fuse and down the front of the ball
path = [(0, -0.0070, TOP + 0.0002), (0, 0.0040, TOP + 0.0004), (0, 0.0120, TOP - 0.0030), (0, 0.0160, 0.0480), (0, 0.0190, 0.0390)]
for h in (0.0262, 0.0205, 0.0140, 0.0070, 0.0000, -0.0060, -0.0110):
    p = on_ball(math.pi / 2, h, 0.0020)
    path.append((0, p.y, p.z))
spoon = sweep(path, flat_section(0.0128, 0.0014))
g.add("body", "spoon_drab", bevel(spoon, 0.0004, 2))
for s in (-1, 1):
    ear = prism([(-0.0100, 0.0490), (0.0030, 0.0510), (0.0030, TOP + 0.0006), (-0.0078, TOP + 0.0006)], 0.0006, s * 0.0069)
    g.add("body", "spoon_drab", bevel(ear, 0.0002, 1))

# ---------------------------------------------------------------- pin and pull ring
g.add("pin", "steel_grey", rod((-0.0100, 0.0000, 0.0478), (0.0098, 0.0000, 0.0478), 0.0012, n=12))
g.add("pin", "steel_grey", sweep(smooth_path([(0.0094, 0.0000, 0.0478), (0.0110, 0.0030, 0.0478), (0.0104, 0.0060, 0.0465)], 5), round_section(0.0009), up=(0, 0, 1)))
g.add("pin", "steel_grey", bevel(hoop((-0.0094, 0.0, 0.0478), 0.0022, 0.0009, "y", 16, 6), 0.0001, 1))
# The ring hangs from the pin's eye down the left side, clear of the ball.
g.add("pin", "bright", hoop((-0.0222, 0.0000, 0.0380), 0.0125, 0.0013, "y", 40, 8))

for name, at in {"sight_rear": (0, -0.01, 0.07), "sight_front": (0, 0.03, 0.07), "muzzle": (0, R, 0.0), "grip": (0, 0, 0),
                 "hinge_lever": (0, -0.0092, 0.0510)}.items():
    g.point(name, at)
g.finish(1024, hold="NONE", chamber="NONE", flash=0.0, grip_lean=0)
