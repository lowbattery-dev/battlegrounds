"""M14: one-piece walnut stock with a semi-pistol wrist, brown glass-fibre handguard, 20-round magazine. 1.118 m long.

Real sizes used: overall 1.118 m (butt at y -0.345, flash hider end at 0.773), barrel 0.559 m from the breech face,
sight radius 0.678 m, sights 42 mm above the bore, butt 128 mm deep, stock 47 mm wide at the action,
magazine 80 mm front to back, 27 mm wide, 125 mm showing under the stock. Trigger to butt 0.345 m.
"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from parts import *

g = Gun("m14")
BORE = 0.045
SIGHT = 0.087
REAR, FRONT = -0.038, 0.652          # rear aperture and front blade
MUZZLE = 0.773
BOLT_Z = BORE + 0.006


def cross(y, w, top, bottom, power=2.8, n=32):
    return oval((0, y, (top + bottom) / 2), w, (top - bottom) / 2, n=n, power=power)


def band(y0, y1, w, top, bottom, power=2.8):
    return bevel(loft([cross(y0, w, top, bottom, power), cross(y1, w, top, bottom, power)]), 0.0007, 2)


# ---------------------------------------------------------------- walnut stock, one piece
sections = [(-0.3400, 0.0208, 0.0270, -0.1005, 2.6), (-0.3100, 0.0220, 0.0300, -0.0950, 2.5), (-0.2500, 0.0214, 0.0330, -0.0830, 2.4),
            (-0.1900, 0.0196, 0.0350, -0.0680, 2.4), (-0.1550, 0.0174, 0.0340, -0.0585, 2.3), (-0.1320, 0.0160, 0.0300, -0.0575, 2.3),
            (-0.1130, 0.0158, 0.0280, -0.0540, 2.3), (-0.1000, 0.0162, 0.0295, -0.0430, 2.3), (-0.0860, 0.0170, 0.0335, -0.0270, 2.4), (-0.0720, 0.0188, 0.0400, -0.0150, 2.6),
            (-0.0520, 0.0214, 0.0450, -0.0080, 3.0), (-0.0200, 0.0232, 0.0455, -0.0060, 3.2), (0.0600, 0.0236, 0.0455, -0.0085, 3.4),
            (0.1500, 0.0232, 0.0455, -0.0075, 3.2), (0.1950, 0.0217, 0.0445, -0.0030, 3.0), (0.2800, 0.0210, 0.0430, 0.0000, 3.0),
            (0.3600, 0.0200, 0.0420, 0.0045, 2.9), (0.4140, 0.0188, 0.0410, 0.0090, 2.8)]
stock = loft([cross(*s) for s in sections])
# The magazine well and the channel the receiver beds into.
cut(stock, box((0, 0.104, 0.012), (0.0285, 0.084, 0.09)), box((0, 0.045, 0.052), (0.0340, 0.2400, 0.030)))
# The long finger groove down each side of the fore-end, and the cut for the selector on the right.
for s in (-1, 1):
    cut(stock, sweep([(s * 0.0232, y, z) for y, z in ((0.196, 0.0215), (0.206, 0.0215), (0.300, 0.0225), (0.372, 0.0240), (0.384, 0.0240))],
                     [(0.0020, -0.0042), (-0.0020, -0.0030), (-0.0020, 0.0030), (0.0020, 0.0042)]))
cut(stock, bevel(box((0.0240, 0.018, 0.0405), (0.0060, 0.036, 0.0140)), 0.004, 3))
g.add("body", "wood", bevel(stock, 0.0009, 1, 40))
g.add("body", "dark", box((0, 0.104, 0.038), (0.0270, 0.082, 0.010)))

# Steel butt plate with its trap door, hinge and screws.
plate = loft([cross(-0.3398, 0.0214, 0.0278, -0.1012, 2.6), cross(-0.3440, 0.0214, 0.0278, -0.1012, 2.6), cross(-0.3458, 0.0196, 0.0256, -0.0990, 2.6)])
g.add("body", "steel", bevel(plate, 0.0007, 2))
g.add("body", "steel_grey", bevel(box((0, -0.3460, -0.0270), (0.0250, 0.0014, 0.0500)), 0.0006, 1))
g.add("body", "steel_grey", rod((-0.0110, -0.3462, 0.0008), (0.0110, -0.3462, 0.0008), 0.0022, n=12))
g.add("body", "steel_grey", screw((0, -0.3457, 0.0150), (0, -1, 0), 0.0046), screw((0, -0.3457, -0.0840), (0, -1, 0), 0.0046))
# Heel tang of the butt plate wraps over the top of the stock.
g.add("body", "steel", bevel(box((0, -0.3300, 0.0288), (0.0180, 0.0270, 0.0022), (6.0, 0, 0)), 0.0007, 2))
g.add("body", "steel_grey", screw((0, -0.3240, 0.0303), (0, -0.1, 1), 0.0040))
# Sling swivels: one under the butt, one at the front of the stock.
for y, z in ((-0.262, -0.0852), (0.390, 0.0075)):
    g.add("body", "steel_grey", bevel(box((0, y, z - 0.0006), (0.0110, 0.0300, 0.0030)), 0.0008, 2))
    for d in (-0.011, 0.011):
        g.add("body", "steel_grey", screw((0, y + d, z - 0.0019), (0, 0, -1), 0.0028))
    g.add("body", "steel_grey", sweep(smooth_path([(-0.014, y, z - 0.003), (-0.015, y, z - 0.014), (-0.011, y, z - 0.019), (0.011, y, z - 0.019), (0.015, y, z - 0.014), (0.014, y, z - 0.003)], 3), round_section(0.0016, 6), up=(0, 1, 0)))
    g.add("body", "steel_grey", rod((-0.015, y, z - 0.0042), (0.015, y, z - 0.0042), 0.0019, n=10))
# Stock cross-pin and the armourer's stamp.
g.add("body", "steel_grey", *pins([(0.176, 0.0150)], 0.0214, 0.0042, 0.0006))
g.add("body", "dark", text("US  7", (-0.02165, -0.268, -0.0180), 0.0085, (-1, 0, 0), (0, -1, 0), 0.00005))

# ---------------------------------------------------------------- receiver: open on top, the bolt shows
receiver = prism([(-0.040, 0.030), (0.158, 0.030), (0.160, 0.056), (0.138, 0.0605), (0.012, 0.0605), (0.006, 0.0670), (-0.030, 0.0690), (-0.040, 0.0686)], 0.0178)
cut(receiver, box((0, 0.064, 0.063), (0.0214, 0.118, 0.028)))                                   # the open top
cut(receiver, box((0.014, 0.064, 0.060), (0.016, 0.092, 0.016)))                                # right wall lowered for the handle
cut(receiver, rod((0, -0.022, BOLT_Z), (0, 0.010, BOLT_Z), 0.0104, n=28))                       # the bolt's way through the bridge
cut(receiver, box((0, 0.104, 0.026), (0.0262, 0.080, 0.030)))                                   # magazine opening
cut(receiver, bevel(box((-0.0182, 0.094, 0.0515), (0.0030, 0.062, 0.0055)), 0.0025, 3))                # the groove on the left
g.add("body", "steel", bevel(receiver, 0.0011, 2))
# The rounded heel of the receiver.
heel = loft([cross(y, w, top, 0.030, 3.2, 32) for y, w, top in ((-0.0760, 0.0095, 0.0520), (-0.0725, 0.0140, 0.0600), (-0.0640, 0.0170, 0.0660), (-0.0500, 0.0178, 0.0688), (-0.0395, 0.0178, 0.0690))])
g.add("body", "steel", bevel(heel, 0.0006, 2, 40))
g.add("body", "dark", box((0, 0.062, 0.0385), (0.0222, 0.120, 0.006)))
# Rounded receiver ring round the barrel.
ring = lathe((0, 0.126, BORE), (0, 0.172, BORE), [(0, 0.0172), (0.030, 0.0172), (0.032, 0.0150), (0.046, 0.0150)], 32)
g.add("body", "steel", bevel(ring, 0.0008, 2))
# Stripper clip guide across the top, in front of the rear bridge.
guide = prism([(0.008, 0.0600), (0.022, 0.0600), (0.020, 0.0668), (0.010, 0.0668)], 0.0174)
cut(guide, box((0, 0.015, 0.0640), (0.0188, 0.03, 0.016)))
g.add("body", "steel_grey", bevel(guide, 0.0006, 2))
# Scope mount lug, pins and the left-side markings.
g.add("body", "steel_grey", screw((-0.0178, -0.004, 0.0520), (-1, 0, 0), 0.0052, 0.0016, "hex"))
g.add("body", "steel_grey", screw((-0.0178, 0.146, 0.0495), (-1, 0, 0), 0.0034, 0.0008, "plain"), screw((-0.0178, -0.058, 0.0500), (-1, 0, 0), 0.0030, 0.0008, "plain"), screw((0.0178, -0.058, 0.0500), (1, 0, 0), 0.0030, 0.0008, "plain"))
g.add("body", "white_paint", text("KA 7.62 M14", (-0.01785, -0.029, 0.0560), 0.0046, (-1, 0, 0), (0, -1, 0), 0.00005))
g.add("body", "white_paint", text("318207", (0, -0.0480, 0.06935), 0.0044, (0, -0.02, 1), (1, 0, 0), 0.00005))
# Selector lock plug on the right, and the connector running down to the trigger.
g.add("body", "steel_grey", knob((0.0170, 0.016, 0.0415), (0.0235, 0.016, 0.0415), 0.0068, 14))
g.add("body", "steel_grey", screw((0.0233, 0.016, 0.0415), (1, 0, 0), 0.0036, 0.0008))
g.add("body", "steel_grey", bevel(box((0.0208, 0.032, 0.0395), (0.0022, 0.034, 0.0050), (-6, 0, 0)), 0.0007, 1))

# ---------------------------------------------------------------- rear sight: a peep between two guards, two click knobs
for s in (-1, 1):
    ear = prism([(-0.066, 0.060), (-0.020, 0.060), (-0.022, 0.0760), (-0.028, 0.0815), (-0.040, 0.0830), (-0.052, 0.0785), (-0.064, 0.0680)], 0.0022, s * 0.0142)
    g.add("body", "steel", bevel(ear, 0.0011, 2))
    # The knob sits outboard of its guard: elevation on the left, windage on the right.
    g.add("body", "steel", knob((s * 0.0158, -0.042, 0.0682), (s * 0.0245, -0.042, 0.0682), 0.0095, 18, 0.0008))
    g.add("body", "steel_grey", screw((s * 0.0243, -0.042, 0.0682), (s, 0, 0), 0.0050, 0.0008))
    for a in range(5):
        t = math.radians(20 + a * 35)
        g.add("body", "white_paint", box((s * 0.02455, -0.042 + 0.0077 * math.cos(t), 0.0682 + 0.0077 * math.sin(t)), (0.0001, 0.0005, 0.0016), (math.degrees(t) - 90, 0, 0)))
base = prism([(-0.052, 0.060), (-0.024, 0.060), (-0.026, 0.0745), (-0.050, 0.0745)], 0.0118)
g.add("body", "steel_grey", bevel(base, 0.0009, 2))
g.add("body", "steel", *peep(REAR, SIGHT, 0.0039, 0.0080, 0.0034, 0.0725))
for i in range(4):
    g.add("body", "white_paint", box((0, REAR - 0.00175, 0.0756 + i * 0.0012), (0.0042 if i % 2 == 0 else 0.0026, 0.0001, 0.00035)))

# ---------------------------------------------------------------- barrel, op rod guide, gas system
barrel = lathe((0, 0.150, BORE), (0, 0.660, BORE), [(0, 0.0128), (0.070, 0.0128), (0.085, 0.0104), (0.260, 0.0096), (0.290, 0.0088), (0.510, 0.0088)], 28)
g.add("body", "steel", barrel)
# Gas cylinder under the barrel, held by two bands, with its hex plug.
g.add("body", "steel", bevel(rod((0, 0.430, BORE - 0.0205), (0, 0.522, BORE - 0.0205), 0.0112, n=24), 0.0008, 2))
g.add("body", "steel_grey", bevel(rod((0, 0.522, BORE - 0.0205), (0, 0.534, BORE - 0.0205), 0.0086, n=6), 0.0009, 2))
g.add("body", "dark", rod((0, 0.533, BORE - 0.0205), (0, 0.5345, BORE - 0.0205), 0.0035, n=6))
for y0, y1 in ((0.430, 0.446), (0.506, 0.518)):
    g.add("body", "steel", band(y0, y1, 0.0140, BORE + 0.0125, BORE - 0.0345, 2.4))
g.add("body", "steel_grey", screw((-0.0138, 0.512, BORE - 0.012), (-1, 0, 0), 0.0030, 0.001, "hex"))
# Bayonet lug under the flash hider and on the gas lock.
g.add("body", "steel", bevel(prism([(0.496, BORE - 0.0340), (0.522, BORE - 0.0340), (0.519, BORE - 0.0400), (0.500, BORE - 0.0400)], 0.0042), 0.0012, 2))
# Stock ferrule and the front band.
g.add("body", "steel", band(0.4130, 0.4300, 0.0198, BORE + 0.0125, 0.0076, 2.8))
g.add("body", "steel_grey", screw((-0.0197, 0.4215, 0.026), (-1, 0, 0), 0.0032, 0.001), screw((0.0197, 0.4215, 0.026), (1, 0, 0), 0.0032, 0.001))

# Glass-fibre handguard over the barrel, with a rib along each side.
def guard(y, w, top):
    return cross(y, w, top, 0.0405, 2.5, 36)
upper = loft([guard(0.1730, 0.0165, 0.0650), guard(0.1780, 0.0184, 0.0672), guard(0.2400, 0.0188, 0.0676), guard(0.3600, 0.0178, 0.0660), guard(0.4080, 0.0166, 0.0640), guard(0.4130, 0.0150, 0.0622)])
cut(upper, rod((0, 0.14, BORE), (0, 0.45, BORE), 0.0110, n=24))
for s in (-1, 1):
    cut(upper, bevel(box((s * 0.0190, 0.290, 0.0555), (0.0036, 0.190, 0.0052)), 0.0022, 3))
g.add("body", "bakelite", bevel(upper, 0.0008, 1, 40))
g.add("body", "steel", band(0.1690, 0.1765, 0.0188, 0.0678, 0.0405, 2.5))
for y in (0.214, 0.372):
    g.add("body", "steel_grey", *pins([(y, 0.0475)], 0.0183, 0.0024, 0.0006))

# Winged front sight: a tall blade on the hider's collar between two spread guards.
g.add("body", "steel", bevel(lathe((0, 0.636, BORE), (0, 0.670, BORE), [(0, 0.0112), (0.002, 0.0134), (0.016, 0.0134), (0.018, 0.0118), (0.034, 0.0118)], 28), 0.0006, 1))
g.add("body", "steel", knob((0, 0.6385, BORE), (0, 0.6520, BORE), 0.0142, 14, 0.0010))
g.add("body", "steel", bevel(box((0, FRONT, 0.0622), (0.0200, 0.0170, 0.0100)), 0.0014, 2))
g.add("body", "steel_grey", bevel(prism([(FRONT - 0.0050, 0.066), (FRONT + 0.0060, 0.066), (FRONT + 0.0018, SIGHT), (FRONT - 0.0012, SIGHT)], 0.0018), 0.0003, 1))
for s in (-1, 1):
    wing = smooth_path([(s * 0.0082, FRONT, 0.0630), (s * 0.0090, FRONT, 0.0750), (s * 0.0108, FRONT, 0.0850), (s * 0.0142, FRONT, 0.0930)], 6)
    g.add("body", "steel", bevel(sweep(wing, flat_section(0.0120, 0.0024), up=(0, 1, 0)), 0.0007, 1))
g.add("body", "steel_grey", screw((0.0098, FRONT, 0.0622), (1, 0, 0), 0.0030, 0.001, "hex"))

# Flash hider: five long prongs open between, closed by a ring at the end.
hider = lathe((0, 0.668, BORE), (0, MUZZLE, BORE), [(0, 0.0108), (0.008, 0.0108), (0.010, 0.0116), (0.097, 0.0112), (0.099, 0.0124), (0.105, 0.0124), (0.105, 0.0068), (0.020, 0.0062)], 40)
for i in range(5):
    slot = bevel(box((0, 0.7185, BORE + 0.0100), (0.0042, 0.0640, 0.0120)), 0.0020, 3)
    cut(hider, turn(slot, 72 * i + 36, "Y", (0, 0, BORE)))
g.add("body", "steel", bevel(hider, 0.0005, 1))
g.add("body", "dark", rod((0, 0.664, BORE), (0, 0.700, BORE), 0.0058, n=20))
g.add("body", "steel", bevel(prism([(0.668, BORE - 0.0100), (0.694, BORE - 0.0100), (0.688, BORE - 0.0185), (0.672, BORE - 0.0185)], 0.0040), 0.0012, 2))

# ---------------------------------------------------------------- trigger group: guard, safety tab, magazine latch
floor = prism([(-0.052, -0.0040), (0.058, -0.0040), (0.058, -0.0105), (-0.046, -0.0105)], 0.0130)
cut(floor, box((0, 0.006, -0.008), (0.0085, 0.046, 0.02)))
g.add("body", "steel", bevel(floor, 0.0008, 2))
bow = sweep([(0, y, z) for y, z in smooth_path([(-0.0340, -0.0080), (-0.0330, -0.0250), (-0.0240, -0.0345), (0.0000, -0.0375), (0.0300, -0.0360), (0.0450, -0.0270), (0.0500, -0.0080)], 6)], flat_section(0.0120, 0.0028))
g.add("body", "steel", bevel(bow, 0.0007, 2))
safety = prism([(0.0240, -0.008), (0.0300, -0.008), (0.0330, -0.0250), (0.0360, -0.0330), (0.0320, -0.0345), (0.0270, -0.0250)], 0.0022)
g.add("body", "steel_grey", bevel(safety, 0.0007, 2))
latch = prism([(0.0505, -0.008), (0.0600, -0.008), (0.0640, -0.0270), (0.0590, -0.0345), (0.0540, -0.0330), (0.0565, -0.0240), (0.0520, -0.0140)], 0.0090)
g.add("body", "steel_grey", serrations(bevel(latch, 0.0010, 2), 0.0645, -0.029, 0.009, 1, height=0.009))
g.add("body", "steel_grey", *pins([(0.052, -0.0072), (-0.040, -0.0070)], 0.0128, 0.0024, 0.0006))
g.add("trigger", "steel_grey", trigger(top=0.004, bottom=-0.024, half=0.0030))

# ---------------------------------------------------------------- bolt, operating rod and its handle
g.add("bolt", "bright", bevel(rod((0, 0.012, BOLT_Z), (0, 0.108, BOLT_Z), 0.0094, n=28), 0.0012, 2))
g.add("bolt", "steel_grey", bevel(rod((0, 0.108, BOLT_Z), (0, 0.122, BOLT_Z), 0.0078, n=24), 0.0008, 2))
g.add("bolt", "steel_grey", bevel(box((-0.0018, 0.056, BOLT_Z + 0.0086), (0.0060, 0.058, 0.0032)), 0.0009, 2))
g.add("bolt", "steel_grey", bevel(box((0.0, 0.092, BOLT_Z + 0.0088), (0.0100, 0.012, 0.0030)), 0.0009, 2))
for y in (0.030, 0.040):
    g.add("bolt", "dark", box((-0.0018, y, BOLT_Z + 0.0103), (0.0062, 0.0014, 0.0004)))
# Roller on the right lug, running in the hump of the operating rod.
g.add("bolt", "steel_grey", bevel(rod((0.006, 0.090, BOLT_Z + 0.004), (0.0190, 0.090, BOLT_Z + 0.004), 0.0048, n=18), 0.0007, 1))
hump = prism([(0.055, 0.0455), (0.128, 0.0455), (0.150, 0.0430), (0.150, 0.0500), (0.112, 0.0520), (0.102, 0.0610), (0.078, 0.0610), (0.064, 0.0540), (0.055, 0.0530)], 0.0036, 0.0208)
g.add("bolt", "bright", bevel(hump, 0.0010, 2))
g.add("bolt", "steel", bevel(rod((0.0205, 0.140, 0.0462), (0.0205, 0.171, 0.0448), 0.0042, n=14), 0.0006, 1))
# The handle: a flat grooved hook standing out to the right.
paw = loft([oval((x, y, z), 0.0001 + ry, rz, n=16, power=3.0) for x, y, z, ry, rz in ((0.022, 0.064, 0.0505, 0.0075, 0.0042), (0.029, 0.063, 0.0510, 0.0070, 0.0040), (0.0345, 0.061, 0.0530, 0.0085, 0.0052), (0.0385, 0.060, 0.0545, 0.0075, 0.0046))])
for y in (0.0565, 0.060, 0.0635):
    cut(paw, box((0.0368, y, 0.0592), (0.0120, 0.0012, 0.0022)))
g.add("bolt", "bright", bevel(paw, 0.0006, 1))
# The operating rod's long run forward under the handguard.
g.add("body", "steel", rod((0.0200, 0.168, 0.0440), (0.0150, 0.430, 0.0310), 0.0040, n=12))

# ---------------------------------------------------------------- magazine: straight 20-round box, pressed ribs
mag, foot = magazine(0.104, 0.030, 0.150, depth=0.0395, half=0.0133, ribs=((-0.70, -0.42), (-0.14, 0.14), (0.42, 0.70)), base=0.0060, flare=0.0010)
for s in (-1, 1):
    # The waist pressed across the lower half.
    cut(mag, bevel(box((s * 0.0136, 0.104, -0.078), (0.0016, 0.062, 0.0050)), 0.0007, 2))
g.add("magazine", "steel", mag)
g.add("magazine", "steel_grey", foot)
g.add("magazine", "steel_grey", bevel(box((0, 0.1445, 0.014), (0.0095, 0.0045, 0.010)), 0.001, 2), bevel(box((0, 0.0635, 0.012), (0.0085, 0.0040, 0.008)), 0.001, 2))
g.add("magazine", "steel_grey", bevel(box((0, 0.1442, -0.052), (0.0050, 0.0022, 0.125)), 0.0008, 1))
for s in (-1, 1):
    g.add("magazine", "steel_grey", bevel(box((s * 0.0094, 0.094, 0.0330), (0.0042, 0.050, 0.0060), (0, s * -24, 0)), 0.0008, 2))
cartridge(g, "magazine", (0.0012, 0.070, 0.0355), "7.62x51")
cartridge(g, "round", (0.0, 0.0, 0.0), "7.62x51")

for name, at in {"sight_rear": (0, REAR, SIGHT), "sight_front": (0, FRONT, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.014, 0.060, 0.064), "handle": (0.038, 0.060, 0.054),
                 "grip": (0, -0.096, -0.012), "guard": (0, 0.262, 0.000), "load_point": (0, 0.106, -0.075), "trigger_pivot": (0, 0.002, 0.006)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_RIGHT", handle_pull=(0, -0.086, 0), load_rock=18,
    bolt_travel=0.086, locks_open=True, eye_relief=0.19, grip_lean=62, guard_half=0.022)
