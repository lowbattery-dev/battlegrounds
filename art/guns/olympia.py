"""Over-and-under 12 gauge sporting gun: blued barrels, ventilated rib, engraved silver action, walnut. 1.15 m."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _heavy import *

# Real sizes (m): overall 1.15, barrels 0.71 (28 in), length of pull 0.37, action 40 mm wide.
# The two bores are 24 mm apart; the barrels hinge on a pin low at the front of the action.
g = Gun("olympia")
UNDER, OVER = 0.0400, 0.0642
BREECH, MUZZLE = 0.064, 0.770
SIGHT = 0.1010
RIB = 0.0880
HALF = 0.0205

# ---------------------------------------------------------------- the action: silver, with our own scrolls
frame = prism([(-0.058, 0.0130), (-0.030, 0.0030), (0.096, 0.0030), (0.112, 0.0085), (0.117, 0.0190), (0.114, 0.0272),
               (BREECH, 0.0272), (BREECH, 0.0700), (0.056, 0.0775), (-0.030, 0.0790), (-0.058, 0.0720)], HALF)
# Scallop where the action meets the wood, and the flats milled into the sides.
cut(frame, *[rod((s * 0.04, -0.068, 0.045), (s * 0.014, -0.068, 0.045), 0.015, n=28) for s in (-1, 1)])
cut(frame, *[box((s * (HALF + 0.0015), 0.006, 0.040), (0.0046, 0.092, 0.050)) for s in (-1, 1)])
g.add("body", "bright", bevel(frame, 0.0022, 3))
PLATE = HALF - 0.0008
for s in (-1, 1):
    plate = prism([(-0.046, 0.022), (-0.030, 0.0125), (0.048, 0.0125), (0.054, 0.030), (0.052, 0.062), (0.030, 0.069), (-0.034, 0.069), (-0.050, 0.052)], 0.0009, s * PLATE)
    g.add("body", "bright", bevel(plate, 0.0007, 2))
    x = s * (PLATE + 0.0009)
    border = [(-0.042, 0.024), (-0.028, 0.0165), (0.044, 0.0165), (0.049, 0.031), (0.047, 0.059), (0.028, 0.065), (-0.032, 0.065), (-0.045, 0.051), (-0.042, 0.024)]
    g.add("body", "steel", line(border, x), line([(0.0 + (y - 0.001) * 0.90, 0.041 + (z - 0.041) * 0.86) for y, z in border], x, 0.00022))
    for y, z, r, turns, start, way in ((0.022, 0.047, 0.0155, 2.2, 3.4, 1), (-0.012, 0.035, 0.0135, 2.0, 0.3, -1), (0.031, 0.026, 0.0080, 1.7, 1.6, -1),
                                       (-0.022, 0.054, 0.0090, 1.8, 4.4, 1), (0.000, 0.058, 0.0055, 1.5, 0.0, -1), (0.012, 0.023, 0.0055, 1.5, 2.6, 1), (-0.035, 0.038, 0.0060, 1.6, 2.0, 1)):
        g.add("body", "steel", scroll(y, z, r, turns, x, start, way))
    # Leaves off the stems.
    for y, z, a in ((0.006, 0.040, 0.7), (0.010, 0.052, 2.2), (-0.004, 0.047, -1.9), (0.040, 0.040, 1.5), (0.038, 0.057, -0.4), (-0.030, 0.025, -0.6), (0.020, 0.029, -2.4)):
        for turn_ in (-0.45, 0.0, 0.45):
            g.add("body", "steel", line([(y, z), (y + 0.0055 * math.cos(a + turn_), z + 0.0055 * math.sin(a + turn_))], x, 0.00028, 5))
    # The hinge pin and the two lock pins.
    g.add("body", "steel_grey", screw((s * HALF, 0.100, 0.0150), (s, 0, 0), 0.0058, 0.0008, "plain"))
    g.add("body", "steel_grey", screw((s * PLATE, -0.038, 0.060), (s, 0, 0), 0.0028, 0.0010, "slot"), screw((s * PLATE, 0.042, 0.020), (s, 0, 0), 0.0024, 0.0010, "plain"))
    # The shoulders of the standing breech, rounded like the barrels.
    g.add("body", "bright", bevel(rod((s * 0.0128, 0.030, 0.0690), (s * 0.0128, BREECH - 0.0002, 0.0690), 0.0083, n=20), 0.0016, 2, 40))
g.add("body", "dark", rod((0, BREECH + 0.0002, OVER), (0, BREECH - 0.001, OVER), 0.0016, n=10), rod((0, BREECH + 0.0002, UNDER), (0, BREECH - 0.001, UNDER), 0.0016, n=10))
g.add("body", "dark", text("OLYMPIA 12/70", (0, 0.070, 0.0031), 0.0050, (0, 0, -1), (0, 1, 0), 0.0001))

# Top tang with the safety, and the long lower tang under the wrist.
tang = prism([(-0.056, 0.0720), (-0.056, 0.0782), (-0.100, 0.0600), (-0.108, 0.0555), (-0.104, 0.0520)], 0.0078)
g.add("body", "bright", bevel(tang, 0.0012, 2))
g.add("body", "steel", bevel(box((0, -0.0725, 0.0728), (0.0085, 0.0145, 0.0042), (21, 0, 0)), 0.0012, 2))
g.add("body", "steel", *[bevel(box((0, y, z), (0.0090, 0.0012, 0.0016), (21, 0, 0)), 0.0003, 1) for y, z in ((-0.0755, 0.0739), (-0.0725, 0.0751), (-0.0695, 0.0762))])
g.add("body", "steel_grey", screw((0, -0.096, 0.0618), (0, -0.4, 1), 0.0030, 0.0008))
g.add("body", "bright", bevel(prism([(-0.040, 0.0075), (-0.040, 0.0140), (-0.120, -0.0105), (-0.124, -0.0165)], 0.0075), 0.001, 2))

# Trigger and its long guard.
g.add("body", "steel", guard_bow([(-0.047, 0.010), (-0.050, -0.006), (-0.040, -0.0245), (-0.012, -0.0310), (0.020, -0.0285), (0.036, -0.012), (0.040, 0.006)], 0.0095, 0.0024))
g.add("trigger", "bright", trigger(0.0, 0.012, -0.019, 0.0031))

# The opening lever on top: it turns to the right to break the gun open.
lever = prism([(-0.006, 0.0792), (-0.006, 0.0838), (-0.030, 0.0840), (-0.058, 0.0852), (-0.062, 0.0822), (-0.056, 0.0806), (-0.030, 0.0792)], 0.0048)
pad = loft([oval((0, y, 0.0855), w, 0.0022, n=20, power=2.6) for y, w in ((-0.064, 0.0040), (-0.059, 0.0078), (-0.048, 0.0076), (-0.040, 0.0042))])
g.add("handle", "steel", bevel(lever, 0.0011, 2), bevel(pad, 0.0006, 2, 40))
g.add("handle", "steel_grey", screw((0, -0.009, 0.0836), (0, 0, 1), 0.0048, 0.0010))
g.add("handle", "steel_grey", *[bevel(box((0, y, 0.0880), (0.0105, 0.0010, 0.0010)), 0.0003, 1) for y in (-0.059, -0.0555, -0.052, -0.0485)])

# ---------------------------------------------------------------- barrels, monoblock and ribs (they tip open)
for z, r0, r1 in ((OVER, 0.0138, 0.0112), (UNDER, 0.0138, 0.0112)):
    tube = lathe((0, BREECH + 0.0004, z), (0, MUZZLE, z), [(0, 0.0103), (0, r0), (0.070, r0), (0.086, 0.0128), (0.330, 0.0118), (0.680, r1), (0.7048, r1), (0.7056, r1 - 0.0008), (0.7056, 0.0093), (0.660, 0.0093)], 32)
    g.add("barrels", "steel", bevel(tube, 0.0004, 1, 40))
    g.add("barrels", "dark", rod((0, BREECH + 0.001, z), (0, BREECH + 0.0016, z), 0.0106, n=24), rod((0, MUZZLE - 0.045, z), (0, MUZZLE - 0.044, z), 0.0095, n=24))
    g.add("barrels", "steel_grey", ears((0, BREECH + 0.0006, z), 0.0113, 0.0016, 0.0014, 0, 360, 28))
mono = prism([(BREECH + 0.0006, 0.0272), (0.150, 0.0285), (0.158, 0.040), (0.150, 0.070), (BREECH + 0.0006, 0.070)], 0.0112)
cut(mono, rod((0, 0.0, OVER), (0, 0.2, OVER), 0.0108), rod((0, 0.0, UNDER), (0, 0.2, UNDER), 0.0108))
g.add("barrels", "steel", bevel(mono, 0.0016, 2))
for s in (-1, 1):
    # Side ribs closing the gap between the two tubes.
    g.add("barrels", "steel", bevel(loft([oval((s * x, y, (OVER + UNDER) / 2), 0.0022, 0.0052, n=16, power=3.0) for y, x in ((0.146, 0.0098), (0.340, 0.0088), (0.762, 0.0081))]), 0.0005, 1, 40))
g.add("barrels", "steel_grey", prism([(BREECH + 0.0005, 0.0480), (BREECH + 0.0075, 0.0485), (BREECH + 0.0075, 0.0555), (BREECH + 0.0005, 0.056)], 0.0016, 0.0118))
g.add("barrels", "dark", text("No 40816  FULL  MOD", (-0.01122, 0.108, 0.052), 0.0050, (-1, 0, 0), (0, -1, 0), 0.00012))
# The ventilated rib: a matted strip on little posts.
rib = prism([(BREECH + 0.0006, RIB), (MUZZLE - 0.002, RIB), (MUZZLE - 0.002, RIB - 0.0024), (BREECH + 0.0006, RIB - 0.0024)], 0.0047)
g.add("barrels", "steel_stipple", bevel(rib, 0.0006, 2))
for s in (-1, 1):
    g.add("barrels", "steel", line([(BREECH + 0.004, RIB - 0.0001), (MUZZLE - 0.006, RIB - 0.0001)], s * 0.0031, 0.00035))
g.add("barrels", "steel", bevel(prism([(BREECH + 0.0006, 0.0745), (0.090, 0.0750), (0.120, RIB - 0.002), (BREECH + 0.0006, RIB - 0.002)], 0.0042), 0.0006, 1))
for i in range(13):
    y = 0.150 + i * 0.0498
    g.add("barrels", "steel", bevel(box((0, y, 0.0815), (0.0072, 0.0095, 0.0094)), 0.0012, 2))
# The bead on its short stalk.
g.add("barrels", "steel_grey", rod((0, MUZZLE - 0.008, RIB - 0.001), (0, MUZZLE - 0.008, SIGHT - 0.0030), 0.0015, n=12))
g.add("barrels", "brass", lathe((0, MUZZLE - 0.008, SIGHT - 0.0052), (0, MUZZLE - 0.008, SIGHT + 1), [(0, 0.0006), (0.0008, 0.0022), (0.0026, 0.0029), (0.0044, 0.0023), (0.0053, 0.0004)], 16))

# ---------------------------------------------------------------- fore-end, on the barrels
FORE = [(0.1175, 0.0232, 0.0600, 0.0085, 3.2), (0.135, 0.0250, 0.0615, 0.0060, 3.0), (0.190, 0.0246, 0.0612, 0.0092, 2.8),
        (0.260, 0.0232, 0.0605, 0.0130, 2.8), (0.330, 0.0212, 0.0595, 0.0170, 2.6), (0.365, 0.0190, 0.0575, 0.0205, 2.4), (0.378, 0.0140, 0.0535, 0.0260, 2.2)]
fore = slices(FORE, 36)
# A groove along each side for the fingertips.
cut(fore, *[sweep([(s * 0.0262, y, z) for y, z in ((0.150, 0.0450), (0.200, 0.0460), (0.300, 0.0465), (0.340, 0.0470))], round_section(0.0042, 12)) for s in (-1, 1)])
g.add("barrels", "wood", bevel(fore, 0.0008, 2, 45))
panel = keep(slices(swell(FORE, 0.00045), 36), side([(0.155, 0.000), (0.300, 0.000), (0.326, 0.022), (0.300, 0.0385), (0.165, 0.0385), (0.142, 0.020)]))
g.add("barrels", "wood_dark_checker", bevel(panel, 0.0003, 1, 50))
g.add("barrels", "steel", bevel(prism([(0.1145, 0.0090), (0.1175, 0.0085), (0.1175, 0.0500), (0.1145, 0.0500)], 0.0225), 0.0012, 2))
g.add("barrels", "bright", bevel(box((0, 0.248, 0.0125), (0.0105, 0.040, 0.0034), (4.5, 0, 0)), 0.0014, 3))
g.add("barrels", "steel_grey", screw((0, 0.236, 0.0100), (0, 0, -1), 0.0030, 0.0010), screw((0, 0.150, 0.0062), (0, 0, -1), 0.0034, 0.0006))

# ---------------------------------------------------------------- stock with a half pistol grip
STOCK = [(-0.052, 0.0196, 0.0720, 0.0110, 3.6), (-0.068, 0.0188, 0.0668, 0.0060, 3.0), (-0.090, 0.0168, 0.0545, -0.0070, 2.4),
         (-0.112, 0.0172, 0.0482, -0.0270, 2.4), (-0.132, 0.0183, 0.0462, -0.0520, 2.5), (-0.144, 0.0180, 0.0462, -0.0565, 2.5),
         (-0.162, 0.0178, 0.0478, -0.0440, 2.4), (-0.190, 0.0196, 0.0500, -0.0450, 2.4), (-0.240, 0.0222, 0.0478, -0.0640, 2.5),
         (-0.300, 0.0226, 0.0448, -0.0840, 2.7), (-0.358, 0.0222, 0.0422, -0.0995, 2.9)]
g.add("body", "wood", bevel(slices(STOCK, 40), 0.0008, 2, 45))
panel = keep(slices(swell(STOCK, 0.00045), 40), side([(-0.066, 0.040), (-0.098, 0.040), (-0.142, 0.010), (-0.150, -0.028), (-0.128, -0.046), (-0.094, -0.004), (-0.070, 0.016)]))
g.add("body", "wood_dark_checker", bevel(panel, 0.0003, 1, 50))
# The cap on the grip, the spacer and the recoil pad.
g.add("body", "bakelite", bevel(prism([(-0.126, -0.0455), (-0.137, -0.0578), (-0.147, -0.0590), (-0.157, -0.0505), (-0.150, -0.0455), (-0.136, -0.0430)], 0.0148), 0.0022, 3))
g.add("body", "white_paint", slices([(-0.3578, 0.0224, 0.0424, -0.0997, 2.9), (-0.3602, 0.0224, 0.0424, -0.0997, 2.9)], 40))
g.add("body", "rubber", bevel(slices([(-0.3600, 0.0226, 0.0426, -0.1000, 2.9), (-0.374, 0.0222, 0.0420, -0.0990, 2.9), (-0.380, 0.0200, 0.0390, -0.0955, 3.0)], 40), 0.0012, 2, 45))
g.add("body", "steel_grey", screw((0, -0.3802, 0.020), (0, -1, 0), 0.0050, 0.0006, "cross"), screw((0, -0.3802, -0.074), (0, -1, 0), 0.0050, 0.0006, "cross"))
g.add("body", "steel_grey", sling_loop((0, -0.285, -0.0785), 0.024, 0.012))

# ---------------------------------------------------------------- shell and points
shell(g, "round", (0, 0, 0), "red_paint", 0.0680)

for name, at in {"sight_rear": (0, BREECH + 0.006, SIGHT), "sight_front": (0, MUZZLE - 0.008, SIGHT), "muzzle": (0, MUZZLE, (OVER + UNDER) / 2),
                 "grip": (0, -0.094, 0.000), "guard": (0, 0.215, 0.0100), "load_point": (0, BREECH + 0.004, (OVER + UNDER) / 2),
                 "handle": (0, -0.052, 0.087), "trigger_pivot": (0, 0.002, 0.013), "hinge_barrels": (0, 0.100, 0.0150), "hinge_lever": (0, -0.009, 0.082)}.items():
    g.point(name, at)
finish(g, 2048, hold="GUARD", feed="BREAK", chamber="NONE", locks_open=False, brass=2, flash=1.3,
    eye_relief=0.26, grip_lean=60, stock_wrist=True, guard_half=0.0245, barrel_gap=(0, 0, OVER - UNDER))
