"""RPK: stamped AK receiver, long heavy barrel, club-foot stock, bulged handguard, folded bipod, 40-round magazine. 1.04 m long.

Real sizes used: overall 1.04 m (butt at y -0.349, muzzle 0.710), barrel 0.590 m, sight radius 0.555 m,
sights 51 mm above the bore, receiver 33 mm wide, magazine on the AK's 0.33 m curve but 0.265 m long.
"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from parts import *
import _ak

g = Gun("rpk")
BORE = 0.052
SIGHT = 0.103
REAR, FRONT = 0.1035, 0.660
MUZZLE = 0.710
TUBE = 0.0835
HALF = 0.0163

# ---------------------------------------------------------------- stamped receiver, ribbed cover, selector
_ak.receiver(g, HALF, dimple=True)
_ak.top_cover(g, ribs=(-0.080, -0.058, -0.036, 0.042, 0.064))
g.add("body", "steel_grey", bevel(box((0, -0.1035, 0.0675), (0.0075, 0.005, 0.0085)), 0.001, 2))
_ak.selector(g, HALF)
_ak.rivets(g, ((-0.088, 0.024, 0.0030), (-0.072, 0.024, 0.0030), (-0.072, 0.047, 0.0028), (0.138, 0.024, 0.0032), (0.152, 0.024, 0.0032), (0.138, 0.046, 0.0028), (0.152, 0.046, 0.0028),
               (0.030, 0.021, 0.0022), (-0.004, 0.021, 0.0022), (0.052, 0.0215, 0.0020)), HALF)
# The reinforced front trunnion: a thicker plate riveted on each side.
for s in (-1, 1):
    g.add("body", "steel", bevel(prism([(0.130, 0.018), (0.162, 0.022), (0.162, 0.058), (0.130, 0.058)], 0.0009, s * (HALF + 0.0004)), 0.0007, 2))
# Markings and serial.
g.add("body", "white_paint", text("AB", (HALF + 0.00005, 0.0745, 0.0495), 0.0042, (1, 0, 0), (0, 1, 0), 0.00005), text("OD", (HALF + 0.00005, 0.0745, 0.0405), 0.0042, (1, 0, 0), (0, 1, 0), 0.00005))
g.add("body", "white_paint", text("KA 8305 1968", (-HALF - 0.00005, 0.024, 0.0485), 0.0052, (-1, 0, 0), (0, -1, 0), 0.00005))
# The side rail for a night sight, on the left of the receiver.
rail_plate = prism([(-0.040, 0.0225), (0.052, 0.0225), (0.052, 0.0405), (-0.040, 0.0405)], 0.0017, -HALF - 0.0016)
cut(rail_plate, box((-HALF - 0.0034, 0.006, 0.0315), (0.0016, 0.094, 0.0050)))
g.add("body", "steel", bevel(rail_plate, 0.0006, 1))
for y in (-0.030, 0.006, 0.042):
    g.add("body", "steel_grey", screw((-HALF - 0.0024, y, 0.0315), (-1, 0, 0), 0.0030, 0.0006, "plain"))

# ---------------------------------------------------------------- rear sight with its windage knob
block = prism([(0.090, 0.058), (0.168, 0.058), (0.170, 0.070), (0.166, 0.0800), (0.140, 0.0868), (0.112, 0.0935), (0.098, 0.0935), (0.090, 0.0880)], 0.0112)
g.add("body", "steel", bevel(block, 0.0009, 2))
leaf = prism([(0.100, 0.0940), (0.156, 0.0862), (0.160, 0.0880), (0.158, 0.0905), (0.108, 0.0985), (0.1005, 0.0985)], 0.0058)
g.add("body", "steel_grey", bevel(leaf, 0.0004, 2))
blade = box((0, REAR, SIGHT - 0.0037), (0.0170, 0.0042, 0.0074))
cut(blade, bevel(box((0, REAR, SIGHT + 0.0006), (0.0056, 0.01, 0.0092)), 0.0015, 3))
g.add("body", "steel", bevel(blade, 0.0004, 2))
g.add("body", "steel_grey", bevel(box((0, 0.128, 0.0948), (0.0165, 0.0085, 0.0062), (-8, 0, 0)), 0.0009, 2))
g.add("body", "steel", knob((-0.0085, 0.1085, 0.0962), (-0.0145, 0.1085, 0.0962), 0.0040, 14, 0.0005))
g.add("body", "steel_grey", screw((-0.0143, 0.1085, 0.0962), (-1, 0, 0), 0.0024, 0.0007))
for i in range(5):
    g.add("body", "white_paint", box((0.0025, 0.114 + i * 0.008, 0.0981 - i * 0.00118), (0.0030, 0.0008, 0.0004), (-8, 0, 0)))

# ---------------------------------------------------------------- heavy barrel, gas system, front sight
g.add("body", "steel", lathe((0, 0.150, BORE), (0, MUZZLE - 0.014, BORE), [(0, 0.0135), (0.030, 0.0135), (0.034, 0.0115), (0.190, 0.0112), (0.230, 0.0102), (0.546, 0.0100)], 28))
g.add("body", "steel", rod((0, 0.160, TUBE), (0, 0.362, TUBE), 0.0090))
neck = prism([(0.350, 0.042), (0.388, 0.042), (0.390, 0.056), (0.374, 0.076), (0.374, 0.0905), (0.348, 0.0905), (0.348, 0.060)], 0.0108)
g.add("body", "steel", bevel(neck, 0.0022, 3))
g.add("body", "steel", rod((0, 0.352, BORE), (0, 0.390, BORE), 0.0142), rod((0, 0.347, TUBE), (0, 0.376, TUBE), 0.0114))
for a in range(4):
    c, s = math.cos(a * 1.2 - 0.3), math.sin(a * 1.2 - 0.3)
    g.add("body", "dark", rod((c * 0.0094, 0.3435, TUBE + s * 0.0094), (c * 0.0098, 0.3435, TUBE + s * 0.0098), 0.0016, n=10))
# Cleaning rod under the barrel.
g.add("body", "steel_grey", rod((0, 0.330, 0.0345), (0, 0.575, 0.0345), 0.0026, n=12), rod((0, 0.575, 0.0345), (0, 0.583, 0.0345), 0.0036, n=12))
# Front sight: a tall tower on a collar, the post between two ears.
g.add("body", "steel", bevel(rod((0, 0.641, BORE), (0, 0.680, BORE), 0.0140, n=28), 0.0008, 2))
tower = prism([(0.644, 0.060), (0.678, 0.060), (0.672, 0.084), (0.651, 0.084)], 0.0064)
g.add("body", "steel", bevel(tower, 0.0012, 2))
hood = ears((0, FRONT, 0.0965), 0.0132, 0.0026, 0.0160, 126, 414, 30)
g.add("body", "steel", bevel(hood, 0.0005, 2))
g.add("body", "steel_grey", rod((0, FRONT, 0.082), (0, FRONT, SIGHT), 0.0017, 0.0014, n=14))
# Muzzle nut over the threads, with its two flats.
nut = lathe((0, MUZZLE - 0.024, BORE), (0, MUZZLE, BORE), [(0, 0.0106), (0.002, 0.0122), (0.022, 0.0122), (0.024, 0.0106), (0.024, 0.0050), (0.006, 0.0050)], 28)
cut(nut, box((0.0145, MUZZLE - 0.012, BORE), (0.0070, 0.014, 0.03)), box((-0.0145, MUZZLE - 0.012, BORE), (0.0070, 0.014, 0.03)))
g.add("body", "steel", bevel(nut, 0.0005, 2))
g.add("body", "dark", rod((0, MUZZLE - 0.016, BORE), (0, MUZZLE - 0.004, BORE), 0.0048, n=16))

# ---------------------------------------------------------------- bipod, folded back under the barrel
g.add("body", "steel", bevel(rod((0, 0.612, BORE), (0, 0.636, BORE), 0.0148, n=28), 0.0009, 2))
g.add("body", "steel", bevel(box((0, 0.624, BORE - 0.0175), (0.0260, 0.0200, 0.0130)), 0.0030, 3))
for s in (-1, 1):
    g.add("body", "steel_grey", screw((s * 0.0130, 0.624, BORE - 0.0190), (s, 0, 0), 0.0042, 0.0012, "hex"))
    leg_a, leg_b = (s * 0.0100, 0.620, BORE - 0.0205), (s * 0.0165, 0.368, 0.0150)
    g.add("body", "steel", rod(leg_a, leg_b, 0.0050, 0.0046, n=16))
    a, b = Vector(leg_a), Vector(leg_b)
    g.add("body", "steel", bevel(rod(a.lerp(b, 0.62), a.lerp(b, 0.66), 0.0064, n=16), 0.0006, 1))
    foot = prism([(0.336, 0.0100), (0.372, 0.0125), (0.372, 0.0180), (0.352, 0.0185), (0.336, 0.0150)], 0.0042, s * 0.0170)
    g.add("body", "steel", bevel(foot, 0.0012, 2))
# The clip that holds the folded legs.
g.add("body", "steel_grey", bevel(box((0, 0.440, 0.0210), (0.0280, 0.0070, 0.0036)), 0.0010, 2))
g.add("body", "steel_grey", bevel(box((0, 0.440, 0.0340), (0.0050, 0.0060, 0.0240)), 0.0010, 2))
g.add("body", "steel", bevel(rod((0, 0.433, BORE), (0, 0.447, BORE), 0.0122, n=24), 0.0006, 1))

# ---------------------------------------------------------------- wood: bulged handguard, upper, club-foot stock
def guard(y, w, top, bottom, power=3.0):
    return oval((0, y, (top + bottom) / 2), w, (top - bottom) / 2, n=32, power=power)
lower = loft([guard(0.168, 0.0196, 0.0600, 0.0210), guard(0.174, 0.0212, 0.0606, 0.0196), guard(0.200, 0.0236, 0.0612, 0.0110), guard(0.235, 0.0258, 0.0615, 0.0040),
              guard(0.270, 0.0256, 0.0615, 0.0050), guard(0.305, 0.0232, 0.0610, 0.0140), guard(0.334, 0.0210, 0.0605, 0.0200), guard(0.3385, 0.0200, 0.0600, 0.0214)])
grooves = [sweep([(s * 0.0258, y, 0.0385) for y in (0.198, 0.208, 0.255, 0.300, 0.310)], [(0.0016, -0.0038), (-0.0016, -0.0032), (-0.0016, 0.0032), (0.0016, 0.0038)]) for s in (-1, 1)]
cut(lower, *grooves)
g.add("body", "wood", bevel(lower, 0.0009, 2, 40))
upper = loft([oval((0, y, 0.0790), w, h, n=28, power=2.5) for y, w, h in ((0.180, 0.0152, 0.0165), (0.183, 0.0164, 0.0178), (0.230, 0.0184, 0.0198), (0.290, 0.0176, 0.0190), (0.334, 0.0162, 0.0172), (0.3365, 0.0150, 0.0162))])
cut(upper, box((0, 0.25, 0.0530), (0.06, 0.2, 0.020)))
vents = []
for y in (0.230, 0.270):
    for s in (-1, 1):
        vents.append(bevel(box((s * 0.0167, y, 0.0840), (0.012, 0.0240, 0.0064)), 0.0030, 3))
cut(upper, *vents)
g.add("body", "wood", bevel(upper, 0.0009, 2, 40))
g.add("body", "steel", bevel(loft([guard(0.3382, 0.0214, 0.0612, 0.0192), guard(0.3500, 0.0206, 0.0608, 0.0205)]), 0.0008, 2))
g.add("body", "steel", bevel(loft([oval((0, y, 0.0790), 0.0170, 0.0182, n=28, power=2.5) for y in (0.1735, 0.1815)]), 0.0006, 2))
g.add("body", "steel_grey", rod((0.018, 0.344, 0.040), (0.0248, 0.344, 0.040), 0.0028, n=14))

# Club foot: the comb runs on, the underside pinches to a waist and drops into a deep butt.
def butt(y, w, top, bottom, power=2.7):
    return oval((0, y, (top + bottom) / 2), w, (top - bottom) / 2, n=32, power=power)
stock = loft([butt(-0.1010, 0.0150, 0.0585, 0.0190, 4.0), butt(-0.1100, 0.0158, 0.0585, 0.0165, 3.6), butt(-0.1300, 0.0166, 0.0570, 0.0100, 3.0), butt(-0.1650, 0.0170, 0.0535, -0.0020),
              butt(-0.1950, 0.0166, 0.0512, -0.0100), butt(-0.2180, 0.0164, 0.0495, -0.0100), butt(-0.2350, 0.0170, 0.0483, -0.0170), butt(-0.2520, 0.0180, 0.0470, -0.0360),
              butt(-0.2680, 0.0190, 0.0458, -0.0620), butt(-0.2840, 0.0198, 0.0446, -0.0800), butt(-0.3000, 0.0202, 0.0434, -0.0860), butt(-0.3440, 0.0204, 0.0402, -0.0880)])
g.add("body", "wood", bevel(stock, 0.0008, 2, 45))
plate = loft([butt(-0.3436, 0.0209, 0.0410, -0.0888), butt(-0.3478, 0.0209, 0.0410, -0.0888), butt(-0.3492, 0.0190, 0.0387, -0.0865)])
g.add("body", "steel", bevel(plate, 0.0007, 2))
for z, r in ((0.028, 0.0046), (-0.072, 0.0046), (-0.010, 0.0105)):
    g.add("body", "steel_grey", rod((0, -0.3488, z), (0, -0.3502, z), r, n=20))
tang = prism([(-0.099, 0.0560), (-0.099, 0.0608), (-0.150, 0.0580), (-0.156, 0.0555), (-0.150, 0.0530)], 0.0085)
g.add("body", "steel", bevel(tang, 0.0010, 2))
for y, z in ((-0.118, 0.0598), (-0.141, 0.0587)):
    head = lathe((0, y, z - 0.003), (0, y, z + 0.002), [(0, 0.0036), (0.0034, 0.0036), (0.0042, 0.0028), (0.0044, 0)], 18)
    cut(head, box((0, y, z + 0.0016), (0.0010, 0.0090, 0.0016)))
    g.add("body", "steel_grey", head)
g.add("body", "steel_grey", _ak.loop([(-0.0190, -0.300, -0.018), (-0.0266, -0.300, -0.022), (-0.0282, -0.300, -0.040), (-0.0266, -0.300, -0.058), (-0.0190, -0.300, -0.062)]))
g.add("body", "steel_grey", _ak.loop([(-0.0120, 0.366, 0.046), (-0.0205, 0.366, 0.044), (-0.0220, 0.366, 0.030), (-0.0155, 0.366, 0.022), (-0.0070, 0.366, 0.028)]))

# ---------------------------------------------------------------- grip, trigger group, magazine, bolt
_ak.pistol_grip(g, "wood_grip")
_ak.trigger_group(g)
middle = _ak.curved_magazine(g, 0.262, radius=0.330, kind="7.62x39", steps=18)
_ak.carrier(g)
g.add("bolt", "bright", _ak.hook([(0.0120, 0.0800, 0.0655), (0.0190, 0.0800, 0.0657), (0.0255, 0.0785, 0.0672), (0.0310, 0.0745, 0.0700), (0.0335, 0.0700, 0.0728)]))

load = middle(0.150)
for name, at in {"sight_rear": (0, REAR, SIGHT), "sight_front": (0, FRONT, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.018, 0.055, 0.066), "handle": (0.036, 0.077, 0.068),
                 "grip": (0, -0.052, -0.030), "guard": (0, 0.250, 0.005), "load_point": (0, load[0], load[1]), "trigger_pivot": (0, 0.002, 0.015)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_RIGHT", handle_pull=(0, -0.082, 0), load_rock=22,
    bolt_travel=0.082, locks_open=False, eye_relief=0.235, grip_lean=20, guard_half=0.0256)
