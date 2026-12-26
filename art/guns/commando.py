"""XM177E2 carbine: short barrel with the long flash moderator, round ribbed handguard, sliding stock. 0.76 m long.

Barrel 267 mm (from the chamber at y 0.093 to 0.360), moderator to y 0.455, butt at y -0.305, sight radius 0.38.
"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _ar import *

g = Gun("commando")
FRONT = 0.328      # front post
HG0, HG1 = 0.157, 0.280

upper(g)
lower(g, "BG 67-2213", "AUTO")
grip_at = a1_grip(g)
load = stanag(g)
carry_handle(g)
barrel_nut(g, UPPER_FRONT, 0.158, 0.0282)
front_base(g, FRONT, 0.0088)

# ---------------------------------------------------------------- barrel and the long moderator
g.add("body", "steel", lathe((0, 0.140, BORE), (0, 0.362, BORE), [(0, 0.0125), (0.030, 0.0125), (0.033, 0.0088), (0.222, 0.0088)], 24))
profile = [(0, 0.0104), (0.0100, 0.0104), (0.0105, 0.0090), (0.0145, 0.0090), (0.0160, 0.0122)]
for i in range(4):
    at = 0.0210 + i * 0.0090
    profile += [(at, 0.0122), (at + 0.0012, 0.0110), (at + 0.0030, 0.0110), (at + 0.0042, 0.0122)]
profile += [(0.0600, 0.0122), (0.0615, 0.0134), (0.1000, 0.0134), (0.1030, 0.0118), (0.1030, 0.0056), (0.0780, 0.0056)]
moderator = lathe((0, 0.352, BORE), (0, 0.455, BORE), profile, 22)
cut(moderator, *[turn(bevel(box((0, 0.4375, BORE + 0.0130), (0.0036, 0.0270, 0.0150)), 0.0016, 1), 90 * i + 45, "Y", (0, 0, BORE)) for i in range(4)])
g.add("body", "steel", moderator)
g.add("body", "dark", rod((0, 0.4280, BORE), (0, 0.4290, BORE), 0.0110, n=20))
g.add("body", "steel_grey", screw((0, 0.3600, BORE + 0.0102), (0, 0, 1), 0.0020, 0.0006, "plain"))

# ---------------------------------------------------------------- round handguard: two halves with rings round them
profile = [(0, 0.0235), (0.0030, 0.0252)]
pitch = (HG1 - HG0 - 0.016) / 11
for i in range(11):
    at = 0.0080 + i * pitch
    profile += [(at, 0.0252), (at + 0.0012, 0.0268), (at + pitch * 0.62, 0.0268), (at + pitch * 0.62 + 0.0012, 0.0252)]
profile += [(HG1 - HG0 - 0.003, 0.0252), (HG1 - HG0, 0.0232)]
guard = lathe((0, HG0, BORE), (0, HG1, BORE), profile, 22)
vents = []
for i in range(4):
    y = HG0 + 0.0235 + i * 0.0188
    for angle in (-32, 32, 180):
        vents.append(turn(bevel(box((0, y, BORE + 0.0265), (0.0056, 0.0140, 0.0100)), 0.0026, 1), angle, "Y", (0, 0, BORE)))
cut(guard, *vents)
g.add("body", "polymer", guard)
g.add("body", "dark", rod((0, HG0 + 0.004, BORE), (0, HG1 - 0.004, BORE), 0.0212, n=24))
for s in (-1, 1):
    g.add("body", "dark", box((s * 0.02665, (HG0 + HG1) / 2, BORE), (0.0005, HG1 - HG0 - 0.006, 0.0012)))
cap = lathe((0, HG1 - 0.002, BORE), (0, HG1 + 0.009, BORE), [(0, 0.0250), (0.005, 0.0250), (0.007, 0.0196), (0.011, 0.0150)], 30)
g.add("body", "steel", bevel(cap, 0.0008, 1, 40))
g.add("body", "steel_grey", rod((0, HG1, BORE + 0.0215), (0, FRONT - 0.02, BORE + 0.0215), 0.0028, n=10))

# ---------------------------------------------------------------- sliding stock: vinyl-dipped aluminium on the tube
buffer_tube(g, -0.2400, 2)
body = prism([(-0.3000, 0.0700), (-0.2050, 0.0710), (-0.1830, 0.0685), (-0.1780, 0.0600), (-0.1780, 0.0380), (-0.1900, 0.0300), (-0.2150, 0.0240),
              (-0.2860, -0.0400), (-0.2960, -0.0450), (-0.3000, -0.0420)], 0.0185)
window = prism([(-0.2840, -0.0180), (-0.2840, 0.0260), (-0.2400, 0.0260), (-0.2440, 0.0180)], 0.05)
cut(body, window)
cut(body, *[bevel(box((s * 0.0190, -0.2500, 0.0470), (0.0050, 0.0720, 0.0130)), 0.0040, 2) for s in (-1, 1)])
g.add("body", "polymer", bevel(body, 0.0048, 2))
g.add("body", "steel", bevel(box((0, -0.2520, 0.0712), (0.0110, 0.0800, 0.0022)), 0.0009, 2))
plate = prism([(-0.3050, -0.0420), (-0.2995, -0.0440), (-0.2995, 0.0705), (-0.3050, 0.0680)], 0.0175)
cut(plate, *[box((0, -0.3055, -0.0330 + i * 0.0155), (0.05, 0.0024, 0.0034)) for i in range(7)])
g.add("body", "steel_grey", bevel(plate, 0.0008, 1))
# The release lever under the front and the pin it works.
lever = prism([(-0.1850, 0.0305), (-0.1855, 0.0250), (-0.2040, 0.0160), (-0.2250, 0.0045), (-0.2290, 0.0090), (-0.2090, 0.0215), (-0.2050, 0.0280)], 0.0056)
g.add("body", "steel_grey", bevel(lever, 0.0012, 2))
g.add("body", "steel_grey", *pins([(-0.1945, 0.0345), (-0.2750, 0.0520)], 0.0183, 0.0028, 0.0006))
g.add("body", "steel_grey", sling_loop((0, -0.2830, -0.0430), 0.022, 0.012, 0.0015))

for name, at in {"sight_rear": (0, -0.0520, SIGHT), "sight_front": (0, FRONT, SIGHT), "muzzle": (0, 0.455, BORE), "port": (0.018, 0.043, 0.052),
                 "handle": (-0.019, 0.022, 0.040), "grip": grip_at, "guard": (0, 0.220, BORE - 0.027), "load_point": load, "trigger_pivot": (0, 0.002, 0.016)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="CATCH", handle_pull=(0, -0.060, 0), bolt_travel=0.070, locks_open=True,
         eye_relief=0.155, peep=0.0072, grip_lean=25, guard_half=0.0268)
