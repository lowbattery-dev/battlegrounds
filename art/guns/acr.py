"""ACR: smooth black one-piece upper with a full-length rail, dark earth lower, vented fore-end and folding stock.

Real sizes used (metres): 0.905 long with the stock out, barrel 0.410, upper 37 mm wide, 30-round polymer magazine
23 x 63 mm in section, sight line 71 mm over the bore. Muzzle at y 0.525, butt at y -0.380, upper from y -0.090 to 0.300.
"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _modern import *

g = Gun("acr")
BORE = 0.052
SIGHT = 0.123
TOP = 0.0800
BACK, FRONT = -0.090, 0.302
TAN, BLACK = "polymer_tan", "paint_black"


def upper_cut(y, half=0.0185, low=0.040, top=TOP):
    """Cross-cut of the upper: upright sides that roll softly into the flat under the rail."""
    pts = [(-half + 0.003, y, low), (half - 0.003, y, low), (half, y, low + 0.003)]
    for i in range(7):
        a = math.pi / 2 * i / 6
        pts.append((0.0108 + (half - 0.0108) * math.cos(a), y, top - 0.016 + 0.016 * math.sin(a)))
    pts += [(-x, y, z) for x, _, z in reversed(pts[3:])]
    return pts + [(-half, y, low + 0.003)]


# ---------------------------------------------------------------- the one-piece upper
shell = loft([upper_cut(BACK, 0.0168, top=TOP - 0.002), upper_cut(BACK + 0.008), upper_cut(FRONT - 0.010), upper_cut(FRONT, 0.0170, 0.042, TOP - 0.002)])
port = bevel(box((0.0190, 0.046, 0.0560), (0.020, 0.078, 0.022)), 0.0040, 2)
slot = bevel(box((-0.0190, 0.146, 0.0600), (0.016, 0.118, 0.0085)), 0.0040, 2)
flats = [bevel(box((s * 0.0188, -0.028, 0.0505), (0.0022, 0.092, 0.012)), 0.0050, 2) for s in (-1, 1)]
vents = [bevel(box((s * 0.0185, y, 0.0580), (0.012, 0.022, 0.0078)), 0.0036, 2) for y in (0.228, 0.258, 0.284) for s in (-1, 1) if not (s < 0 and y < 0.23)]
cut(shell, port, slot, *flats, *vents)
g.add("body", BLACK, soft(shell, 0.0009))
g.add("body", "dark", box((-0.002, 0.046, 0.056), (0.024, 0.080, 0.021)), box((-0.013, 0.146, 0.060), (0.004, 0.120, 0.010)), box((0, 0.256, 0.058), (0.028, 0.080, 0.009)))
# Lip over the port, the deflector hump behind it and the dust cover hanging open.
g.add("body", BLACK, soft(box((0.0188, 0.046, 0.0685), (0.0024, 0.086, 0.0030)), 0.0008))
wedge = loft([[(0.0176, 0.002, 0.044), (0.0250, 0.002, 0.048), (0.0232, 0.002, 0.066), (0.0170, 0.002, 0.070)], [(0.0176, -0.018, 0.048), (0.0190, -0.018, 0.050), (0.0188, -0.018, 0.062), (0.0170, -0.018, 0.066)]])
g.add("body", BLACK, soft(wedge, 0.0014))
lid = soft(box((0.0204, 0.046, 0.0358), (0.0016, 0.078, 0.0190)), 0.0007)
rib = soft(box((0.0214, 0.046, 0.0355), (0.0012, 0.060, 0.0060)), 0.0005)
for o in (lid, rib):
    turn(o, -16, "Y", (0.0202, 0.046, 0.0452))
g.add("body", "steel", lid, rib, rod((0.0196, 0.004, 0.0455), (0.0196, 0.090, 0.0455), 0.0017, n=10))
# Seam ledges along the sides, the two big cross pins and small screws.
for s in (-1, 1):
    g.add("body", "steel", soft(sweep([(s * 0.0186, -0.080, 0.0425), (s * 0.0186, 0.128, 0.0425)], flat_section(0.0016, 0.0030), up=(1, 0, 0)), 0.0006))
    for y in (0.150, 0.210):
        g.add("body", "steel_grey", screw((s * 0.0185, y, 0.0470), (s, 0, 0), 0.0030, 0.0008, "plain"))
g.add("body", "white_paint", text("BG M-58136", (-0.01860, -0.028, 0.0505), 0.0050, (-1, 0, 0), (0, -1, 0), 0.00012))

# ---------------------------------------------------------------- rail, full length
g.add("body", BLACK, *toothed(BACK + 0.006, FRONT - 0.002, TOP))
for i, y in enumerate((0.000, 0.120)):
    g.add("body", "white_paint", text("T%d" % (7 + i * 12), (-0.0081, y, TOP + 0.0022), 0.0034, (-1, 0, 0), (0, -1, 0), 0.00006))


# ---------------------------------------------------------------- vented fore-end, dark earth
def fore(y, half, low, high=0.0440, power=3.6, n=30):
    return oval((0, y, (low + high) / 2), half, (high - low) / 2, n=n, power=power)


guard = loft([fore(0.126, 0.0195, 0.026), fore(0.134, 0.0214, 0.0165), fore(0.150, 0.0222, 0.0145), fore(0.268, 0.0214, 0.0160), fore(0.292, 0.0200, 0.0195), fore(0.299, 0.0180, 0.026)])
side_vents = [bevel(box((s * 0.022, y, 0.0315), (0.016, 0.022, 0.0100), (s * 0, 0, 0)), 0.0044, 2) for y in (0.172, 0.204, 0.236, 0.268) for s in (-1, 1)]
belly = [bevel(box((s * 0.0105, y, 0.0150), (0.0075, 0.022, 0.014), (0, s * -35, 0)), 0.0033, 2) for y in (0.172, 0.204, 0.236, 0.268) for s in (-1, 1)]
cut(guard, *side_vents, *belly)
g.add("body", TAN, soft(guard, 0.0012))
g.add("body", "dark", box((0, 0.222, 0.0310), (0.031, 0.122, 0.017)))
# The short rail underneath at the front and the screws holding the fore-end.
g.add("body", BLACK, *toothed(0.150, 0.162, 0.0150, 180, (0, 0, 0.0150), teeth=False))
for s in (-1, 1):
    g.add("body", "steel", screw((s * 0.0216, 0.146, 0.0330), (s, 0, 0), 0.0050, 0.0010, "hex"))

# ---------------------------------------------------------------- lower receiver
side = prism([(-0.088, 0.0415), (0.127, 0.0415), (0.127, 0.0250), (0.110, 0.0160), (0.106, -0.0140), (0.026, -0.0060), (0.024, 0.0020),
              (-0.028, 0.0020), (-0.036, -0.0040), (-0.058, -0.0020), (-0.070, 0.0160), (-0.088, 0.0220)], 0.0145)
well = prism([(0.026, 0.0330), (0.110, 0.0330), (0.105, -0.0140), (0.026, -0.0060)], 0.0170)
merge(side, well)
cut(side, box((0, 0.066, -0.004), (0.0240, 0.064, 0.070)))
g.add("body", TAN, soft(side, 0.0014))
g.add("body", "dark", box((0, 0.066, 0.024), (0.023, 0.062, 0.008)))
for s in (-1, 1):
    g.add("body", TAN, soft(sweep([(s * 0.0162, 0.0265, -0.0052), (s * 0.0162, 0.1050, -0.0134)], flat_section(0.0034, 0.0052), up=(1, 0, 0)), 0.0010))
    # Diagonal panel on the well, fence and release button.
    g.add("body", TAN, soft(prism([(0.040, 0.0010), (0.096, -0.0050), (0.100, 0.0140), (0.052, 0.0290), (0.040, 0.0290)], 0.0009, s * 0.0171), 0.0007))
    fence = sweep(smooth_path([(s * 0.0150, 0.012, 0.0250), (s * 0.0150, 0.028, 0.0250), (s * 0.0150, 0.034, 0.0150), (s * 0.0150, 0.028, 0.0060), (s * 0.0150, 0.012, 0.0060)], 4), flat_section(0.0032, 0.0024), up=(1, 0, 0))
    g.add("body", TAN, soft(fence, 0.0007))
    g.add("body", "steel", soft(lathe((s * 0.0142, 0.021, 0.0155), (s * 0.0192, 0.021, 0.0155), [(0, 0.0058), (0.0040, 0.0058), (0.0047, 0.0046)], 18), 0.0006))
    # Selector.
    g.add("body", "steel", soft(lathe((s * 0.0142, -0.035, 0.0200), (s * 0.0192, -0.035, 0.0200), [(0, 0.0064), (0.0046, 0.0056)], 18), 0.0007))
    lever = prism([(-0.0385, 0.0175), (-0.0355, 0.0158), (-0.0120, 0.0182), (-0.0092, 0.0208), (-0.0120, 0.0232), (-0.0350, 0.0250), (-0.0390, 0.0220)], 0.0014, s * 0.0192)
    g.add("body", "steel", soft(lever, 0.0008))
    for y, z, r in ((-0.0700, 0.0330, 0.0040), (0.116, 0.0320, 0.0040), (0.010, 0.0300, 0.0024), (-0.012, 0.0120, 0.0024)):
        g.add("body", "steel_grey", screw((s * (0.0170 if 0.026 < y < 0.11 else 0.0144), y, z), (s, 0, 0), r, 0.0009, "plain"))
g.add("body", "white_paint", text("S", (-0.01465, -0.052, 0.0235), 0.0050, (-1, 0, 0), (0, -1, 0), 0.00006), text("1", (-0.01465, -0.027, 0.0075), 0.0050, (-1, 0, 0), (0, -1, 0), 0.00006))
g.add("body", "red_paint", text("A", (-0.01465, -0.012, 0.0205), 0.0050, (-1, 0, 0), (0, -1, 0), 0.00006), screw((-0.0145, -0.0220, 0.0240), (-1, 0, 0), 0.0013, 0.0002, "plain"))
g.add("body", "dark", text("5.56", (-0.01815, 0.074, 0.0110), 0.0075, (-1, 0, 0), (0, -1, 0), 0.00008))
paddle = prism([(0.030, 0.0180), (0.044, 0.0170), (0.046, 0.0310), (0.040, 0.0345), (0.032, 0.0330)], 0.0016, -0.0180)
g.add("body", "steel", soft(paddle, 0.0008))
for i in range(4):
    g.add("body", "steel_grey", box((-0.0199, 0.038, 0.0205 + i * 0.0026), (0.0008, 0.0100, 0.0010)))
bow = [(0, y, z) for y, z in smooth_path([(-0.030, 0.0030), (-0.0275, -0.0170), (-0.018, -0.0255), (0.002, -0.0270), (0.022, -0.0250), (0.027, -0.0180), (0.028, -0.0040)], 5)]
g.add("body", TAN, soft(sweep(bow, flat_section(0.0110, 0.0032)), 0.0010))
g.add("trigger", "steel", trigger(0.0, 0.016, -0.0180, 0.0032))
# Grip: stippled, with a beavertail and a floor cap.
g.add("body", BLACK, soft(box((0, -0.050, -0.0005), (0.0250, 0.020, 0.012), (-25, 0, 0)), 0.004, 2))
g.add("body", TAN + "_stipple", grip((-0.0400, 0.0080), 22, 0.098, 0.0148, 0.0215, swell=1.07, power=2.8, fingers=0))
g.add("body", "steel", screw((0, -0.0772, -0.0838), (0, -0.37, -0.93), 0.0048, 0.0010, "slot"))

# ---------------------------------------------------------------- bolt in the port, and the charging handle forward on the left
carrier = lathe((0.0050, -0.002, 0.0560), (0.0050, 0.088, 0.0560), [(0, 0.0096), (0.060, 0.0100), (0.062, 0.0082), (0.068, 0.0082), (0.070, 0.0100), (0.090, 0.0096)], 24)
g.add("bolt", "bright", soft(carrier, 0.0004))
g.add("bolt", "steel_grey", soft(box((0.0142, 0.056, 0.0535), (0.0032, 0.020, 0.0062)), 0.0008))
g.add("handle", "steel", soft(box((-0.0170, 0.190, 0.0600), (0.012, 0.012, 0.0066)), 0.0010))
tab = prism([(0.178, 0.0560), (0.204, 0.0565), (0.206, 0.0635), (0.196, 0.0660), (0.180, 0.0645)], 0.0090, -0.0300)
g.add("handle", "steel", soft(tab, 0.0022, 2))
for i in range(4):
    g.add("handle", "steel_grey", box((-0.0392, 0.1830 + i * 0.0055, 0.0605), (0.0010, 0.0020, 0.0080)))

# ---------------------------------------------------------------- magazine: ribbed polymer, 30 rounds
body, plate = magazine(0.0660, 0.0330, 0.1780, depth=0.0308, half=0.0113, curve=0.300, ribs=((-0.70, -0.46), (-0.26, 0.04), (0.40, 0.66)), base=0.0090, flare=0.0022, steps=10)
g.add("magazine", "polymer", body, plate)
for t in (0.082, 0.104, 0.126, 0.148):
    y, z = magazine_end(0.0660, 0.0330, 0.178, curve=0.300, t=t)
    for s in (-1, 1):
        g.add("magazine", "polymer", soft(box((s * 0.0113, y, z), (0.0016, 0.046, 0.0042), (math.degrees(t / 0.300), 0, 0)), 0.0006))
for s in (-1, 1):
    g.add("magazine", "steel_grey", soft(box((s * 0.0084, 0.060, 0.0348), (0.0030, 0.046, 0.0055), (0, s * -28, 0)), 0.0006))
cartridge(g, "magazine", (0.0012, 0.0390, 0.0352), "5.56")
cartridge(g, "round", (0.0, 0.0, 0.0), "5.56")
load = magazine_end(0.0660, 0.0330, 0.178, curve=0.300, t=0.112)

# ---------------------------------------------------------------- barrel, gas block, muzzle
g.add("body", "steel", lathe((0, 0.115, BORE), (0, 0.488, BORE), [(0, 0.0130), (0.190, 0.0130), (0.192, 0.0100), (0.230, 0.0100), (0.232, 0.0086), (0.373, 0.0086)], 24))
block = prism([(0.3020, 0.0420), (0.326, 0.0420), (0.328, 0.0520), (0.322, 0.0700), (0.3020, 0.0700)], 0.0112)
g.add("body", "steel", soft(block, 0.002, 2))
g.add("body", "steel_grey", knob((0, 0.322, 0.0635), (0, 0.338, 0.0635), 0.0062, 10))
g.add("body", "steel_grey", screw((-0.0112, 0.314, 0.0520), (-1, 0, 0), 0.0030, 0.0007, "hex"), screw((0.0112, 0.314, 0.0520), (1, 0, 0), 0.0030, 0.0007, "hex"))
g.add("body", "steel_grey", knob((0, 0.479, BORE), (0, 0.488, BORE), 0.0112, 10, 0.0008))
hider = lathe((0, 0.487, BORE), (0, 0.525, BORE), [(0, 0.0100), (0.004, 0.0100), (0.006, 0.0112), (0.037, 0.0112), (0.038, 0.0100), (0.038, 0.0050), (0.012, 0.0050)], 24)
cut(hider, *[turn(bevel(box((0, 0.511, BORE + 0.0112), (0.0030, 0.022, 0.012)), 0.0012, 2), a, "Y", (0, 0, BORE)) for a in (0, 62, -62, 118, -118)])
g.add("body", "steel", soft(hider, 0.0005))
g.add("body", "dark", rod((0, 0.500, BORE), (0, 0.503, BORE), 0.0048, n=14))

# ---------------------------------------------------------------- sights
rear_sight(g, -0.063, TOP + 0.0088, SIGHT, BLACK)
front_sight(g, 0.280, TOP + 0.0088, SIGHT, BLACK)

# ---------------------------------------------------------------- folding stock
# Hinge: a collar on the receiver, the knuckle on the right and the push button on the left.
g.add("body", BLACK, soft(loft([upper_cut(-0.108, 0.0170, 0.022, 0.0760), upper_cut(BACK + 0.001, 0.0180, 0.022, 0.0780)]), 0.0016))
g.add("body", "steel", soft(rod((0.0170, -0.102, 0.028), (0.0170, -0.102, 0.070), 0.0070, n=18), 0.001))
g.add("body", "steel_grey", screw((0.0170, -0.102, 0.0702), (0, 0, 1), 0.0044, 0.0012, "hex"))
g.add("body", "steel_grey", soft(lathe((-0.0165, -0.100, 0.050), (-0.0215, -0.100, 0.050), [(0, 0.0072), (0.0050, 0.0060)], 18), 0.0008))


def butt(y, top, low, half, power=4.0):
    return oval((0, y, (top + low) / 2), half, (top - low) / 2, n=28, power=power)


frame = loft([butt(-0.107, 0.070, 0.026, 0.0150), butt(-0.150, 0.068, 0.028, 0.0140), butt(-0.200, 0.072, 0.012, 0.0145), butt(-0.250, 0.076, -0.016, 0.0150),
              butt(-0.310, 0.077, -0.050, 0.0165), butt(-0.345, 0.075, -0.062, 0.0185), butt(-0.366, 0.076, -0.064, 0.0192)])
hole = bevel(prism([(-0.168, 0.038), (-0.318, 0.040), (-0.338, 0.026), (-0.338, -0.030), (-0.312, -0.032), (-0.210, 0.020)], 0.05), 0.010, 2)
cut(frame, hole)
g.add("body", TAN, soft(frame, 0.0030, 2, 40))
# Cheek piece with a ridge, the adjustment lever and its rod showing in the opening.
rest = loft([butt(-0.190, 0.078, 0.066, 0.0125, 3.0), butt(-0.215, 0.088, 0.064, 0.0170, 3.0), butt(-0.340, 0.090, 0.064, 0.0176, 3.0), butt(-0.362, 0.082, 0.064, 0.0160, 3.0)])
g.add("body", TAN, soft(rest, 0.0014, 1, 40))
g.add("body", "steel", rod((0, -0.160, 0.0360), (0, -0.342, 0.0150), 0.0042, n=12))
g.add("body", BLACK, soft(prism([(-0.232, 0.0300), (-0.190, 0.0360), (-0.192, 0.0250), (-0.226, 0.0190)], 0.0072), 0.0018))
for s in (-1, 1):
    g.add("body", TAN, soft(sweep([(s * 0.0165, -0.215, 0.0560), (s * 0.0170, -0.340, 0.0560)], flat_section(0.0024, 0.0050), up=(1, 0, 0)), 0.0009))
    g.add("body", "steel_grey", screw((s * 0.0190, -0.354, 0.040), (s, 0, 0), 0.0036, 0.0008, "hex"), screw((s * 0.0148, -0.128, 0.047), (s, 0, 0), 0.0030, 0.0007, "plain"))
ring, hole_dark = socket((-0.0186, -0.350, -0.042), (-1, 0, 0))
g.add("body", "steel", ring)
g.add("body", "dark", hole_dark)
pad = loft([butt(-0.3658, 0.077, -0.065, 0.0196), butt(-0.375, 0.077, -0.065, 0.0196), butt(-0.380, 0.071, -0.059, 0.0164)])
cut(pad, *[box((0, -0.380, z), (0.05, 0.004, 0.0032)) for z in (-0.038, -0.016, 0.006, 0.028, 0.050)])
g.add("body", "rubber", soft(pad, 0.0008, 1, 40))

for name, at in {"sight_rear": (0, -0.063, SIGHT), "sight_front": (0, 0.280, SIGHT), "muzzle": (0, 0.525, BORE), "port": (0.020, 0.048, 0.057),
                 "handle": (-0.034, 0.192, 0.060), "grip": (0, -0.060, -0.036), "guard": (0, 0.215, 0.0150), "load_point": (0, load[0], load[1]), "trigger_pivot": (0, 0.002, 0.016)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_LEFT", handle_pull=(0, -0.085, 0), load_rock=8,
         bolt_travel=0.070, locks_open=True, eye_relief=0.205, grip_lean=22, guard_half=0.022)
