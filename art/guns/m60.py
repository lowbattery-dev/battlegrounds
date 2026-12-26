"""M60: belt-fed, in-line rubber stock, hinged feed cover, 100 linked rounds from a cloth box on the left."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from parts import *

# Real measure: 1.105 m overall, 560 mm barrel, 7.62x51 on M13 links.
BUTT, MUZZLE = -0.375, 0.730
BORE, SIGHT = 0.062, 0.150
BACK, FRONT = -0.095, 0.185              # ends of the receiver
HALF = 0.0250                            # half width of the receiver
FLOOR, DECK = 0.024, 0.087               # its underside and the feed tray
LID_BACK, LID_FRONT, LID_TOP = -0.012, 0.180, 0.121
GAS_Z = BORE - 0.031                     # gas cylinder axis
FORE_LOW = 0.008
FRONT_SIGHT, REAR_SIGHT = 0.622, -0.052
BOX_X, BOX_Y, BOX_Z = -0.072, 0.092, -0.026

g = Gun("m60")
_full_bevel = bevel


def bevel(obj, width=0.0006, segments=2, angle=32):
    """One-step chamfers on the small edges: they read the same and cost half."""
    return _full_bevel(obj, width, 1 if width <= 0.0012 and segments == 2 else segments, angle)


def plate(points, half, x=0.0, width=0.0008, surface="steel", part="body"):
    return g.add(part, surface, bevel(prism(points, half, x), width, 2))


def heads(points, x, r=0.0026, surface="steel_grey", kind="plain"):
    """Rivets or screws showing on both flanks."""
    for y, z in points:
        for s in (-1, 1):
            g.add("body", surface, screw((s * x, y, z), (s, 0, 0), r, 0.0009, kind))


# ---------------------------------------------------------------- receiver
def section(y, grow=0.0, half=HALF, low=FLOOR, high=DECK):
    w = half + grow
    return [(x, y, z) for x, z in ((-w + 0.007, low - grow), (w - 0.007, low - grow), (w, low + 0.007), (w, high - 0.003), (w - 0.002, high + grow), (-w + 0.002, high + grow), (-w, high - 0.003), (-w, low + 0.007))]


shell = loft([section(BACK, -0.001), section(BACK + 0.003), section(FRONT - 0.003), section(FRONT, -0.001)])
cut(shell, bevel(box((HALF, 0.068, 0.050), (0.014, 0.070, 0.022)), 0.004, 3),           # ejection port
    bevel(box((HALF, -0.020, 0.040), (0.006, 0.112, 0.0090)), 0.002, 2),                 # cocking handle slot
    bevel(box((-HALF, 0.110, 0.052), (0.0040, 0.105, 0.020)), 0.0016, 2),
    bevel(box((-HALF, -0.035, 0.056), (0.0040, 0.075, 0.026)), 0.0016, 2))
g.add("body", "steel", bevel(shell, 0.0009, 2))
g.add("body", "dark", box((0.001, 0.068, 0.050), (0.040, 0.082, 0.028)), box((0.012, -0.020, 0.040), (0.018, 0.12, 0.012)))
# Bolt and op rod head seen through the port.
g.add("bolt", "bright", bevel(box((0.0190, 0.070, 0.0505), (0.0075, 0.064, 0.0170)), 0.0025, 2))
g.add("bolt", "steel_grey", bevel(box((0.0232, 0.052, 0.0540), (0.0020, 0.020, 0.0050)), 0.0006, 2), rod((0.0225, 0.082, 0.0480), (0.0240, 0.082, 0.0480), 0.0035, n=12))
# Ejection port cover hanging open below.
plate([(0.032, 0.040), (0.106, 0.040), (0.102, 0.022), (0.036, 0.022)], 0.0012, HALF + 0.0022, 0.0008)
g.add("body", "steel_grey", rod((HALF + 0.0022, 0.030, 0.0395), (HALF + 0.0022, 0.108, 0.0395), 0.0022, n=12))
# Side rails welded along the bottom edge, and the rivets that hold the trunnions.
for s in (-1, 1):
    plate([(BACK + 0.006, FLOOR + 0.004), (FRONT - 0.004, FLOOR + 0.004), (FRONT - 0.010, FLOOR + 0.015), (BACK + 0.012, FLOOR + 0.015)], 0.0012, s * (HALF + 0.0006))
heads([(0.150, 0.070), (0.168, 0.070), (0.168, 0.048), (-0.078, 0.076), (-0.078, 0.052), (-0.030, 0.032), (0.120, 0.032)], HALF + 0.0012, 0.0030)
g.add("body", "dark", text("M60  7.62", (-HALF - 0.00005, 0.020, 0.0735), 0.0062, (-1, 0, 0), (0, -1, 0), 0.00005))
# Buffer yoke and the latch that holds the stock on.
g.add("body", "steel", bevel(loft([section(BACK - 0.014, -0.002, high=DECK + 0.006), section(BACK + 0.001, 0.0016, high=DECK + 0.006)]), 0.0016, 2))
heads([(BACK - 0.006, 0.074), (BACK - 0.006, 0.038)], HALF + 0.0002, 0.0040, kind="slot")

# ---------------------------------------------------------------- feed tray under the cover
plate([(0.022, DECK - 0.002), (0.150, DECK - 0.002), (0.150, DECK + 0.0022), (0.022, DECK + 0.0022)], 0.0270, 0.0, 0.0006, "steel_grey")
tongue = loft([[(x, y, z) for x, z in ((-0.0420, DECK - 0.012), (-0.0250, DECK - 0.002), (-0.0250, DECK + 0.0016), (-0.0420, DECK - 0.0084))] for y in (0.040, 0.135)])
g.add("body", "steel_grey", bevel(tongue, 0.0008, 2))
for y in (0.046, 0.100, 0.128):
    g.add("body", "bright", bevel(box((0.004, y, DECK + 0.0028), (0.040, 0.0050, 0.0022)), 0.0006, 2))
g.add("body", "dark", box((0.010, 0.078, DECK + 0.0024), (0.016, 0.028, 0.0008)))

# ---------------------------------------------------------------- feed cover, hinged at the front
def lid(y, w=0.0292, low=DECK + 0.0035, high=LID_TOP):
    return [(x, y, z) for x, z in ((-w, low), (-w, high - 0.012), (-w + 0.008, high - 0.002), (-0.012, high), (0.012, high), (w - 0.008, high - 0.002), (w, high - 0.012), (w, low))]


top = loft([lid(LID_BACK, 0.0262, high=LID_TOP - 0.006), lid(LID_BACK + 0.010), lid(0.135), lid(0.160, 0.0280, high=LID_TOP - 0.004), lid(LID_FRONT, 0.0240, high=LID_TOP - 0.014)])
# Open underneath where the belt goes in on the left and links fall out on the right.
cut(top, box((0, 0.082, DECK + 0.006), (0.080, 0.078, 0.0150)))
g.add("cover", "steel", bevel(top, 0.0011, 2))
for x in (-0.0085, 0.0085):
    g.add("cover", "steel", bevel(prism([(0.012, LID_TOP - 0.001), (0.132, LID_TOP - 0.001), (0.126, LID_TOP + 0.0032), (0.018, LID_TOP + 0.0032)], 0.0028, x), 0.0012, 2))
for y in (0.040, 0.108):
    for s in (-1, 1):
        g.add("cover", "steel", bevel(box((s * 0.0292, y, DECK + 0.017), (0.0018, 0.036, 0.0065)), 0.0007, 2))
# What shows when it is lifted: the feed cam lever in its channel, the pawls and the spring plates.
g.add("cover", "steel_grey", bevel(sweep(smooth_path([(-0.010, 0.046, DECK + 0.0140), (-0.008, 0.070, DECK + 0.0140), (0.008, 0.096, DECK + 0.0140), (0.010, 0.118, DECK + 0.0140)], 5), flat_section(0.0090, 0.0036), up=(1, 0, 0)), 0.0008, 2))
g.add("cover", "bright", bevel(box((-0.014, 0.052, DECK + 0.0132), (0.016, 0.0080, 0.0040)), 0.0008, 2), bevel(box((0.014, 0.112, DECK + 0.0132), (0.016, 0.0080, 0.0040)), 0.0008, 2))
for y, long in ((0.016, 0.034), (0.146, 0.030)):
    g.add("cover", "steel_grey", bevel(box((0, y, DECK + 0.0034), (0.036, long, 0.0016)), 0.0005, 2))
    for s in (-1, 1):
        g.add("cover", "bright", screw((s * 0.012, y, DECK + 0.0028), (0, 0, -1), 0.0030, 0.0005, "plain"))
g.add("cover", "steel_grey", screw((0.0, 0.006, LID_TOP - 0.0005), (0, 0, 1), 0.0055, 0.0016, "slot"), screw((0.0, 0.146, LID_TOP - 0.0025), (0, 0, 1), 0.0038, 0.0010, "plain"))
g.add("cover", "steel_grey", rod((-0.0305, 0.162, DECK + 0.010), (0.0305, 0.162, DECK + 0.010), 0.0048, n=18))
# Latch lever on the right rear corner.
g.add("cover", "steel_grey", bevel(prism([(-0.008, 0.100), (0.014, 0.103), (0.012, 0.111), (-0.010, 0.110)], 0.0036, 0.0318), 0.0012, 2))
for s in (-1, 1):
    plate([(0.156, DECK - 0.004), (0.176, DECK - 0.004), (0.172, DECK + 0.018), (0.158, DECK + 0.018)], 0.0020, s * 0.0285)

# ---------------------------------------------------------------- rear sight on its bridge behind the cover
plate([(-0.082, DECK - 0.002), (-0.016, DECK - 0.002), (-0.020, DECK + 0.016), (-0.072, DECK + 0.016)], 0.0190, 0.0, 0.0014)
plate([(-0.074, DECK + 0.015), (-0.030, DECK + 0.015), (-0.034, DECK + 0.023), (-0.068, DECK + 0.023)], 0.0135, 0.0, 0.0010)
for s in (-1, 1):
    plate([(REAR_SIGHT - 0.012, DECK + 0.020), (REAR_SIGHT + 0.012, DECK + 0.020), (REAR_SIGHT + 0.005, SIGHT + 0.004), (REAR_SIGHT - 0.004, SIGHT + 0.004), (REAR_SIGHT - 0.009, SIGHT - 0.012)], 0.0016, s * 0.0128, 0.0007)
    g.add("body", "white_paint", bevel(box((s * 0.0128, REAR_SIGHT - 0.0078, SIGHT - 0.014), (0.0024, 0.0010, 0.0012)), 0.0002, 1))
ring = lathe((0, REAR_SIGHT - 0.003, SIGHT), (0, REAR_SIGHT + 0.003, SIGHT), [(0, 0.0049), (0, 0.0078), (0.0008, 0.0087), (0.0052, 0.0087), (0.006, 0.0078), (0.006, 0.0049)], 32)
cut(ring, rod((0, REAR_SIGHT - 0.02, SIGHT), (0, REAR_SIGHT + 0.02, SIGHT), 0.0049, n=28))
g.add("body", "steel_grey", bevel(ring, 0.0004, 2))
g.add("body", "steel_grey", bevel(box((0, REAR_SIGHT, SIGHT - 0.0135), (0.0250, 0.0070, 0.0105)), 0.0016, 2))
g.add("body", "steel", knob((-0.0142, REAR_SIGHT, SIGHT - 0.0135), (-0.0250, REAR_SIGHT, SIGHT - 0.0135), 0.0090, 16))
g.add("body", "steel_grey", screw((-0.0250, REAR_SIGHT, SIGHT - 0.0135), (-1, 0, 0), 0.0040, 0.0008, "slot"), screw((0.0145, REAR_SIGHT, SIGHT - 0.0135), (1, 0, 0), 0.0048, 0.0014, "slot"))

# ---------------------------------------------------------------- barrel, gas system, sights, flash hider
g.add("body", "steel", lathe((0, FRONT - 0.004, BORE), (0, FRONT + 0.050, BORE), [(0, 0.0215), (0.020, 0.0215), (0.026, 0.0170), (0.054, 0.0165)], 28))
g.add("body", "steel_grey", lathe((0, FRONT + 0.050, BORE), (0, MUZZLE - 0.050, BORE), [(0, 0.0150), (0.150, 0.0142), (0.160, 0.0122), (0.330, 0.0118), (0.336, 0.0135), (0.350, 0.0135), (0.356, 0.0110), (0.495, 0.0105)], 24))
g.add("body", "steel", flash_hider(MUZZLE - 0.056, MUZZLE, BORE, r=0.0120, bore=0.0044, slits=5))
g.add("body", "dark", rod((0, MUZZLE - 0.030, BORE), (0, MUZZLE - 0.012, BORE), 0.0052, n=16))
g.add("body", "steel_grey", lathe((0, FRONT - 0.004, GAS_Z), (0, 0.520, GAS_Z), [(0, 0.0118), (0.300, 0.0118), (0.304, 0.0132), (0.320, 0.0132), (0.324, 0.0105), (0.339, 0.0105)], 24))
g.add("body", "steel", knob((0, 0.520, GAS_Z), (0, 0.540, GAS_Z), 0.0098, 6, 0.0016))
block = prism([(0.452, GAS_Z - 0.010), (0.490, GAS_Z - 0.010), (0.496, BORE), (0.488, BORE + 0.012), (0.458, BORE + 0.012), (0.446, BORE)], 0.0120)
g.add("body", "steel", bevel(block, 0.0026, 2))
# Barrel lock lever on the right of the receiver's nose.
g.add("body", "steel_grey", rod((0.016, 0.176, 0.046), (HALF + 0.007, 0.176, 0.046), 0.0065, n=16))
g.add("body", "steel_grey", bevel(prism([(0.170, 0.050), (0.182, 0.048), (0.140, 0.026), (0.132, 0.031)], 0.0024, HALF + 0.0065), 0.001, 2))
# Front sight: a clamp on the barrel, a tall tapered tower, two wings and the post.
g.add("body", "steel", lathe((0, FRONT_SIGHT - 0.016, BORE), (0, FRONT_SIGHT + 0.016, BORE), [(0, 0.0118), (0.002, 0.0148), (0.030, 0.0148), (0.032, 0.0118)], 24))
plate([(FRONT_SIGHT - 0.022, BORE + 0.011), (FRONT_SIGHT + 0.018, BORE + 0.011), (FRONT_SIGHT + 0.006, SIGHT - 0.016), (FRONT_SIGHT - 0.007, SIGHT - 0.016)], 0.0052, 0.0, 0.0014)
plate([(FRONT_SIGHT - 0.008, SIGHT - 0.018), (FRONT_SIGHT + 0.007, SIGHT - 0.018), (FRONT_SIGHT + 0.006, SIGHT - 0.012), (FRONT_SIGHT - 0.007, SIGHT - 0.012)], 0.0130, 0.0, 0.0010)
for s in (-1, 1):
    wing = [(s * 0.0110, FRONT_SIGHT, SIGHT - 0.0140), (s * 0.0125, FRONT_SIGHT, SIGHT - 0.004), (s * 0.0115, FRONT_SIGHT, SIGHT + 0.004)]
    g.add("body", "steel", bevel(sweep(smooth_path(wing, 4), flat_section(0.0100, 0.0022), up=(0, 1, 0)), 0.0005, 1))
g.add("body", "steel_grey", rod((0, FRONT_SIGHT, SIGHT - 0.013), (0, FRONT_SIGHT, SIGHT), 0.0017, 0.0012, n=12))

# ---------------------------------------------------------------- carry handle on the barrel, laid to the right
g.add("body", "steel", bevel(rod((0, 0.226, BORE), (0, 0.246, BORE), 0.0188, n=24), 0.0009, 2))
for y in (0.229, 0.243):
    arm = smooth_path([(0.014, y, BORE + 0.006), (0.036, y, BORE + 0.020), (0.052, y + (0.236 - y) * 0.3, BORE + 0.022)], 6)
    g.add("body", "steel_grey", sweep(arm, round_section(0.0030, 8), up=(0, 1, 0)))
g.add("body", "steel_grey", rod((0.052, 0.226, BORE + 0.022), (0.052, 0.345, BORE + 0.022), 0.0038, n=10))
g.add("body", "rubber_ribs", bevel(lathe((0.052, 0.250, BORE + 0.022), (0.052, 0.338, BORE + 0.022), [(0, 0.0075), (0.005, 0.0112), (0.044, 0.0102), (0.083, 0.0114), (0.088, 0.0075)], 24), 0.0006, 1, 40))


# ---------------------------------------------------------------- ribbed fore-end
def trough(y, w=0.0325, low=FORE_LOW, high=0.0610):
    return [(x, y, z) for x, z in ((-w * 0.55, low), (w * 0.55, low), (w * 0.90, low + 0.008), (w, low + 0.022), (w, high - 0.004), (w - 0.004, high), (-w + 0.004, high), (-w, high - 0.004), (-w, low + 0.022), (-w * 0.90, low + 0.008))]


fore = loft([trough(FRONT + 0.004, 0.0285, FORE_LOW + 0.008), trough(FRONT + 0.016), trough(0.375), trough(0.405, 0.0270, FORE_LOW + 0.010, 0.0580)])
cut(fore, box((0, 0.30, 0.075), (0.046, 0.40, 0.050)))
g.add("body", "polymer", bevel(fore, 0.0016, 2))
for i in range(9):
    y = 0.212 + i * 0.019
    rib = loft([trough(y - 0.0046, 0.0336, FORE_LOW - 0.0011, 0.0520), trough(y + 0.0046, 0.0336, FORE_LOW - 0.0011, 0.0520)])
    g.add("body", "polymer_stipple", bevel(rib, 0.0016, 2))
for s in (-1, 1):
    plate([(FRONT + 0.008, 0.0575), (0.398, 0.0560), (0.398, 0.0630), (FRONT + 0.008, 0.0645)], 0.0014, s * 0.0315, 0.0008)
    heads_y = (0.200, 0.386)
    for y in heads_y:
        g.add("body", "steel_grey", screw((s * 0.0330, y, 0.0602), (s, 0, 0), 0.0032, 0.0010, "slot"))

# ---------------------------------------------------------------- bipod, legs folded back
HINGE = 0.560
g.add("body", "steel", bevel(rod((0, HINGE - 0.012, BORE), (0, HINGE + 0.012, BORE), 0.0158, n=24), 0.0009, 2))
plate([(HINGE - 0.012, BORE - 0.024), (HINGE + 0.012, BORE - 0.024), (HINGE + 0.009, BORE - 0.008), (HINGE - 0.009, BORE - 0.008)], 0.0180, 0.0, 0.0016)
for s in (-1, 1):
    g.add("body", "steel_grey", screw((s * 0.0185, HINGE, BORE - 0.016), (s, 0, 0), 0.0058, 0.0018, "hex"))
    upper = [(s * 0.0240, HINGE, BORE - 0.016), (s * 0.0345, HINGE - 0.130, BORE - 0.021)]
    lower = [(s * 0.0345, HINGE - 0.125, BORE - 0.021), (s * 0.0385, HINGE - 0.232, BORE - 0.024)]
    g.add("body", "steel", sweep(upper, round_section(0.0064, 12), up=(1, 0, 0)))
    g.add("body", "steel_grey", sweep(lower, round_section(0.0048, 10), up=(1, 0, 0)))
    g.add("body", "steel", knob((s * 0.0341, HINGE - 0.122, BORE - 0.0208), (s * 0.0352, HINGE - 0.140, BORE - 0.0212), 0.0082, 10))
    foot = prism([(HINGE - 0.248, BORE - 0.030), (HINGE - 0.226, BORE - 0.033), (HINGE - 0.224, BORE - 0.017), (HINGE - 0.240, BORE - 0.014)], 0.0044, s * 0.0388)
    g.add("body", "steel", bevel(foot, 0.0016, 2))

# ---------------------------------------------------------------- trigger group and grip
frame = prism([(-0.080, FLOOR + 0.001), (0.052, FLOOR + 0.001), (0.046, 0.010), (-0.012, 0.009), (-0.028, 0.006), (-0.066, 0.008), (-0.080, 0.016)], 0.0170)
g.add("body", "steel", bevel(frame, 0.0016, 2))
g.add("body", "polymer", grip((-0.040, 0.014), 16, 0.104, 0.0158, 0.0232, 1.08, 2.8))
for s in (-1, 1):
    panel = prism([(-0.054, -0.004), (-0.030, -0.004), (-0.052, -0.076), (-0.076, -0.076)], 0.0013, s * 0.0160)
    g.add("body", "polymer_checker", bevel(panel, 0.0009, 2))
bow = sweep([(0, y, z) for y, z in smooth_path([(-0.020, 0.008), (-0.018, -0.016), (-0.006, -0.027), (0.022, -0.028), (0.040, -0.024), (0.047, -0.008), (0.050, 0.016)], 6)], flat_section(0.0120, 0.0026))
g.add("body", "steel", bevel(bow, 0.0007, 2))
g.add("trigger", "steel_grey", trigger())
g.add("body", "steel_grey", lathe((-0.0165, -0.026, 0.0205), (-0.0200, -0.026, 0.0205), [(0, 0.0058), (0.0028, 0.0058), (0.0035, 0.0044), (0.0036, 0)], 18))
g.add("body", "steel_grey", bevel(prism([(-0.028, 0.0232), (-0.004, 0.0215), (0.000, 0.0185), (-0.004, 0.0160), (-0.030, 0.0170)], 0.0015, -0.0206), 0.0007, 2))
g.add("body", "white_paint", text("S", (-0.01705, -0.046, 0.0225), 0.0064, (-1, 0, 0), (0, -1, 0), 0.00005))
g.add("body", "red_paint", text("F", (-0.01705, -0.002, 0.0125), 0.0064, (-1, 0, 0), (0, -1, 0), 0.00005))
heads([(-0.068, 0.018), (0.036, 0.018)], 0.0172, 0.0042)


# ---------------------------------------------------------------- in-line stock with its rubber jacket
def butt(y, w, high, low, power=3.2):
    return oval((0, y, (high + low) / 2), w, (high - low) / 2, n=32, power=power)


NECK = BACK - 0.013
stock = loft([butt(NECK, 0.0230, 0.0910, 0.0240, 4.0), butt(NECK - 0.030, 0.0222, 0.0900, 0.0250), butt(-0.170, 0.0212, 0.0890, 0.0180),
              butt(-0.240, 0.0218, 0.0890, -0.0040), butt(-0.320, 0.0232, 0.0900, -0.0290), butt(-0.358, 0.0238, 0.0905, -0.0400)])
for s in (-1, 1):
    cut(stock, bevel(prism([(-0.150, 0.066), (-0.320, 0.066), (-0.320, 0.012), (-0.225, 0.040)], 0.0050, s * 0.0255), 0.0035, 2))
g.add("body", "rubber", bevel(stock, 0.0014, 2, 40))
g.add("body", "steel", bevel(loft([butt(-0.3575, 0.0246, 0.0915, -0.0410), butt(-0.3650, 0.0246, 0.0915, -0.0410)]), 0.0009, 2))
g.add("body", "rubber_ribs", bevel(loft([butt(-0.3648, 0.0244, 0.0910, -0.0405), butt(-0.3720, 0.0244, 0.0910, -0.0405), butt(BUTT, 0.0220, 0.0880, -0.0375)]), 0.0012, 2))
# The shoulder rest flap folded down on top of the butt.
plate([(-0.366, 0.0905), (-0.300, 0.0905), (-0.296, 0.0950), (-0.362, 0.0965)], 0.0180, 0.0, 0.0014)
g.add("body", "steel_grey", rod((-0.021, -0.368, 0.0915), (0.021, -0.368, 0.0915), 0.0046, n=14))
g.add("body", "steel_grey", screw((0, -0.309, 0.0945), (0, 0, 1), 0.0046, 0.0012, "slot"))
g.add("body", "steel_grey", sling_loop((0, -0.300, -0.0235), 0.026, 0.016, 0.0018))

# ---------------------------------------------------------------- cocking handle on the right
g.add("handle", "steel_grey", bevel(box((HALF + 0.0030, 0.026, 0.040), (0.0090, 0.022, 0.0072)), 0.0012, 2))
g.add("handle", "steel", bevel(prism([(0.016, 0.036), (0.036, 0.036), (0.033, 0.050), (0.019, 0.050)], 0.0042, HALF + 0.0105), 0.0014, 2))
g.add("handle", "polymer_ribs", lathe((HALF + 0.012, 0.026, 0.043), (HALF + 0.027, 0.026, 0.043), [(0, 0.0064), (0.002, 0.0090), (0.012, 0.0094), (0.015, 0.0064), (0.0152, 0)], 20))

# ---------------------------------------------------------------- the box of belt on the left, and its hanger
def bag(z, w, d, power=4.5):
    return [(BOX_X + w * math.copysign(abs(math.cos(a)) ** (2 / power), math.cos(a)), BOX_Y + d * math.copysign(abs(math.sin(a)) ** (2 / power), math.sin(a)), z)
            for a in (math.tau * i / 32 for i in range(32))]


sack = loft([bag(-0.092, 0.030, 0.050), bag(-0.086, 0.035, 0.056), bag(-0.040, 0.037, 0.058), bag(0.016, 0.0345, 0.056), bag(0.030, 0.033, 0.055)])
g.add("magazine", "cloth", bevel(sack, 0.0020, 2, 40))
# Lid flap with its strap and snap, stitched seams round the foot.
flap = loft([bag(0.0285, 0.0348, 0.0565), bag(0.0365, 0.0348, 0.0565), bag(0.0400, 0.0300, 0.0520)])
cut(flap, box((BOX_X + 0.004, BOX_Y - 0.020, 0.040), (0.036, 0.044, 0.030)))
g.add("magazine", "cloth", bevel(flap, 0.0016, 2, 40))
g.add("magazine", "dark", box((BOX_X + 0.004, BOX_Y - 0.020, 0.0295), (0.034, 0.042, 0.002)))
g.add("magazine", "cloth", bevel(box((BOX_X - 0.0362, BOX_Y + 0.026, -0.008), (0.0030, 0.016, 0.082)), 0.0011, 2))
g.add("magazine", "steel_grey", screw((BOX_X - 0.0378, BOX_Y + 0.026, -0.030), (-1, 0, 0), 0.0052, 0.0016, "plain"))
for z in (-0.078, 0.022):
    g.add("magazine", "cloth", bevel(loft([bag(z - 0.0028, 0.0380 if z < 0 else 0.0352, 0.0590 if z < 0 else 0.0570), bag(z + 0.0028, 0.0380 if z < 0 else 0.0352, 0.0590 if z < 0 else 0.0570)]), 0.0012, 2))
for words, z, high in (("100 CARTRIDGES", -0.040, 0.0078), ("7.62 MM  M13 LINK", -0.053, 0.0064)):
    g.add("magazine", "dark", text(words, (BOX_X - 0.03735, BOX_Y - 0.012, z), high, (-1, 0, 0), (0, -1, 0), 0.00006))
plate([(0.052, 0.020), (0.128, 0.020), (0.128, 0.034), (0.052, 0.034)], 0.0030, -HALF - 0.0036, 0.0010)
g.add("body", "steel", bevel(box((-0.043, 0.090, 0.0225), (0.030, 0.050, 0.0030)), 0.0010, 2))

belt(g, "belt", [(-0.068, 0.052, 0.016), (-0.070, 0.052, 0.052), (-0.060, 0.052, 0.079), (-0.040, 0.052, 0.090), (-0.016, 0.052, 0.0945), (0.008, 0.052, 0.0945)], "7.62x51", 0.0162)
cartridge(g, "round", (0.0, 0.0, 0.0), "7.62x51")

for name, at in {"sight_rear": (0, REAR_SIGHT, SIGHT), "sight_front": (0, FRONT_SIGHT, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.028, 0.072, 0.048),
                 "handle": (HALF + 0.024, 0.026, 0.043), "grip": (0, -0.052, -0.028), "guard": (0, 0.285, FORE_LOW), "load_point": (BOX_X - 0.010, BOX_Y, -0.040),
                 "trigger_pivot": (0, 0.002, 0.016), "hinge_cover": (0, 0.165, 0.108), "hinge_tray": (0, 0.085, 0.090)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BELT", chamber="HANDLE_RIGHT", handle_pull=(0, -0.090, 0),
    bolt_travel=0.050, locks_open=False, eye_relief=0.215, peep=0.0049, grip_lean=16, guard_half=0.0336, flash=1.2)
