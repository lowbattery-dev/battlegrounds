"""M1 Garand: one-piece walnut stock, long receiver with a two-knob peep sight, gas cylinder under the muzzle. 1.10 m long.

Real sizes used: overall 1.103 m (butt at y -0.330, muzzle 0.773), barrel 0.610 m, sight radius 0.718 m, sights 42 mm
above the bore, butt 127 mm deep, stock 47 mm wide at the action, stock ends at the lower band 0.75 m from the butt,
en-bloc clip of eight .30-06 rounds (85 mm long) loaded from the top. Trigger to butt 0.330 m.
"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _war import *

g = Gun("m1garand")
BORE = 0.045
SIGHT = 0.087
REAR, FRONT = -0.006, 0.712          # rear aperture and front blade
MUZZLE = 0.773
BOLT_Z = BORE + 0.006
GAS_Z = BORE - 0.0195                # the gas cylinder and the operating rod under the barrel

# ---------------------------------------------------------------- walnut stock, one piece to the lower band
stock = stock_loft([(-0.3262, 0.0206, 0.0250, -0.1010, 2.6), (-0.2950, 0.0219, 0.0282, -0.0950, 2.5), (-0.2350, 0.0213, 0.0315, -0.0825, 2.4),
    (-0.1800, 0.0195, 0.0335, -0.0690, 2.4), (-0.1500, 0.0173, 0.0325, -0.0605, 2.3), (-0.1270, 0.0160, 0.0292, -0.0590, 2.3),
    (-0.1090, 0.0160, 0.0282, -0.0545, 2.3), (-0.0950, 0.0165, 0.0305, -0.0420, 2.3), (-0.0800, 0.0176, 0.0350, -0.0265, 2.4), (-0.0660, 0.0194, 0.0405, -0.0165, 2.6),
    (-0.0450, 0.0216, 0.0445, -0.0105, 3.0), (-0.0150, 0.0231, 0.0450, -0.0090, 3.2), (0.0600, 0.0236, 0.0455, -0.0135, 3.4),
    (0.1400, 0.0234, 0.0455, -0.0125, 3.3), (0.1850, 0.0224, 0.0450, -0.0065, 3.0), (0.2700, 0.0214, 0.0440, 0.0010, 2.9),
    (0.3600, 0.0203, 0.0430, 0.0055, 2.8), (0.4300, 0.0188, 0.0420, 0.0100, 2.8)])
# The channel the receiver beds into, the clip well, the operating rod's slot and the milled finger grooves.
cut(stock, box((0, 0.064, 0.054), (0.0350, 0.2300, 0.030)), box((0, 0.098, 0.022), (0.0250, 0.100, 0.060)))
cut(stock, box((0.0222, 0.150, 0.0470), (0.0090, 0.130, 0.016)))
for s in (-1, 1):
    cut(stock, sweep([(s * 0.0226, y, z) for y, z in ((0.214, 0.0215), (0.226, 0.0215), (0.310, 0.0235), (0.382, 0.0250), (0.394, 0.0250))],
                     [(0.0019, -0.0040), (-0.0019, -0.0028), (-0.0019, 0.0028), (0.0019, 0.0040)]))
g.add("body", "wood", bevel(stock, 0.0009, 1, 40))
g.add("body", "dark", box((0, 0.098, -0.006), (0.0246, 0.098, 0.004)))
butt_plate(g, -0.3262, 0.0212, 0.0258, -0.1018)
g.add("body", "steel", bevel(box((0, -0.3160, 0.0268), (0.0180, 0.0240, 0.0022), (6.0, 0, 0)), 0.0007, 2))
g.add("body", "steel_grey", screw((0, -0.3100, 0.0285), (0, -0.1, 1), 0.0040))
swivel(g, -0.250, -0.0854)
g.add("body", "dark", text("SA  GHS", (-0.02115, -0.262, -0.0180), 0.0080, (-1, 0, 0), (0, -1, 0), 0.00005))
both_pins(g, 0.184, 0.0150, 0.0219, 0.0040, 0.0006)

# ---------------------------------------------------------------- receiver: open on top, clip well inside
receiver = prism([(-0.044, 0.030), (0.160, 0.030), (0.163, 0.056), (0.146, 0.0615), (0.024, 0.0615), (0.016, 0.0660), (-0.036, 0.0670), (-0.044, 0.0650)], 0.0180)
cut(receiver, box((0, 0.0905, 0.060), (0.0232, 0.121, 0.050)))                                   # open top, where the clip goes in
cut(receiver, box((0.015, 0.0905, 0.062), (0.016, 0.113, 0.018)))                                # right wall lowered for the handle
cut(receiver, rod((0, -0.022, BOLT_Z), (0, 0.040, BOLT_Z), 0.0102, n=28))                        # the bolt's way through the bridge
cut(receiver, box((0, 0.097, 0.026), (0.0240, 0.096, 0.030)))
cut(receiver, bevel(box((-0.0184, 0.100, 0.0510), (0.0030, 0.072, 0.0055)), 0.0025, 3))          # the groove down the left
g.add("body", "steel", bevel(receiver, 0.0011, 2))
heel = loft([cross(y, w, top, 0.030, 3.2) for y, w, top in ((-0.0600, 0.0095, 0.0470), (-0.0580, 0.0135, 0.0535), (-0.0530, 0.0166, 0.0600), (-0.0436, 0.0180, 0.0652))])
g.add("body", "steel", bevel(heel, 0.0006, 2, 40))
# Barrel ring at the front of the receiver.
ring = lathe((0, 0.150, BORE), (0, 0.180, BORE), [(0, 0.0170), (0.020, 0.0170), (0.022, 0.0150), (0.030, 0.0150)], 32)
g.add("body", "steel", bevel(ring, 0.0008, 2))
# Clip latch on the left, pins, and our own markings.
latch = prism([(0.050, 0.040), (0.088, 0.040), (0.092, 0.0465), (0.084, 0.052), (0.054, 0.052)], 0.0018, -0.0196)
g.add("body", "steel_grey", bevel(latch, 0.0007, 1))
for i in range(4):
    g.add("body", "dark", box((-0.02145, 0.058 + i * 0.0036, 0.0462), (0.0002, 0.0012, 0.0080)))
g.add("body", "steel_grey", screw((-0.0196, 0.052, 0.046), (-1, 0, 0), 0.0028, 0.0010, "plain"))
g.add("body", "steel_grey", screw((-0.0180, 0.150, 0.0470), (-1, 0, 0), 0.0032, 0.0008, "plain"), screw((-0.0180, -0.036, 0.0420), (-1, 0, 0), 0.0030, 0.0008, "plain"))
g.add("body", "white_paint", text("KA .30 M1", (0, -0.0300, 0.06725), 0.0046, (0, 0, 1), (1, 0, 0), 0.00005))
g.add("body", "white_paint", text("2 417 306", (0, -0.0385, 0.06725), 0.0042, (0, 0, 1), (1, 0, 0), 0.00005))

# ---------------------------------------------------------------- rear sight: aperture between tall guards, two knobs
for s in (-1, 1):
    ear = prism([(-0.040, 0.058), (0.016, 0.058), (0.014, 0.0745), (0.006, 0.0815), (-0.010, 0.0835), (-0.024, 0.0800), (-0.038, 0.0690)], 0.0024, s * 0.0144)
    g.add("body", "steel", bevel(ear, 0.0012, 2))
    g.add("body", "steel", knob((s * 0.0162, -0.006, 0.0690), (s * 0.0262, -0.006, 0.0690), 0.0112, 22, 0.0009))
    g.add("body", "steel_grey", screw((s * 0.0260, -0.006, 0.0690), (s, 0, 0), 0.0058, 0.0010))
    for a in range(7):
        t = math.radians(15 + a * 25)
        g.add("body", "white_paint", box((s * 0.02625, -0.006 + 0.0090 * math.cos(t), 0.0690 + 0.0090 * math.sin(t)), (0.0001, 0.0005, 0.0017), (math.degrees(t) - 90, 0, 0)))
base = prism([(-0.022, 0.058), (0.010, 0.058), (0.008, 0.0730), (-0.020, 0.0730)], 0.0118)
g.add("body", "steel_grey", bevel(base, 0.0009, 2))
g.add("body", "steel", *peep(REAR, SIGHT, 0.0039, 0.0078, 0.0034, 0.0715))
for i in range(4):
    g.add("body", "white_paint", box((0, REAR - 0.00175, 0.0745 + i * 0.0012), (0.0042 if i % 2 == 0 else 0.0026, 0.0001, 0.00035)))

# ---------------------------------------------------------------- barrel and the wooden handguards
barrel = lathe((0, 0.150, BORE), (0, MUZZLE, BORE), [(0, 0.0128), (0.085, 0.0128), (0.100, 0.0110), (0.280, 0.0100), (0.320, 0.0090), (0.616, 0.0084), (0.6225, 0.0078), (0.6225, 0.0042), (0.590, 0.0042)], 28)
g.add("body", "steel", barrel)
g.add("body", "dark", rod((0, 0.740, BORE), (0, 0.7718, BORE), 0.0040, n=16))
rear_guard = loft([cross(y, w, top, 0.0420, 2.4, 36) for y, w, top in ((0.1780, 0.0170, 0.0650), (0.1840, 0.0188, 0.0676), (0.2600, 0.0190, 0.0680), (0.3600, 0.0180, 0.0664), (0.4200, 0.0170, 0.0648), (0.4300, 0.0160, 0.0635))])
cut(rear_guard, rod((0, 0.14, BORE), (0, 0.46, BORE), 0.0106, n=24))
g.add("body", "wood", bevel(rear_guard, 0.0008, 2, 40))
front_guard = loft([cross(y, w, top, 0.0300, 2.4, 36) for y, w, top in ((0.4460, 0.0165, 0.0640), (0.4520, 0.0172, 0.0648), (0.5200, 0.0160, 0.0628), (0.5900, 0.0140, 0.0600))])
cut(front_guard, rod((0, 0.43, BORE), (0, 0.62, BORE), 0.0092, n=24), box((0, 0.52, 0.030), (0.020, 0.20, 0.014)))
g.add("body", "wood", bevel(front_guard, 0.0008, 2, 40))
# Ferrule, the lower band with its swivel, and the front handguard's ring.
g.add("body", "steel", band(0.1745, 0.1825, 0.0192, 0.0684, 0.0420, 2.4))
lower_band = band(0.4280, 0.4480, 0.0196, 0.0662, 0.0070, 2.7, 0.0010)
g.add("body", "steel", lower_band)
g.add("body", "steel_grey", screw((-0.0195, 0.438, 0.022), (-1, 0, 0), 0.0032, 0.001), screw((0.0195, 0.438, 0.022), (1, 0, 0), 0.0032, 0.001, "plain"))
swivel(g, 0.438, 0.0072, plate=False)
g.add("body", "steel", band(0.5890, 0.6020, 0.0150, 0.0610, 0.0330, 2.4))

# Operating rod: along the right of the action, then in its tube under the barrel to the gas cylinder.
g.add("body", "steel", sweep(smooth_path([(0.0205, 0.170, 0.0440), (0.0170, 0.230, 0.0405), (0.0090, 0.330, 0.0330), (0.0, 0.420, GAS_Z)], 4), round_section(0.0046, 10)))
g.add("body", "steel", rod((0, 0.420, GAS_Z), (0, 0.625, GAS_Z), 0.0070, n=20))
g.add("body", "steel_grey", rod((0, 0.596, GAS_Z), (0, 0.626, GAS_Z), 0.0050, n=16))

# ---------------------------------------------------------------- gas cylinder, its rings, lock plug and swivel
g.add("body", "steel", bevel(rod((0, 0.620, GAS_Z - 0.0015), (0, 0.744, GAS_Z - 0.0015), 0.0108, n=28), 0.0008, 2))
for y0, y1 in ((0.622, 0.640), (0.692, 0.730)):
    g.add("body", "steel", band(y0, y1, 0.0126, BORE + 0.0124, GAS_Z - 0.0122, 2.3, 0.0009))
g.add("body", "steel_grey", bevel(rod((0, 0.744, GAS_Z - 0.0015), (0, 0.756, GAS_Z - 0.0015), 0.0112, n=28), 0.0010, 2))
plug = rod((0, 0.755, GAS_Z - 0.0015), (0, 0.767, GAS_Z - 0.0015), 0.0078, n=20)
cut(plug, box((0, 0.767, GAS_Z - 0.0015), (0.020, 0.0045, 0.0028)))
g.add("body", "steel_grey", bevel(plug, 0.0006, 1))
g.add("body", "steel", bevel(prism([(0.724, GAS_Z - 0.0120), (0.748, GAS_Z - 0.0120), (0.745, GAS_Z - 0.0190), (0.728, GAS_Z - 0.0190)], 0.0042), 0.0011, 2))
swivel(g, 0.674, GAS_Z - 0.0090, 0.010, 0.017, plate=False)
g.add("body", "steel_grey", bevel(box((0, 0.674, GAS_Z - 0.0115), (0.0150, 0.0100, 0.0040)), 0.0009, 1))

# Winged front sight on the forward ring of the gas cylinder.
g.add("body", "steel", bevel(box((0, FRONT, BORE + 0.0158), (0.0196, 0.0170, 0.0090)), 0.0014, 2))
g.add("body", "steel_grey", bevel(prism([(FRONT - 0.0050, BORE + 0.018), (FRONT + 0.0060, BORE + 0.018), (FRONT + 0.0016, SIGHT), (FRONT - 0.0012, SIGHT)], 0.0017), 0.0003, 1))
for s in (-1, 1):
    wing = smooth_path([(s * 0.0080, FRONT, BORE + 0.0170), (s * 0.0087, FRONT, 0.0750), (s * 0.0105, FRONT, 0.0850), (s * 0.0140, FRONT, 0.0930)], 6)
    g.add("body", "steel", bevel(sweep(wing, flat_section(0.0120, 0.0024), up=(0, 1, 0)), 0.0007, 1))
g.add("body", "steel_grey", screw((0.0097, FRONT, BORE + 0.0158), (1, 0, 0), 0.0030, 0.001, "hex"))

# ---------------------------------------------------------------- trigger group: guard, safety tab, latch loop
floor = prism([(-0.058, -0.0060), (0.128, -0.0095), (0.122, -0.0148), (-0.050, -0.0135)], 0.0128)
cut(floor, box((0, 0.006, -0.012), (0.0085, 0.046, 0.025)))
g.add("body", "steel", bevel(floor, 0.0008, 2))
bow = sweep([(0, y, z) for y, z in smooth_path([(-0.0330, -0.0125), (-0.0335, -0.0270), (-0.0250, -0.0368), (0.0000, -0.0400), (0.0300, -0.0385), (0.0450, -0.0290), (0.0505, -0.0125)], 6)], flat_section(0.0120, 0.0028))
g.add("body", "steel", bevel(bow, 0.0007, 2))
# The open loop behind the bow that latches the trigger group.
loop = sweep([(0, y, z) for y, z in smooth_path([(-0.0335, -0.0270), (-0.0450, -0.0290), (-0.0520, -0.0230), (-0.0490, -0.0130)], 5)], flat_section(0.0080, 0.0028))
g.add("body", "steel", bevel(loop, 0.0007, 1))
safety = prism([(0.0250, -0.012), (0.0305, -0.012), (0.0335, -0.0270), (0.0365, -0.0350), (0.0325, -0.0365), (0.0275, -0.0270)], 0.0022)
g.add("body", "steel_grey", bevel(safety, 0.0007, 2))
both_pins(g, 0.056, -0.0135, 0.0126)
both_pins(g, -0.042, -0.0115, 0.0126)
g.add("body", "steel_grey", screw((0, 0.106, -0.0143), (0, 0, -1), 0.0040, 0.0008), screw((0, -0.012, -0.0151), (0, 0, -1), 0.0036, 0.0008))
g.add("trigger", "steel_grey", trigger(top=0.002, bottom=-0.026, half=0.0030))

# ---------------------------------------------------------------- bolt and operating rod handle
g.add("bolt", "bright", bevel(rod((0, 0.038, BOLT_Z), (0, 0.136, BOLT_Z), 0.0093, n=28), 0.0012, 2))
g.add("bolt", "steel_grey", bevel(rod((0, 0.136, BOLT_Z), (0, 0.149, BOLT_Z), 0.0078, n=24), 0.0008, 2))
g.add("bolt", "steel_grey", bevel(box((-0.0018, 0.084, BOLT_Z + 0.0086), (0.0060, 0.060, 0.0032)), 0.0009, 2))
g.add("bolt", "steel_grey", bevel(box((0.0, 0.122, BOLT_Z + 0.0088), (0.0100, 0.012, 0.0030)), 0.0009, 2))
for y in (0.058, 0.068):
    g.add("bolt", "dark", box((-0.0018, y, BOLT_Z + 0.0103), (0.0062, 0.0014, 0.0004)))
g.add("bolt", "steel_grey", bevel(rod((0.006, 0.120, BOLT_Z + 0.004), (0.0190, 0.120, BOLT_Z + 0.004), 0.0048, n=18), 0.0007, 1))
hump = prism([(0.085, 0.0440), (0.160, 0.0440), (0.172, 0.0420), (0.172, 0.0490), (0.142, 0.0510), (0.132, 0.0605), (0.108, 0.0605), (0.094, 0.0535), (0.085, 0.0520)], 0.0036, 0.0208)
g.add("bolt", "bright", bevel(hump, 0.0010, 2))
# The handle: a flat hooked paddle with a grooved face, standing out to the right.
paw = loft([oval((x, y, z), 0.0001 + ry, rz, n=16, power=3.0) for x, y, z, ry, rz in ((0.022, 0.096, 0.0495, 0.0080, 0.0044), (0.029, 0.095, 0.0500, 0.0072, 0.0040), (0.0345, 0.093, 0.0522, 0.0088, 0.0054), (0.0392, 0.092, 0.0540, 0.0078, 0.0048))])
for y in (0.0885, 0.092, 0.0955):
    cut(paw, box((0.0372, y, 0.0589), (0.0120, 0.0012, 0.0022)))
g.add("bolt", "bright", bevel(paw, 0.0006, 1))


# ---------------------------------------------------------------- the en-bloc clip with its eight rounds
def clip():
    for side, drop in ((-1, 0.0), (1, 0.0052)):
        for level in range(4):
            cartridge(g, "magazine", (side * 0.0047, 0.0600, 0.0430 - drop - level * 0.0103), ".30-06")
    back = box((0, 0.0588, 0.0240), (0.0234, 0.0016, 0.0420))
    cut(back, bevel(box((0, 0.059, 0.026), (0.010, 0.02, 0.022)), 0.004, 2))
    g.add("magazine", "steel_grey", bevel(back, 0.0004, 1))
    for s in (-1, 1):
        wall = prism([(0.0590, 0.0040), (0.1080, 0.0040), (0.1080, 0.0180), (0.0900, 0.0240), (0.1080, 0.0300), (0.1080, 0.0440), (0.0590, 0.0440)], 0.0006, s * 0.0110)
        cut(wall, bevel(box((s * 0.011, 0.074, 0.024), (0.01, 0.016, 0.020)), 0.004, 2))
        g.add("magazine", "steel_grey", wall)
        g.add("magazine", "steel_grey", bevel(box((s * 0.0090, 0.083, 0.0040), (0.0046, 0.048, 0.0014)), 0.0005, 1))


clip()
cartridge(g, "round", (0.0, 0.0, 0.0), ".30-06")

for name, at in {"sight_rear": (0, REAR, SIGHT), "sight_front": (0, FRONT, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.014, 0.085, 0.064), "handle": (0.038, 0.092, 0.053),
                 "grip": (0, -0.094, -0.012), "guard": (0, 0.292, -0.001), "load_point": (0, 0.092, 0.050), "trigger_pivot": (0, 0.002, 0.004)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="NONE", handle_pull=(0, -0.090, 0), load_way=(0, 0, 1),
    bolt_travel=0.090, locks_open=True, eye_relief=0.235, grip_lean=62, guard_half=0.022)
