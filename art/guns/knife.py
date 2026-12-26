"""Combat knife: clip-point parkerised blade with a bright edge, steel cross guard, stacked leather handle. 0.30 m."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _pistol import *

# In metres: 0.300 overall, 0.170 blade, 0.032 deep and 0.0050 thick, handle 0.112 long, about 0.031 by 0.025.
# The blade runs along +y with its edge down; the origin is the middle of the handle.
HILT = 0.0560          # front of the handle
ROOT_Y = 0.0620        # where the blade leaves the guard
TIP = 0.2320
THICK = 0.0025         # half thickness at the spine

g = Gun("knife")
SURFACES["blade_park"] = dict(SURFACES["steel"], base=(0.082, 0.086, 0.088), rough=(0.40, 0.60), metal=0.85, wear=0.5, worn=(0.42, 0.42, 0.42))
SURFACES["edge"] = dict(SURFACES["bright"], base=(0.72, 0.73, 0.74), metal=0.45, rough=(0.22, 0.36), wear=0.2)
SURFACES["leather"] = dict(SURFACES["bakelite"], base=(0.105, 0.052, 0.024), rough=(0.48, 0.70), worn=(0.24, 0.13, 0.06), wear=0.8, bump=0.8)

# ---------------------------------------------------------------- blade
# Along the knife: (y, spine z, grind line z, edge z, half thickness).
PROFILE = [(ROOT_Y, 0.0160, -0.0060, -0.0160, THICK), (0.0750, 0.0160, -0.0062, -0.0160, THICK), (0.0850, 0.0160, -0.0070, -0.0172, THICK),
           (0.1400, 0.0160, -0.0072, -0.0176, THICK), (0.1650, 0.0158, -0.0070, -0.0174, THICK), (0.1800, 0.0128, -0.0064, -0.0164, THICK * 0.92),
           (0.1950, 0.0098, -0.0050, -0.0140, THICK * 0.80), (0.2090, 0.0086, -0.0026, -0.0105, THICK * 0.62), (0.2210, 0.0090, 0.0012, -0.0046, THICK * 0.40),
           (TIP, 0.0104, 0.0102, 0.0100, 0.00012)]

flat = loft([[(-h, y, grind), (h, y, grind), (h, y, spine - 0.0006), (h * 0.55, y, spine), (-h * 0.55, y, spine), (-h, y, spine - 0.0006)]
             for y, spine, grind, edge, h in PROFILE])
# The blood groove down both sides.
fuller = [bevel(box((s * THICK, 0.1220, 0.0062), (0.0022, 0.0920, 0.0052)), 0.0010, 2) for s in (-1, 1)]
cut(flat, *fuller)
g.add("body", "blade_park", bevel(flat, 0.0002, 1, 45))
wedge = loft([[(-h, y, grind), (-0.00012, y, edge), (0.00012, y, edge), (h, y, grind)] for y, spine, grind, edge, h in PROFILE])
g.add("body", "edge", wedge)
# The sharpened top of the clip.
for s in (-1, 1):
    g.add("body", "edge", loft([[(s * h * 1.02, y, spine - drop), (s * h * 0.25, y, spine + 0.0002), (s * h * 0.20, y, spine - 0.0004)]
                                for y, spine, drop, h in ((0.1680, 0.01520, 0.0006, THICK), (0.1950, 0.0098, 0.0034, THICK * 0.80), (0.2210, 0.0090, 0.0026, THICK * 0.40))]))
g.add("body", "steel_grey", mark("MK 2  KA", (-THICK - 0.00005, 0.0780, -0.0012), 0.0044))

# ---------------------------------------------------------------- guard: a cross piece, the lower arm curled forward
cross = prism([(HILT, 0.0235), (ROOT_Y, 0.0235), (ROOT_Y + 0.0008, 0.0180), (ROOT_Y, -0.0185), (ROOT_Y + 0.0055, -0.0285), (ROOT_Y + 0.0020, -0.0305),
               (ROOT_Y - 0.0050, -0.0245), (HILT, -0.0190)], 0.0072)
g.add("body", "steel", bevel(cross, 0.0018, 3))

# ---------------------------------------------------------------- handle: leather washers, swelling in the middle
def washer(y, grow):
    t = (y + 0.0560) / (HILT + 0.0560)
    swell = math.sin(math.pi * min(max(t, 0.0), 1.0))
    hx = 0.0112 + 0.0018 * swell + grow
    hz = 0.0148 + 0.0022 * swell + 0.0012 * (1 - t) + grow
    return oval((0, y, 0.0), hx, hz, n=28, power=2.3)

rings = []
count = 14
step = (HILT + 0.0560) / count
for i in range(count):
    y = -0.0560 + i * step
    rings += [washer(y, -0.0009), washer(y + 0.0011, 0.0002), washer(y + step - 0.0011, 0.0002), washer(y + step - 0.0001, -0.0009)]
g.add("body", "leather", loft(rings))
for y in (-0.0556, HILT - 0.0014):
    g.add("body", "steel_grey", bevel(loft([washer(y - 0.0016, 0.0006), washer(y + 0.0016, 0.0006)]), 0.0005, 1))

# ---------------------------------------------------------------- pommel with its lanyard hole
def cap(y, hx, hz):
    return oval((0, y, 0.0), hx, hz, n=28, power=2.8)

pommel = loft([cap(-0.0680, 0.0096, 0.0128), cap(-0.0665, 0.0118, 0.0156), cap(-0.0600, 0.0126, 0.0170), cap(-0.0570, 0.0118, 0.0164)])
cut(pommel, rod((-0.02, -0.0628, -0.0095), (0.02, -0.0628, -0.0095), 0.0028, n=16))
g.add("body", "steel", bevel(pommel, 0.0007, 2))
g.add("body", "steel_grey", screw((0, -0.0680, 0.0010), (0, -1, 0), 0.0046, 0.0010, "slot"))

for name, at in {"sight_rear": (0, 0.0, 0.030), "sight_front": (0, 0.200, 0.030), "muzzle": (0, TIP, 0.010), "grip": (0, 0.0, 0.0)}.items():
    g.point(name, at)
g.finish(1024, hold="NONE", chamber="NONE", flash=0.0, grip_lean=0)
