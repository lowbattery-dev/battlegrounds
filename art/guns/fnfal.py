"""FN FAL: tall slim receiver, slotted handguard, folding carry and cocking handles, 20-round magazine. 1.09 m long.

Real sizes used: overall 1.09 m (butt at y -0.350, flash hider end at 0.740), barrel 0.533 m, sight radius 0.553 m,
sights 62 mm above the bore, receiver 32 mm wide and 50 mm tall over a lower that carries the grip and magazine well,
magazine 76 mm front to back, 27 mm wide. Pistol grip leans 18 degrees. Trigger to butt 0.350 m.
"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from parts import *

g = Gun("fnfal")
BORE = 0.048
SIGHT = 0.110
REAR, FRONT = -0.062, 0.491
MUZZLE = 0.740
GAS = BORE + 0.021          # the gas tube's line above the barrel


def cross(y, w, top, bottom, power=2.8, n=32):
    return oval((0, y, (top + bottom) / 2), w, (top - bottom) / 2, n=n, power=power)


# ---------------------------------------------------------------- upper receiver: a milled box with flats and cuts
upper = prism([(-0.074, 0.030), (0.172, 0.030), (0.175, 0.040), (0.175, 0.068), (0.166, 0.0725), (-0.066, 0.0725), (-0.078, 0.062), (-0.078, 0.038)], 0.0165)
# Ejection port on the right with the carrier behind it, the handle's track on the left, lightening cuts both sides.
cut(upper, bevel(box((0.0165, 0.046, 0.0585), (0.018, 0.074, 0.0165)), 0.002, 2))
cut(upper, bevel(box((-0.0165, 0.080, 0.0545), (0.0046, 0.150, 0.0058)), 0.0024, 3))
cut(upper, bevel(box((-0.0165, -0.020, 0.0400), (0.0030, 0.078, 0.0100)), 0.0030, 3), bevel(box((0.0165, -0.040, 0.0440), (0.0030, 0.050, 0.0130)), 0.0030, 3))
cut(upper, bevel(box((0.0165, 0.128, 0.0490), (0.0034, 0.060, 0.0160)), 0.0050, 3), bevel(box((-0.0165, 0.140, 0.0420), (0.0034, 0.044, 0.0090)), 0.0030, 3))
g.add("body", "steel_grey", bevel(upper, 0.0010, 2))
g.add("body", "dark", box((-0.004, 0.046, 0.0560), (0.0180, 0.074, 0.0170)), box((-0.0138, 0.080, 0.0545), (0.0004, 0.146, 0.0048)))
# The sheet top cover, pressed, with its two side ribs.
def arch(y, w, h):
    pts = []
    for i in range(13):
        a = math.pi * i / 12
        pts.append((w * math.copysign(abs(math.cos(a)) ** 0.45, math.cos(a)), y, 0.0718 + h * abs(math.sin(a)) ** 0.55))
    return pts
cover = loft([arch(-0.066, 0.0142, 0.0060), arch(-0.062, 0.0154, 0.0090), arch(0.0760, 0.0154, 0.0090), arch(0.0790, 0.0142, 0.0068)])
g.add("body", "steel", bevel(cover, 0.0005, 2))
for s in (-1, 1):
    g.add("body", "steel", bevel(box((s * 0.0110, 0.006, 0.0803), (0.0022, 0.112, 0.0016)), 0.0007, 2))
g.add("body", "steel_grey", bevel(box((0, -0.0672, 0.0758), (0.0110, 0.005, 0.0062)), 0.0012, 2))
serr = bevel(box((0, 0.0830, 0.0742), (0.0240, 0.009, 0.0040)), 0.0008, 1)
for i in range(3):
    cut(serr, box((0, 0.0805 + i * 0.0025, 0.0764), (0.03, 0.0008, 0.0012)))
g.add("body", "steel_grey", serr)
# Pins, the locking shoulder cross pin, markings.
g.add("body", "steel_grey", *pins([(-0.014, 0.0560)], 0.0164, 0.0040, 0.0005), *pins([(0.160, 0.0360), (0.096, 0.0345)], 0.0164, 0.0026, 0.0007))
g.add("body", "white_paint", text("KA 58-2461", (-0.01655, -0.005, 0.0645), 0.0052, (-1, 0, 0), (0, -1, 0), 0.00005))

# ---------------------------------------------------------------- lower receiver with the magazine well
lower = prism([(-0.086, 0.040), (-0.070, 0.0415), (-0.040, 0.0310), (0.130, 0.0310), (0.146, 0.022), (0.138, 0.002), (0.128, -0.006),
               (0.062, -0.006), (0.052, 0.004), (-0.030, 0.004), (-0.046, -0.004), (-0.074, 0.000), (-0.086, 0.012)], 0.0158)
cut(lower, box((0, 0.089, 0.0), (0.0276, 0.077, 0.07)))
cut(lower, *[bevel(box((s * 0.0162, 0.090, 0.0085), (0.0028, 0.056, 0.0120)), 0.0040, 3) for s in (-1, 1)])
g.add("body", "steel", bevel(lower, 0.0009, 2))
g.add("body", "dark", box((0, 0.089, 0.028), (0.027, 0.075, 0.004)))
# Flared lip round the magazine well.
lip = prism([(0.048, -0.0045), (0.130, -0.0090), (0.130, -0.0045), (0.048, 0.0000)], 0.0174)
cut(lip, box((0, 0.089, -0.005), (0.0276, 0.077, 0.03)))
g.add("body", "steel", bevel(lip, 0.0006, 1))
# Hinge pin, body pins, hammer and trigger pins.
g.add("body", "steel_grey", *pins([(0.133, 0.0170)], 0.0157, 0.0058, 0.0012), *pins([(-0.012, 0.0185), (0.022, 0.0200), (-0.052, 0.0200)], 0.0157, 0.0026, 0.0007))
for s in (-1, 1):
    g.add("body", "dark", rod((s * 0.0160, 0.133, 0.0170), (s * 0.0171, 0.133, 0.0170), 0.0024, n=12))
# Selector on the left, with its two marks, and the take-down lever behind it.
g.add("body", "steel_grey", rod((-0.0155, -0.022, 0.0140), (-0.0200, -0.022, 0.0140), 0.0068, n=20))
g.add("body", "steel", bevel(prism([(-0.026, 0.0165), (-0.018, 0.0180), (0.004, 0.0095), (0.002, 0.0055), (-0.022, 0.0090)], 0.0012, -0.0208), 0.0006, 2))
g.add("body", "white_paint", text("S", (-0.01595, -0.0040, 0.0230), 0.0055, (-1, 0, 0), (0, -1, 0), 0.00005))
g.add("body", "red_paint", text("R", (-0.01595, 0.0130, 0.0150), 0.0055, (-1, 0, 0), (0, -1, 0), 0.00005))
g.add("body", "steel", bevel(prism([(-0.080, 0.028), (-0.054, 0.020), (-0.050, 0.0135), (-0.056, 0.0125), (-0.080, 0.018)], 0.0016, -0.0172), 0.0007, 2))
g.add("body", "steel_grey", screw((-0.0180, -0.074, 0.0225), (-1, 0, 0), 0.0052, 0.0012, "cross"))

# ---------------------------------------------------------------- rear sight: a peep riding a slide on the lower
block = prism([(-0.090, 0.040), (-0.044, 0.040), (-0.046, 0.076), (-0.052, 0.0830), (-0.076, 0.0830), (-0.090, 0.070)], 0.0100)
g.add("body", "steel", bevel(block, 0.0014, 2))
g.add("body", "steel_grey", bevel(box((0, REAR - 0.001, 0.0855), (0.0140, 0.0180, 0.0070)), 0.0012, 2))
g.add("body", "steel_grey", bevel(box((0.0125, REAR - 0.001, 0.0845), (0.0060, 0.0100, 0.0090)), 0.0012, 2))
for i in range(3):
    g.add("body", "dark", box((0.0157, REAR - 0.004 + i * 0.003, 0.0845), (0.0006, 0.0010, 0.0080)))
for i in range(5):
    g.add("body", "white_paint", box((-0.01005, -0.072 + i * 0.0048, 0.0755), (0.0001, 0.0007, 0.0042 if i % 2 == 0 else 0.0026)))
g.add("body", "steel", *peep(REAR, SIGHT, 0.0038, 0.0078, 0.0036, 0.087))
for s in (-1, 1):
    wall = prism([(-0.082, 0.078), (-0.046, 0.078), (-0.052, 0.1000), (-0.060, 0.1100), (-0.070, 0.1100), (-0.080, 0.0960)], 0.0016, s * 0.0118)
    g.add("body", "steel", bevel(wall, 0.0009, 2))

# ---------------------------------------------------------------- stock, butt plate and grip (black moulded)
stock = loft([cross(y, w, t, b, p) for y, w, t, b, p in ((-0.0780, 0.0158, 0.0600, 0.0060, 4.5), (-0.0960, 0.0158, 0.0585, 0.0060, 3.6), (-0.1200, 0.0150, 0.0540, 0.0040, 2.8),
    (-0.1550, 0.0158, 0.0510, -0.0100, 2.6), (-0.2100, 0.0176, 0.0485, -0.0330, 2.6), (-0.2700, 0.0196, 0.0465, -0.0570, 2.8), (-0.3360, 0.0212, 0.0450, -0.0830, 3.0))])
g.add("body", "polymer", bevel(stock, 0.0010, 1, 40))
plate = loft([cross(-0.3355, 0.0218, 0.0458, -0.0840, 3.0), cross(-0.3470, 0.0218, 0.0458, -0.0840, 3.0), cross(-0.3500, 0.0198, 0.0434, -0.0815, 3.0)])
g.add("body", "steel", bevel(plate, 0.0008, 2))
g.add("body", "steel_grey", bevel(box((0, -0.3502, -0.010), (0.0240, 0.0014, 0.0480)), 0.0006, 1))
g.add("body", "steel_grey", screw((0, -0.3502, 0.0300), (0, -1, 0), 0.0050), screw((0, -0.3502, -0.0660), (0, -1, 0), 0.0050))
g.add("body", "steel", bevel(loft([cross(y, 0.0166, 0.0615, 0.0050, 4.5) for y in (-0.0900, -0.0760)]), 0.0009, 2))
g.add("body", "steel_grey", bevel(box((0, -0.286, -0.0635), (0.0140, 0.0340, 0.0040), (13, 0, 0)), 0.001, 2))
g.add("body", "steel_grey", sweep(smooth_path([(-0.0130, -0.286, -0.0650), (-0.0140, -0.287, -0.0790), (-0.0090, -0.287, -0.0840), (0.0090, -0.287, -0.0840), (0.0140, -0.287, -0.0790), (0.0130, -0.286, -0.0650)], 3), round_section(0.0018, 6), up=(0, 1, 0)))

grip_body = grip((-0.0400, 0.0060), lean=18, length=0.104, width=0.0148, depth=0.0218, swell=1.06, power=2.8)
g.add("body", "polymer_checker", grip_body)
a = math.radians(18)
g.add("body", "steel", bevel(box((0, -0.0400 - math.sin(a) * 0.107, 0.0060 - math.cos(a) * 0.107), (0.0285, 0.0480, 0.0042), (-18, 0, 0)), 0.0012, 2))
g.add("body", "steel_grey", screw((-0.0150, -0.0540, -0.042), (-1, 0, 0), 0.0036, 0.001))
g.add("body", "steel_grey", screw((0.0150, -0.0540, -0.042), (1, 0, 0), 0.0036, 0.001))

# ---------------------------------------------------------------- trigger guard, magazine catch, trigger
g.add("body", "steel", trigger_guard(-0.0220, 0.0470, 0.0060, drop=0.0345, width=0.0105, thick=0.0028))
g.add("body", "steel_grey", pins([(0.047, 0.0025)], 0.0070, 0.0024, 0.001)[0])
catch = prism([(0.0500, 0.002), (0.0580, 0.000), (0.0615, -0.0240), (0.0565, -0.0300), (0.0525, -0.0270), (0.0550, -0.0190)], 0.0075)
for i in range(3):
    cut(catch, box((0, 0.062, -0.0180 - i * 0.0040), (0.02, 0.0030, 0.0012)))
g.add("body", "steel_grey", bevel(catch, 0.0010, 2))
g.add("trigger", "steel_grey", trigger(top=0.010, bottom=-0.020, half=0.0032))

# ---------------------------------------------------------------- handguard with its cooling slots
def guard(y, w, top, bottom):
    return cross(y, w, top, bottom, 3.0, 28)
hand = loft([guard(0.1760, 0.0182, 0.0760, 0.0245), guard(0.1830, 0.0205, 0.0795, 0.0205), guard(0.3000, 0.0200, 0.0785, 0.0215), guard(0.4050, 0.0188, 0.0775, 0.0245), guard(0.4140, 0.0170, 0.0755, 0.0270)])
cutters, shadows = [], []
for i in range(6):
    y = 0.214 + i * 0.0335
    for s in (-1, 1):
        cutters.append(bevel(box((s * 0.0196, y, 0.0650), (0.0120, 0.0235, 0.0072)), 0.0035, 2))
        shadows.append(box((s * 0.0139, y, 0.0650), (0.0008, 0.0215, 0.0062)))
    cutters.append(bevel(box((0, y, 0.0790), (0.0090, 0.0235, 0.0090)), 0.0044, 2))
    shadows.append(box((0, y, 0.0747), (0.0075, 0.0215, 0.0008)))
# A long flute under the slots, where the fingers go.
for s in (-1, 1):
    cutters.append(sweep([(s * 0.0214, y, 0.0440) for y in (0.198, 0.206, 0.390, 0.398)], [(0.0016, -0.0040), (-0.0016, -0.0025), (-0.0016, 0.0025), (0.0016, 0.0040)]))
cut(hand, *cutters)
g.add("body", "polymer", bevel(hand, 0.0008, 1, 40))
g.add("body", "dark", *shadows)
for y0, y1 in ((0.1735, 0.1830), (0.4100, 0.4240)):
    g.add("body", "steel", bevel(loft([guard(y0, 0.0198, 0.0790, 0.0232), guard(y1, 0.0198, 0.0790, 0.0232)]), 0.0009, 2))
for y in (0.1785, 0.4170):
    g.add("body", "steel_grey", screw((-0.0196, y, 0.0420), (-1, 0, 0), 0.0034, 0.001), screw((0.0196, y, 0.0420), (1, 0, 0), 0.0034, 0.001))

# Carry handle, folded down the right side.
g.add("body", "steel", bevel(loft([guard(y, 0.0207, 0.0798, 0.0222) for y in (0.1850, 0.1940)]), 0.0008, 1))
for y in (0.1895, 0.2760):
    g.add("body", "steel_grey", sweep(smooth_path([(0.0195, 0.1895 if y < 0.2 else 0.1900, 0.0340), (0.0265, y, 0.0300), (0.0285, y, 0.0215)], 4), round_section(0.0026, 6), up=(0, 1, 0)))
g.add("body", "steel_grey", rod((0.0285, 0.187, 0.0215), (0.0285, 0.280, 0.0215), 0.0028, n=10))
g.add("body", "polymer_ribs", bevel(lathe((0.0290, 0.197, 0.0215), (0.0290, 0.270, 0.0215), [(0, 0.0062), (0.004, 0.0080), (0.069, 0.0080), (0.073, 0.0062)], 16), 0.0006, 1))

# ---------------------------------------------------------------- barrel, gas block, regulator, front sight
g.add("body", "steel", lathe((0, 0.150, BORE), (0, 0.640, BORE), [(0, 0.0122), (0.065, 0.0122), (0.080, 0.0098), (0.300, 0.0092), (0.320, 0.0086), (0.490, 0.0086)], 20))
g.add("body", "steel", rod((0, 0.150, GAS), (0, 0.462, GAS), 0.0074, n=20))
gas = prism([(0.458, BORE - 0.012), (0.508, BORE - 0.012), (0.510, BORE + 0.004), (0.503, GAS + 0.011), (0.462, GAS + 0.011), (0.458, BORE + 0.006)], 0.0105)
g.add("body", "steel_grey", bevel(gas, 0.0030, 3))
for y0, y1 in ((0.460, 0.470), (0.496, 0.506)):
    g.add("body", "steel", bevel(rod((0, y0, BORE), (0, y1, BORE), 0.0128, n=24), 0.0008, 2))
# The gas regulator: a notched collar and plug in front of the block.
g.add("body", "steel_grey", knob((0, 0.508, GAS), (0, 0.522, GAS), 0.0102, 14, 0.0012))
g.add("body", "steel", bevel(rod((0, 0.522, GAS), (0, 0.532, GAS), 0.0075, n=20), 0.0012, 2))
g.add("body", "dark", box((0, 0.5322, GAS), (0.0100, 0.0006, 0.0018)))
g.add("body", "steel_grey", screw((-0.0103, 0.484, BORE + 0.006), (-1, 0, 0), 0.0030, 0.001), screw((0.0103, 0.484, BORE + 0.006), (1, 0, 0), 0.0030, 0.001))
tower = prism([(0.470, GAS + 0.009), (0.508, GAS + 0.009), (0.500, 0.0935), (0.480, 0.0935)], 0.0058)
g.add("body", "steel", bevel(tower, 0.0014, 2))
g.add("body", "steel", bevel(box((0, FRONT, 0.0945), (0.0160, 0.0140, 0.0050)), 0.0012, 2))
g.add("body", "steel_grey", rod((0, FRONT, 0.095), (0, FRONT, SIGHT), 0.0019, 0.0016, n=12))
g.add("body", "steel", bevel(ears((0, FRONT, SIGHT - 0.0015), 0.0122, 0.0024, 0.0110, -55, 235, 28), 0.0005, 1))
for s in (-1, 1):
    g.add("body", "steel", bevel(prism([(FRONT - 0.0055, 0.092), (FRONT + 0.0055, 0.092), (FRONT + 0.0050, 0.103), (FRONT - 0.0050, 0.103)], 0.0014, s * 0.0078), 0.0006, 1))
# Front sling loop and bayonet lug.
g.add("body", "steel", bevel(rod((0, 0.428, BORE), (0, 0.444, BORE), 0.0118, n=24), 0.0008, 2))
g.add("body", "steel_grey", sweep(smooth_path([(-0.0100, 0.436, BORE - 0.006), (-0.0200, 0.436, BORE - 0.012), (-0.0210, 0.436, BORE - 0.026), (-0.0140, 0.436, BORE - 0.032), (-0.0060, 0.436, BORE - 0.012)], 4), round_section(0.0016, 6), up=(0, 1, 0)))
g.add("body", "steel", bevel(prism([(0.556, BORE - 0.008), (0.580, BORE - 0.008), (0.576, BORE - 0.0175), (0.560, BORE - 0.0175)], 0.0038), 0.0012, 2))

# Long combination flash hider and grenade spigot.
hider = lathe((0, 0.578, BORE), (0, MUZZLE, BORE), [(0, 0.0100), (0.012, 0.0100), (0.014, 0.0122), (0.022, 0.0122), (0.024, 0.0108), (0.098, 0.0108), (0.100, 0.0120),
                                                    (0.104, 0.0108), (0.156, 0.0110), (0.158, 0.0122), (0.162, 0.0122), (0.162, 0.0066), (0.075, 0.0062)], 24)
for i in range(4):
    slot = bevel(box((0, 0.7085, BORE + 0.0098), (0.0040, 0.0480, 0.0120)), 0.0019, 1)
    cut(hider, turn(slot, 90 * i + 45, "Y", (0, 0, BORE)))
g.add("body", "steel", bevel(hider, 0.0005, 1))
g.add("body", "dark", rod((0, 0.650, BORE), (0, 0.685, BORE), 0.0056, n=20))
for y in (0.612, 0.622, 0.632):
    g.add("body", "steel", lathe((0, y, BORE), (0, y + 0.004, BORE), [(0, 0.0106), (0.001, 0.0116), (0.003, 0.0116), (0.004, 0.0106)], 20))

# ---------------------------------------------------------------- bolt carrier in the port, and the folding handle
g.add("bolt", "bright", bevel(box((0.0098, 0.044, 0.0588), (0.0090, 0.088, 0.0136)), 0.0030, 3))
g.add("bolt", "steel_grey", bevel(box((0.0140, 0.066, 0.0590), (0.0016, 0.030, 0.0100)), 0.0006, 1))
g.add("bolt", "dark", box((0.01485, 0.022, 0.0590), (0.0002, 0.0016, 0.0120)), box((0.01485, 0.064, 0.0590), (0.0002, 0.0014, 0.0090)))
for i in range(5):
    g.add("bolt", "dark", box((0.01435, 0.028 + i * 0.0032, 0.0622), (0.0002, 0.0012, 0.0060)))
g.add("handle", "steel_grey", bevel(box((-0.0178, 0.112, 0.0545), (0.0040, 0.022, 0.0085)), 0.0012, 2))
g.add("handle", "steel_grey", bevel(rod((-0.0180, 0.116, 0.0545), (-0.0290, 0.116, 0.0545), 0.0042, n=14), 0.0008, 1))
g.add("handle", "steel", knob((-0.0280, 0.116, 0.0545), (-0.0420, 0.116, 0.0545), 0.0064, 16, 0.0006))

# ---------------------------------------------------------------- magazine: nearly straight, pressed panels
mag, foot = magazine(0.089, 0.030, 0.160, depth=0.0375, half=0.0134, lean=5, ribs=((-0.68, -0.40), (0.36, 0.66)), base=0.0065, flare=0.0012)
for s in (-1, 1):
    for way in (-1, 1):
        rib = [(s * 0.0133, 0.089 + way * 0.010 + t * 0.0875, 0.030 - t) for t in (0.050, 0.145)]
        merge(mag, sweep(rib, round_section(0.0013, 6), up=(1, 0, 0)))
g.add("magazine", "steel_grey", mag)
g.add("magazine", "steel_grey", foot)
g.add("magazine", "steel_grey", bevel(box((0, 0.1280, 0.012), (0.0095, 0.0045, 0.010)), 0.001, 2), bevel(box((0, 0.0505, 0.010), (0.0085, 0.0040, 0.008)), 0.001, 2))
for s in (-1, 1):
    g.add("magazine", "steel_grey", bevel(box((s * 0.0096, 0.080, 0.0325), (0.0042, 0.050, 0.0060), (0, s * -24, 0)), 0.0008, 2))
cartridge(g, "magazine", (0.0012, 0.057, 0.0355), "7.62x51")
cartridge(g, "round", (0.0, 0.0, 0.0), "7.62x51")

load = magazine_end(0.089, 0.030, 0.160, lean=5, t=0.110)
for name, at in {"sight_rear": (0, REAR, SIGHT), "sight_front": (0, FRONT, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.020, 0.048, 0.062), "handle": (-0.040, 0.116, 0.0545),
                 "grip": (0, -0.054, -0.040), "guard": (0, 0.290, 0.0215), "load_point": (0, load[0], load[1]), "trigger_pivot": (0, 0.002, 0.012)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_LEFT", handle_pull=(0, -0.090, 0), load_rock=18,
    bolt_travel=0.080, locks_open=True, eye_relief=0.195, grip_lean=18, guard_half=0.0202)
