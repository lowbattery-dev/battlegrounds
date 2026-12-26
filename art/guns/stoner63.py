"""Stoner 63A light machine gun, magazine underneath: stamped receiver, pierced heat shield, bipod, olive furniture.

1.02 m long. Barrel 508 mm (crown at y 0.620, flash hider to 0.660), butt pad at y -0.362, receiver 38 mm wide,
30-round curved magazine ahead of the trigger, cocking handle forward on the left.
"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from parts import *

g = Gun("stoner63")
BORE = 0.052
SIGHT = 0.124
GAS = BORE + 0.0255        # the gas tube runs above the barrel
FRONT, REAR = 0.462, -0.058


def fine(obj, width=0.0007):
    return bevel(obj, width, 1)


# ---------------------------------------------------------------- receiver: a folded steel box with pressed ribs
def section(y, w=0.0188, low=0.0180, high=0.0900):
    c = 0.0060
    return [(-w + 0.002, y, low), (w - 0.002, y, low), (w, y, low + 0.002), (w, y, high - c), (w - c, y, high), (-w + c, y, high), (-w, y, high - c), (-w, y, low + 0.002)]


shell = loft([section(-0.108, 0.0175, 0.022, 0.0870), section(-0.102), section(0.178), section(0.186, 0.0175, 0.022, 0.0870)])
port = box((0.019, 0.022, 0.0640), (0.016, 0.070, 0.022))
cut(shell, port)
g.add("body", "steel", bevel(shell, 0.0012, 2))
g.add("body", "dark", box((0.006, 0.022, 0.064), (0.012, 0.072, 0.023)))
# Folded flanges along the top and bottom, and the pressed ribs on the sides.
for s in (-1, 1):
    for z, thick in ((0.0232, 0.0062), (0.0815, 0.0034)):
        g.add("body", "steel", fine(box((s * 0.0190, 0.038, z), (0.0022, 0.280, thick)), 0.0008))
for y0, y1, z in ((0.068, 0.168, 0.066), (0.068, 0.168, 0.049), (-0.098, -0.022, 0.049)):
    g.add("body", "steel", bevel(box((-0.0190, (y0 + y1) / 2, z), (0.0028, y1 - y0, 0.0085)), 0.0013, 2))
for y0, y1, z in ((0.068, 0.168, 0.049), (-0.098, -0.022, 0.049)):
    g.add("body", "steel", bevel(box((0.0190, (y0 + y1) / 2, z), (0.0028, y1 - y0, 0.0085)), 0.0013, 2))
# Rivets and the three big assembly pins.
g.add("body", "steel_grey", *pins([(-0.094, 0.0325), (-0.030, 0.0280), (0.012, 0.0325), (0.118, 0.0290), (0.150, 0.0290), (0.176, 0.0580)], 0.0188, 0.0027, 0.0008))
for y, z in ((-0.086, 0.066), (0.030, 0.0270), (0.172, 0.036)):
    for s in (-1, 1):
        g.add("body", "steel", lathe((s * 0.0180, y, z), (s * 0.03, y, z), [(0, 0.0068), (0.0028, 0.0068), (0.0034, 0.0056), (0.0034, 0)], 18))
        g.add("body", "steel_grey", screw((s * 0.0211, y, z), (s, 0, 0), 0.0036, 0.0006, "slot"))
# Top cover over the feed, with its seam, latch and the little rail for the rear sight.
cover = prism([(-0.030, 0.0885), (0.166, 0.0885), (0.158, 0.0965), (-0.022, 0.0965)], 0.0140)
g.add("body", "steel", bevel(cover, 0.0022, 2))
for i in range(5):
    g.add("body", "steel", fine(box((0, 0.030 + i * 0.022, 0.0968), (0.0200, 0.0080, 0.0022)), 0.0009))
g.add("body", "steel_grey", fine(box((0, -0.028, 0.0940), (0.0190, 0.0085, 0.0080)), 0.0016))
g.add("body", "steel_grey", rod((-0.0150, 0.158, 0.0900), (0.0150, 0.158, 0.0900), 0.0032, n=14))
g.add("body", "white_paint", text("CAL 5.56", (-0.01890, 0.038, 0.0650), 0.0062, (-1, 0, 0), (0, -1, 0), 0.00006),
      text("ST 63A  0294", (-0.01890, 0.038, 0.0550), 0.0058, (-1, 0, 0), (0, -1, 0), 0.00006))
# Ejection port frame and the spent-case chute behind it.
for dy, dz, sy, sz in ((0, 0.0122, 0.076, 0.0028), (0, -0.0122, 0.076, 0.0028), (-0.0378, 0, 0.0040, 0.026), (0.0378, 0, 0.0040, 0.026)):
    g.add("body", "steel_grey", fine(box((0.0190, 0.022 + dy, 0.0640 + dz), (0.0026, sy, sz))))
g.add("body", "steel", bevel(loft([[(0.0180, -0.018, 0.050), (0.0262, -0.018, 0.055), (0.0245, -0.018, 0.074), (0.0180, -0.018, 0.078)],
                                   [(0.0180, -0.034, 0.053), (0.0192, -0.034, 0.056), (0.0192, -0.034, 0.072), (0.0180, -0.034, 0.075)]]), 0.0014, 1))
# The bolt behind the port.
carrier = lathe((0.0075, -0.014, 0.0640), (0.0075, 0.062, 0.0640), [(0, 0.0095), (0.002, 0.0112), (0.050, 0.0112), (0.051, 0.0094), (0.058, 0.0094), (0.059, 0.0112), (0.076, 0.0108)], 24)
g.add("bolt", "bright", fine(carrier, 0.0004), fine(box((0.0180, 0.016, 0.0640), (0.0030, 0.030, 0.0055))))

# ---------------------------------------------------------------- cocking handle, forward on the left
g.add("body", "dark", box((-0.0190, 0.122, 0.0770), (0.0010, 0.104, 0.0062)))
g.add("handle", "steel_grey", fine(box((-0.0200, 0.158, 0.0770), (0.0030, 0.030, 0.0085)), 0.001),
      lathe((-0.0200, 0.158, 0.0770), (-0.0600, 0.158, 0.0770), [(0, 0.0046), (0.014, 0.0040), (0.015, 0.0066), (0.030, 0.0068), (0.032, 0.0056), (0.032, 0)], 16))

# ---------------------------------------------------------------- trigger housing, controls, pistol grip
housing = prism([(-0.078, 0.0190), (0.030, 0.0190), (0.030, 0.0070), (0.024, 0.0020), (-0.026, 0.0020), (-0.034, -0.0060), (-0.066, -0.0030), (-0.078, 0.0080)], 0.0150)
g.add("body", "steel", bevel(housing, 0.0016, 2))
g.add("body", "steel_grey", bevel(lathe((-0.0145, -0.046, 0.0095), (-0.0185, -0.046, 0.0095), [(0, 0.0060), (0.0040, 0.0052)], 18), 0.0007, 1))
g.add("body", "steel_grey", fine(prism([(-0.0490, 0.0068), (-0.0455, 0.0050), (-0.0215, 0.0092), (-0.0200, 0.0122), (-0.0230, 0.0138), (-0.0490, 0.0130)], 0.0012, -0.0190)))
g.add("body", "white_paint", text("S", (-0.01525, -0.0620, 0.0105), 0.0050, (-1, 0, 0), (0, -1, 0), 0.00006),
      text("F", (-0.01525, -0.0180, 0.0145), 0.0050, (-1, 0, 0), (0, -1, 0), 0.00006),
      text("A", (-0.01525, -0.0050, 0.0110), 0.0050, (-1, 0, 0), (0, -1, 0), 0.00006))
g.add("body", "steel_grey", *pins([(-0.070, 0.0105), (0.018, 0.0110)], 0.0150, 0.0030, 0.0008))
bow = [(0, y, z) for y, z in smooth_path([(-0.0280, 0.0030), (-0.0270, -0.0160), (-0.0190, -0.0250), (-0.0020, -0.0270), (0.0180, -0.0250), (0.0270, -0.0130), (0.0290, 0.0050)], 5)]
g.add("body", "steel", fine(sweep(bow, flat_section(0.0095, 0.0026))))
g.add("trigger", "steel_grey", trigger(0.0, 0.016, -0.0170, 0.0030))
g.add("body", "polymer_green_checker", grip((-0.0455, 0.0030), lean=21.0, length=0.098, width=0.0152, depth=0.0214, swell=1.06, fingers=3))
end = (0, -0.0455 - math.sin(math.radians(21)) * 0.098, 0.0030 - math.cos(math.radians(21)) * 0.098)
g.add("body", "steel_grey", screw(end, (0, -0.36, -0.93), 0.0052, 0.0008, "slot"))

# ---------------------------------------------------------------- magazine well and the magazine
well = prism([(0.0335, 0.0190), (0.1085, 0.0190), (0.1085, -0.0060), (0.1040, -0.0100), (0.0335, -0.0020)], 0.0160)
cut(well, box((0, 0.0710, -0.012), (0.0252, 0.0660, 0.050)))
g.add("body", "steel", bevel(well, 0.0012, 2))
g.add("body", "dark", box((0, 0.071, 0.013), (0.024, 0.064, 0.008)))
catch = prism([(0.0270, 0.0100), (0.0335, 0.0120), (0.0335, -0.0090), (0.0290, -0.0180), (0.0235, -0.0150), (0.0275, -0.0050)], 0.0060)
g.add("body", "steel_grey", fine(catch, 0.0009))
# The same curve as parts.magazine draws, in fewer steps and with single-face edges (that one costs 6,000 triangles).
def mag_cut(t, grow=0.0):
    a = math.radians(1.0) + t / 0.340
    cy = 0.0710 + 0.340 * (math.cos(math.radians(1.0)) - math.cos(a))
    cz = 0.0180 - 0.340 * (math.sin(a) - math.sin(math.radians(1.0)))
    cross = [(-1.0, 0.50), (-0.93, 0.92), (-0.82, 1.0), (-0.62, 1.0), (-0.58, 0.86), (-0.38, 0.86), (-0.34, 1.0), (-0.12, 1.0), (-0.08, 0.86),
             (0.12, 0.86), (0.16, 1.0), (0.40, 1.0), (0.44, 0.86), (0.64, 0.86), (0.68, 1.0), (0.86, 0.98), (0.97, 0.82), (1.0, 0.50)]
    d, w = 0.0318 + grow, 0.0120 + grow
    ring = [(w * x, cy + math.cos(a) * d * f, cz + math.sin(a) * d * f) for f, x in cross]
    return ring + [(-w * x, cy + math.cos(a) * d * f, cz + math.sin(a) * d * f) for f, x in reversed(cross)]


g.add("magazine", "steel", fine(loft([mag_cut(t) for t in np.linspace(0, 0.196, 14)])))
g.add("magazine", "steel_grey", fine(loft([mag_cut(0.195, 0.0012), mag_cut(0.2015, 0.0012)]), 0.0008))
for s in (-1, 1):
    g.add("magazine", "steel_grey", fine(box((s * 0.0090, 0.066, 0.0200), (0.0030, 0.046, 0.0055), (0, s * -26, 0)), 0.0006))
cartridge(g, "magazine", (0.0012, 0.0420, 0.0215), "5.56")
cartridge(g, "round", (0.0, 0.0, 0.0), "5.56")
load_y, load_z = magazine_end(0.0710, 0.0180, 0.196, curve=0.340, lean=1.0, t=0.120)

# ---------------------------------------------------------------- barrel, gas system, pierced heat shield
g.add("body", "steel", lathe((0, 0.180, BORE), (0, 0.622, BORE), [(0, 0.0140), (0.040, 0.0140), (0.044, 0.0108), (0.255, 0.0102), (0.259, 0.0090), (0.442, 0.0086)], 24))
g.add("body", "steel_grey", rod((0, 0.183, GAS), (0, 0.455, GAS), 0.0075, n=18))
for y in (0.205, 0.300, 0.395):
    g.add("body", "steel", fine(box((0, y, (BORE + GAS) / 2), (0.0110, 0.010, 0.016)), 0.0012))
# The shield: a thin stamped half-tube over both, with rows of oval holes.
def shield_ring(y, grow=0.0):
    outer, inner = [], []
    for i in range(13):
        a = math.radians(-24 + 228 * i / 12)
        outer.append(((0.0232 + grow) * math.cos(a), y, BORE + 0.010 + (0.0272 + grow) * math.sin(a)))
        inner.append(((0.0214 + grow) * math.cos(a), y, BORE + 0.010 + (0.0254 + grow) * math.sin(a)))
    return outer + inner[::-1]


shield = loft([shield_ring(0.186), shield_ring(0.418)])
openings = []
for i in range(6):
    y = 0.208 + i * 0.0375
    for angle, shift in ((0, 0.0), (48, 0.0187), (-48, 0.0187)):
        if y + shift < 0.410:
            openings.append(turn(bevel(box((0, y + shift, BORE + 0.010 + 0.027), (0.0112, 0.0250, 0.016)), 0.0054, 1, 50), angle, "Y", (0, 0, BORE + 0.010)))
    for angle in (90, -90):
        openings.append(turn(bevel(box((0, y, BORE + 0.010 + 0.024), (0.0095, 0.0230, 0.014)), 0.0045, 1, 50), angle, "Y", (0, 0, BORE + 0.010)))
cut(shield, *openings)
g.add("body", "steel_grey", bevel(shield, 0.0005, 1, 40))
for y in (0.190, 0.414):
    g.add("body", "steel", fine(loft([shield_ring(y - 0.004, 0.0009), shield_ring(y + 0.004, 0.0009)]), 0.0008))

# Fore-end below, olive, ribbed for the left hand.
def fore(y, w, low, high=BORE + 0.006):
    return oval((0, y, (low + high) / 2), w, (high - low) / 2, n=28, power=3.0)


under = loft([fore(0.187, 0.0215, 0.0200), fore(0.194, 0.0240, 0.0170), fore(0.350, 0.0236, 0.0180), fore(0.372, 0.0215, 0.0250)])
cut(under, *[bevel(box((s * 0.0246, 0.280, BORE - 0.012 - i * 0.0095), (0.0038, 0.145, 0.0042)), 0.0017, 1) for s in (-1, 1) for i in range(2)])
g.add("body", "polymer_green", bevel(under, 0.0009, 2, 40))
g.add("body", "steel_grey", *pins([(0.200, BORE - 0.004), (0.358, BORE - 0.004)], 0.0238, 0.0030, 0.0008))

# Gas block with the front sight: a tall tower, two wings and the post.
block = prism([(0.438, BORE - 0.012), (0.488, BORE - 0.012), (0.488, BORE + 0.012), (0.476, GAS + 0.012), (0.440, GAS + 0.012)], 0.0118)
g.add("body", "steel", bevel(block, 0.0022, 2))
g.add("body", "steel_grey", bevel(knob((0, 0.488, GAS), (0, 0.502, GAS), 0.0086, 10, 0.0008), 0.0005, 1))
tower = prism([(0.446, GAS + 0.010), (0.480, GAS + 0.010), (0.470, SIGHT - 0.0115), (0.452, SIGHT - 0.0115)], 0.0056)
g.add("body", "steel", bevel(tower, 0.0012, 2))
g.add("body", "steel", fine(box((0, FRONT, SIGHT - 0.0120), (0.0150, 0.0180, 0.0038)), 0.0009))
for s in (-1, 1):
    wing = sweep(smooth_path([(s * 0.0056, FRONT, SIGHT - 0.0130), (s * 0.0092, FRONT, SIGHT - 0.0080), (s * 0.0095, FRONT, SIGHT), (s * 0.0078, FRONT, SIGHT + 0.0064)], 5), flat_section(0.0140, 0.0024), up=(0, 1, 0))
    g.add("body", "steel", fine(wing))
g.add("body", "steel_grey", rod((0, FRONT, SIGHT - 0.0105), (0, FRONT, SIGHT), 0.0014, 0.0011, n=14))
# Muzzle: collar and a long slotted flash hider.
g.add("body", "steel_grey", knob((0, 0.612, BORE), (0, 0.621, BORE), 0.0112, 10))
hider = lathe((0, 0.620, BORE), (0, 0.660, BORE), [(0, 0.0100), (0.0030, 0.0100), (0.0045, 0.0118), (0.0392, 0.0118), (0.0400, 0.0108), (0.0400, 0.0054), (0.0080, 0.0054)], 22)
cut(hider, *[turn(box((0, 0.6510, BORE + 0.0118), (0.0030, 0.0220, 0.0150)), a, "Y", (0, 0, BORE)) for a in (0, 60, 120, 180, 240, 300)])
g.add("body", "steel", hider)
g.add("body", "dark", rod((0, 0.628, BORE), (0, 0.630, BORE), 0.0050, n=16))

# Bipod: clamped behind the muzzle, legs folded forward under the barrel.
g.add("body", "steel", bevel(lathe((0, 0.505, BORE), (0, 0.533, BORE), [(0, 0.0128), (0.028, 0.0128)], 22), 0.0012, 1, 40))
g.add("body", "steel", bevel(box((0, 0.519, BORE - 0.0165), (0.0300, 0.0220, 0.0130)), 0.0030, 2))
for s in (-1, 1):
    top, foot = (s * 0.0140, 0.522, BORE - 0.0200), (s * 0.0185, 0.596, BORE - 0.0270)
    g.add("body", "steel", rod(top, foot, 0.0052, n=14))
    g.add("body", "steel_grey", rod(foot, (s * 0.0192, 0.622, BORE - 0.0294), 0.0038, n=12))
    g.add("body", "steel", fine(box((s * 0.0195, 0.626, BORE - 0.0298), (0.0095, 0.0085, 0.0125)), 0.0022))
    g.add("body", "steel_grey", screw((s * 0.0158, 0.519, BORE - 0.0175), (s, 0, 0), 0.0038, 0.0012, "hex"))
g.add("body", "steel_grey", spring((-0.012, 0.548, BORE - 0.0222), (0.012, 0.548, BORE - 0.0222), 0.0026, 0.0007, 7))

# Carry handle, folded down along the left side so the sights stay clear: a collar, two arms and the grip.
g.add("body", "steel", bevel(box((0, 0.400, BORE + 0.010), (0.0490, 0.0120, 0.0120)), 0.0028, 1))
path = smooth_path([(-0.0240, 0.400, BORE + 0.010), (-0.0350, 0.397, BORE + 0.009), (-0.0370, 0.383, BORE + 0.008), (-0.0370, 0.305, BORE + 0.008), (-0.0350, 0.291, BORE + 0.008), (-0.0240, 0.288, BORE + 0.008)], 4)
g.add("body", "steel_grey", sweep(path, round_section(0.0030, 8), up=(0, 0, 1)))
g.add("body", "polymer", fine(lathe((-0.0370, 0.308, BORE + 0.008), (-0.0370, 0.378, BORE + 0.008), [(0, 0.0048), (0.006, 0.0076), (0.064, 0.0076), (0.070, 0.0048)], 16)))

# ---------------------------------------------------------------- rear sight: a drum-adjusted aperture between thick wings
base = prism([(-0.090, 0.0880), (-0.034, 0.0880), (-0.034, 0.1000), (-0.042, 0.1060), (-0.082, 0.1060), (-0.090, 0.1000)], 0.0150)
g.add("body", "steel", bevel(base, 0.0016, 2))
for s in (-1, 1):
    wing = prism([(-0.078, 0.1040), (-0.040, 0.1040), (-0.044, SIGHT - 0.0030), (-0.050, SIGHT + 0.0056), (-0.068, SIGHT + 0.0056), (-0.075, SIGHT - 0.0030)], 0.0019, s * 0.0114)
    g.add("body", "steel", bevel(wing, 0.0012, 2))
g.add("body", "steel_grey", *peep(REAR, SIGHT, 0.0046, 0.0072, 0.0030, base=0.1050))
g.add("body", "steel_grey", bevel(knob((0.0134, -0.0600, 0.1080), (0.0220, -0.0600, 0.1080), 0.0100, 14, 0.0010), 0.0006, 1))
g.add("body", "steel_grey", screw((0.0218, -0.0600, 0.1080), (1, 0, 0), 0.0038, 0.0006, "slot"), screw((-0.0148, -0.0620, 0.0960), (-1, 0, 0), 0.0034, 0.0008, "hex"))

# ---------------------------------------------------------------- stock
def butt(y, w, top, bottom, power=2.8):
    return oval((0, y, (top + bottom) / 2), w, (top - bottom) / 2, n=32, power=power)


stock = loft([butt(-0.1140, 0.0172, 0.0840, 0.0250, 3.4), butt(-0.1350, 0.0172, 0.0815, 0.0200), butt(-0.1800, 0.0180, 0.0790, -0.0020), butt(-0.2400, 0.0192, 0.0800, -0.0300),
              butt(-0.3000, 0.0200, 0.0810, -0.0540), butt(-0.3480, 0.0204, 0.0800, -0.0660)])
window = prism([(-0.3250, -0.0340), (-0.3250, 0.0160), (-0.2500, 0.0160), (-0.2520, 0.0040), (-0.3050, -0.0330)], 0.05)
cut(stock, window, *[bevel(box((s * 0.0222, -0.2450, 0.0500), (0.0080, 0.140, 0.0180)), 0.0038, 1) for s in (-1, 1)])
g.add("body", "polymer_green", bevel(stock, 0.0024, 2, 45))
g.add("body", "steel", bevel(loft([butt(-0.1080, 0.0184, 0.0880, 0.0200, 4.0), butt(-0.1190, 0.0184, 0.0860, 0.0220, 3.6)]), 0.0010, 1))
pad = loft([butt(-0.3476, 0.0210, 0.0808, -0.0668), butt(-0.3580, 0.0210, 0.0808, -0.0668), butt(-0.3620, 0.0190, 0.0785, -0.0645)])
g.add("body", "rubber_ribs", fine(pad, 0.0009))
g.add("body", "steel_grey", sling_loop((0, -0.2950, -0.0525), 0.026, 0.015, 0.0016), *pins([(-0.150, 0.0560)], 0.0172, 0.0034, 0.0008))
g.add("body", "steel_grey", sling_loop((-0.0188, 0.176, 0.0360), 0.018, 0.012, 0.0014, side=True))

for name, at in {"sight_rear": (0, REAR, SIGHT), "sight_front": (0, FRONT, SIGHT), "muzzle": (0, 0.660, BORE), "port": (0.022, 0.022, 0.064),
                 "handle": (-0.052, 0.158, 0.077), "grip": (0, -0.0640, -0.0400), "guard": (0, 0.265, 0.0178), "load_point": (0, load_y, load_z),
                 "trigger_pivot": (0, 0.002, 0.016)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_LEFT", handle_pull=(0, -0.090, 0), bolt_travel=0.070, locks_open=True,
         eye_relief=0.160, peep=0.0072, grip_lean=21, guard_half=0.0240)
