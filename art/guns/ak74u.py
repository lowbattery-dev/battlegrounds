"""AKS-74U: the cut-down AK-74. Stamped receiver, hinged top cover, triangular folding stock, bakelite magazine. 0.73 m."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from parts import *

# Real measurements: 735 mm with the stock out, 206.5 mm barrel, sight radius 235 mm, receiver 31 mm wide,
# 30-round 5.45 magazine 62 mm front to back, muzzle booster 33 mm across.
g = Gun("ak74u")
BORE = 0.052
TUBE = 0.0832        # axis of the gas tube
SIGHT = 0.1045
BUTT = -0.345
MUZZLE = 0.390       # BUTT + 0.735
REAR_Y = 0.062
FRONT_Y = 0.298


def wire(points, r, n=10, steps=6, up=(1, 0, 0)):
    return sweep(smooth_path(points, steps), round_section(r, n), up=up)


# ---------------------------------------------------------------- receiver: a folded sheet with rivets
shell = prism([(-0.104, 0.020), (-0.098, 0.014), (0.152, 0.014), (0.160, 0.021), (0.160, 0.060), (-0.104, 0.060)], 0.0156)
well = box((0, 0.093, 0.012), (0.0252, 0.074, 0.03))
port = box((0.0156, 0.052, 0.063), (0.012, 0.115, 0.020))
# The dimple over the magazine on each side, which holds it steady.
dimples = [bevel(box((s * 0.0165, 0.094, 0.0315), (0.0030, 0.046, 0.0095)), 0.0038, 3) for s in (-1, 1)]
cut(shell, well, port, *dimples)
bevel(shell, 0.0008, 2)
g.add("body", "steel", shell)
g.add("body", "dark", box((0, 0.050, 0.047), (0.025, 0.12, 0.018)))
# The folded top lip of the receiver, on which the cover sits.
for s in (-1, 1):
    g.add("body", "steel", bevel(box((s * 0.0152, -0.0080 if s > 0 else 0.008, 0.0592), (0.0022, 0.0050 if s > 0 else 0.212, 0.0030)), 0.0006, 2))
for y, z, r in ((-0.090, 0.026, 0.0029), (-0.090, 0.050, 0.0029), (-0.073, 0.052, 0.0026), (0.128, 0.025, 0.0029), (0.148, 0.025, 0.0029),
                (0.140, 0.047, 0.0027), (0.056, 0.0215, 0.0021), (-0.036, 0.0200, 0.0021)):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * 0.0155, y, z), (s, 0, 0), r, 0.0009, "plain"))
# Trigger and hammer axis pins, with the wire retainer along the left.
for y, z in ((0.002, 0.0235), (0.030, 0.0255)):
    for s in (-1, 1):
        g.add("body", "bright", screw((s * 0.0155, y, z), (s, 0, 0), 0.0023, 0.0011, "plain"))
        g.add("body", "dark", rod((s * 0.0166, y, z), (s * 0.0171, y, z), 0.0009, n=10))
g.add("body", "steel_grey", wire([(-0.0166, -0.020, 0.0300), (-0.0167, 0.002, 0.0262), (-0.0167, 0.020, 0.0275), (-0.0166, 0.034, 0.0245)], 0.0007, 8))

# ---------------------------------------------------------------- top cover, hinged at the front
def arch(y, w=0.0150, z0=0.0588, h=0.0275, grow=0.0):
    pts = []
    for i in range(17):
        a = math.pi * i / 16
        pts.append(((w + grow) * math.copysign(abs(math.cos(a)) ** 0.60, math.cos(a)), y, z0 + (h + grow) * abs(math.sin(a)) ** 0.68))
    return pts
cover = loft([arch(-0.101, 0.0132, h=0.0195), arch(-0.0975), arch(0.110), arch(0.1125, 0.0144, h=0.0262)])
opening = box((0.017, 0.045, 0.0665), (0.012, 0.094, 0.0115))
cut(cover, opening)
bevel(cover, 0.0005, 2)
g.add("body", "steel", cover)
# Pressed stiffening ribs: two behind, one in front of the sight.
for y in (-0.076, -0.046, 0.101):
    rib = loft([arch(y - 0.0036, grow=-0.0002), arch(y - 0.0018, grow=0.0007), arch(y + 0.0018, grow=0.0007), arch(y + 0.0036, grow=-0.0002)])
    g.add("body", "steel", rib)
# The button of the return spring guide, standing out of the back.
g.add("body", "steel_grey", bevel(box((0, -0.1028, 0.0690), (0.0080, 0.0056, 0.0090)), 0.0012, 2))
for i in range(3):
    g.add("body", "dark", box((0, -0.1058, 0.0662 + i * 0.0028), (0.0064, 0.0005, 0.0009)))
# The hinge: two knuckles on the front trunnion and the pin through them.
trunnion = prism([(0.1135, 0.058), (0.160, 0.058), (0.160, 0.0770), (0.146, 0.0815), (0.1135, 0.0815)], 0.0118)
g.add("body", "steel", bevel(trunnion, 0.0014, 2))
for s in (-1, 1):
    g.add("body", "steel", rod((s * 0.0090, 0.1145, 0.0800), (s * 0.0158, 0.1145, 0.0800), 0.0058, n=20))
    g.add("body", "steel_grey", screw((s * 0.0158, 0.1145, 0.0800), (s, 0, 0), 0.0032, 0.0010, "slot"))
g.add("body", "steel", rod((-0.0092, 0.1145, 0.0800), (0.0092, 0.1145, 0.0800), 0.0050, n=16))
g.add("body", "steel_grey", bevel(box((0, 0.142, 0.0822), (0.0130, 0.0150, 0.0030)), 0.0009, 2))

# ---------------------------------------------------------------- rear sight: an L-shaped flip leaf on the cover
base = prism([(REAR_Y - 0.020, 0.0845), (REAR_Y + 0.026, 0.0845), (REAR_Y + 0.022, 0.0915), (REAR_Y - 0.014, 0.0915)], 0.0092)
g.add("body", "steel", bevel(base, 0.0009, 2))
for s in (-1, 1):
    cheek = prism([(REAR_Y - 0.009, 0.0900), (REAR_Y + 0.009, 0.0900), (REAR_Y + 0.006, 0.0975), (REAR_Y - 0.006, 0.0975)], 0.0012, s * 0.0083)
    g.add("body", "steel", bevel(cheek, 0.0005, 2))
    g.add("body", "steel_grey", screw((s * 0.0095, REAR_Y, 0.0932), (s, 0, 0), 0.0022, 0.0008, "slot"))
blade = box((0, REAR_Y, SIGHT - 0.0064), (0.0142, 0.0030, 0.0128))
# Opened up a little compared with life, because a screen has no second eye to look round it.
cut(blade, bevel(box((0, REAR_Y, SIGHT + 0.0008), (0.0054, 0.01, 0.0092)), 0.0014, 3))
g.add("body", "steel", bevel(blade, 0.0004, 2))
# The other leaf of the L lies flat behind it, with its own notch.
flat = box((0, REAR_Y - 0.0090, 0.0928), (0.0100, 0.0125, 0.0022))
cut(flat, box((0, REAR_Y - 0.0150, 0.0928), (0.0026, 0.0050, 0.006)))
g.add("body", "steel_grey", bevel(flat, 0.0004, 2))
g.add("body", "white_paint", text("4-5", (0, REAR_Y - 0.0085, 0.0940), 0.0034, (0, 0, 1), (1, 0, 0), 0.00004))
g.add("body", "steel_grey", rod((-0.0080, REAR_Y - 0.0015, 0.0924), (0.0080, REAR_Y - 0.0015, 0.0924), 0.0016, n=12))

# ---------------------------------------------------------------- selector and markings
lever = prism([(-0.068, 0.030), (-0.056, 0.029), (-0.040, 0.038), (0.030, 0.0505), (0.062, 0.0535), (0.066, 0.0565), (0.062, 0.0590), (0.020, 0.0580), (-0.048, 0.0490), (-0.066, 0.0420)], 0.0008, 0.0168)
g.add("body", "steel", bevel(lever, 0.0004, 2))
pressed = sweep(smooth_path([(0.0177, -0.052, 0.0400), (0.0177, -0.030, 0.0445), (0.0177, 0.000, 0.0505), (0.0177, 0.040, 0.0550)], 5), flat_section(0.0012, 0.0034))
g.add("body", "steel", bevel(pressed, 0.0004, 1))
g.add("body", "steel_grey", screw((0.0176, -0.057, 0.038), (1, 0, 0), 0.0064, 0.0016, "plain"))
g.add("body", "steel", bevel(box((0.0194, 0.058, 0.0566), (0.005, 0.0055, 0.0030)), 0.0008, 2))
g.add("body", "white_paint", text("AB", (0.01565, 0.0745, 0.0495), 0.0042, (1, 0, 0), (0, 1, 0), 0.00005), text("OD", (0.01565, 0.0745, 0.0405), 0.0042, (1, 0, 0), (0, 1, 0), 0.00005))
g.add("body", "dark", text("KM 816204  1984", (-0.01565, 0.030, 0.0470), 0.0052, (-1, 0, 0), (0, -1, 0), 0.00005))

# ---------------------------------------------------------------- short wooden handguard with its steel fittings
def guard(y, w, top, bottom, power=3.2):
    return oval((0, y, (top + bottom) / 2), w, (top - bottom) / 2, n=32, power=power)
lower = loft([guard(0.166, 0.0190, 0.0600, 0.0225), guard(0.170, 0.0204, 0.0606, 0.0212), guard(0.190, 0.0222, 0.0612, 0.0158), guard(0.215, 0.0232, 0.0615, 0.0136),
              guard(0.240, 0.0224, 0.0612, 0.0150), guard(0.2585, 0.0206, 0.0606, 0.0196), guard(0.2625, 0.0196, 0.0600, 0.0210)])
grooves = [sweep([(s * 0.0228, y, 0.0390) for y in (0.186, 0.193, 0.215, 0.238, 0.244)], [(0.0014, -0.0040), (-0.0014, -0.0040), (-0.0014, 0.0040), (0.0014, 0.0040)]) for s in (-1, 1)]
cut(lower, *grooves)
g.add("body", "wood", bevel(lower, 0.0009, 3, 40))
upper = loft([oval((0, y, 0.0790), w, h, n=32, power=2.5) for y, w, h in ((0.174, 0.0146, 0.0160), (0.177, 0.0160, 0.0172), (0.200, 0.0172, 0.0186), (0.240, 0.0168, 0.0182), (0.2605, 0.0158, 0.0170), (0.2630, 0.0148, 0.0160))])
cut(upper, box((0, 0.22, 0.0535), (0.06, 0.2, 0.020)))
vents = [bevel(box((s * 0.0158, 0.218, 0.0835), (0.012, 0.046, 0.0056)), 0.0027, 4) for s in (-1, 1)]
cut(upper, *vents)
g.add("body", "wood", bevel(upper, 0.0009, 3, 40))
g.add("body", "dark", box((0, 0.218, 0.0835), (0.0206, 0.050, 0.0070)))
g.add("body", "steel_grey", rod((0, 0.165, TUBE), (0, 0.272, TUBE), 0.0086, n=20))
g.add("body", "steel", bevel(loft([guard(0.2615, 0.0212, 0.0612, 0.0188), guard(0.2735, 0.0204, 0.0608, 0.0200)]), 0.0008, 2))
for y0, y1 in ((0.1665, 0.1745), (0.2625, 0.2690)):
    g.add("body", "steel", bevel(loft([oval((0, y, 0.0790), 0.0166, 0.0178, n=32, power=2.5) for y in (y0, y1)]), 0.0006, 2))
# The lever that holds the handguard, on the right.
g.add("body", "steel_grey", screw((0.0205, 0.2675, 0.040), (1, 0, 0), 0.0035, 0.0012, "plain"))
g.add("body", "steel_grey", bevel(box((0.0222, 0.2610, 0.0372), (0.0022, 0.014, 0.0052), (-18, 0, 0)), 0.0007, 2))

# ---------------------------------------------------------------- barrel, gas block with the front sight, muzzle booster
g.add("body", "steel", lathe((0, 0.150, BORE), (0, 0.338, BORE), [(0, 0.0118), (0.016, 0.0118), (0.018, 0.0094), (0.188, 0.0090)], 28))
g.add("body", "steel", rod((0, 0.2735, BORE), (0, 0.3245, BORE), 0.0128))
g.add("body", "steel", rod((0, 0.2735, TUBE), (0, 0.2860, TUBE), 0.0108))
web = prism([(0.2740, 0.052), (0.3235, 0.052), (0.3215, 0.064), (0.3120, 0.0900), (0.2850, 0.0920), (0.2740, 0.0900)], 0.0088)
# Lightening cuts through the sides of the block.
cut(web, bevel(box((0, 0.2930, 0.0690), (0.03, 0.020, 0.0085)), 0.004, 3))
g.add("body", "steel", bevel(web, 0.0018, 3))
g.add("body", "dark", box((0, 0.2930, 0.0690), (0.0100, 0.022, 0.0095)))
for y in (0.2805, 0.3170):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * 0.0124, y, BORE), (s, 0, 0), 0.0024, 0.0008, "plain"))
tower = prism([(FRONT_Y - 0.0150, 0.0860), (FRONT_Y + 0.0130, 0.0860), (FRONT_Y + 0.0090, 0.0925), (FRONT_Y - 0.0090, 0.0925)], 0.0072)
g.add("body", "steel", bevel(tower, 0.0012, 2))
hood = ears((0, FRONT_Y, 0.1000), 0.0122, 0.0026, 0.0125, 132, 408, 30)
g.add("body", "steel", bevel(hood, 0.0005, 2))
g.add("body", "steel_grey", rod((0, FRONT_Y, 0.0880), (0, FRONT_Y, 0.0945), 0.0036, n=14), rod((0, FRONT_Y, 0.0930), (0, FRONT_Y, SIGHT), 0.0017, 0.0014, n=14))
# Spring detent under the block and the sling loop on the left.
g.add("body", "steel_grey", rod((0, 0.310, 0.0395), (0, 0.3265, 0.0395), 0.0032, n=14))
g.add("body", "steel_grey", wire([(-0.0125, 0.284, 0.048), (-0.0205, 0.284, 0.047), (-0.0222, 0.284, 0.030), (-0.0150, 0.284, 0.022), (-0.0070, 0.284, 0.042)], 0.0014, 8, 5, (0, 1, 0)))

# Booster: a knurled collar, the expansion chamber, a waist and the flaring cone.
g.add("body", "steel_grey", knob((0, 0.3240, BORE), (0, 0.3340, BORE), 0.0122, 18, 0.0007))
booster = lathe((0, 0.3335, BORE), (0, MUZZLE, BORE), [(0, 0.0112), (0.0030, 0.0150), (0.0050, 0.0160), (0.0300, 0.0160), (0.0325, 0.0150), (0.0345, 0.0128),
                (0.0385, 0.0128), (0.0405, 0.0138), (0.0555, 0.0172), (0.0565, 0.0164), (0.0565, 0.0125), (0.0340, 0.0048)], 28)
g.add("body", "steel", bevel(booster, 0.0005, 2))
g.add("body", "dark", rod((0, 0.358, BORE), (0, 0.372, BORE), 0.0062))
for a in (math.radians(90), math.radians(210), math.radians(330)):
    g.add("body", "dark", rod((math.cos(a) * 0.0130, 0.3495, BORE + math.sin(a) * 0.0130), (math.cos(a) * 0.0163, 0.3495, BORE + math.sin(a) * 0.0163), 0.0028, n=12))

# ---------------------------------------------------------------- triangular folding stock
# Hinge block on the back of the receiver, with its pin and the latch.
hinge = prism([(-0.1210, 0.0150), (-0.1035, 0.0150), (-0.1035, 0.0610), (-0.1150, 0.0610), (-0.1210, 0.0540)], 0.0150)
g.add("body", "steel", bevel(hinge, 0.0014, 2))
g.add("body", "steel", rod((-0.0165, -0.1110, 0.0125), (-0.0165, -0.1110, 0.0635), 0.0050, n=18))
g.add("body", "steel_grey", screw((-0.0165, -0.1110, 0.0635), (0, 0, 1), 0.0034, 0.0014, "slot"))
g.add("body", "steel_grey", screw((0.0150, -0.1115, 0.0300), (1, 0, 0), 0.0040, 0.0016, "plain"))
g.add("body", "dark", box((0, -0.1042, 0.0375), (0.0310, 0.0008, 0.0455)))
top = [(0, -0.118, 0.0500), (0, -0.140, 0.0500), (0, -0.230, 0.0450), (0, -0.337, 0.0380)]
low = [(0, -0.118, 0.0240), (0, -0.135, 0.0180), (0, -0.160, 0.0040), (0, -0.240, -0.0270), (0, -0.337, -0.0620)]
g.add("body", "steel", wire(top, 0.0076, 14, 3), wire(low, 0.0072, 14, 4))
# The pressed gusset where the tubes leave the hinge.
gusset = prism([(-0.118, 0.052), (-0.162, 0.047), (-0.150, 0.030), (-0.163, 0.006), (-0.134, 0.012), (-0.118, 0.022)], 0.0048)
cut(gusset, rod((-0.02, -0.136, 0.0315), (0.02, -0.136, 0.0315), 0.0085, n=24))
g.add("body", "steel", bevel(gusset, 0.0012, 2))
# Butt piece: a pressed plate with a hollow, joining the two tubes.
plate = prism(smooth_path([(-0.332, 0.049), (-0.3425, 0.046), (-0.3450, 0.020), (-0.3450, -0.040), (-0.3420, -0.070), (-0.330, -0.0735)], 5) + [(-0.322, -0.064), (-0.328, -0.020), (-0.324, 0.040)], 0.0105)
cut(plate, bevel(box((0, -0.333, -0.010), (0.03, 0.010, 0.052)), 0.0048, 3))
g.add("body", "steel", bevel(plate, 0.0016, 3))
for z in (0.030, -0.050):
    g.add("body", "steel_grey", screw((0.0105, -0.3365, z), (1, 0, 0), 0.0028, 0.0009, "plain"), screw((-0.0105, -0.3365, z), (-1, 0, 0), 0.0028, 0.0009, "plain"))
# Rear sling loop on the left of the hinge.
g.add("body", "steel_grey", wire([(-0.0150, -0.092, 0.040), (-0.0235, -0.092, 0.040), (-0.0250, -0.092, 0.026), (-0.0235, -0.092, 0.016), (-0.0150, -0.092, 0.018)], 0.0013, 8, 5, (0, 1, 0)))

# ---------------------------------------------------------------- grip and trigger
lean = math.radians(20)
def handle(t, w, d, power=2.6):
    cy, cz = -0.036 - math.sin(lean) * t, 0.013 - math.cos(lean) * t
    ring = []
    for i in range(28):
        a = math.tau * i / 28
        c, s = math.cos(a), math.sin(a)
        x = w * math.copysign(abs(c) ** (2 / power), c)
        f = d * math.copysign(abs(s) ** (2 / power), s)
        ring.append((x, cy + f * math.cos(lean), cz - f * math.sin(lean)))
    return ring
stick = loft([handle(-0.002, 0.0146, 0.0245), handle(0.010, 0.0146, 0.0228), handle(0.030, 0.0152, 0.0202), handle(0.055, 0.0158, 0.0200), handle(0.080, 0.0158, 0.0214), handle(0.096, 0.0158, 0.0232), handle(0.101, 0.0142, 0.0214)])
g.add("body", "bakelite", bevel(stick, 0.0007, 2, 45))
g.add("body", "steel_grey", screw((0, -0.0707, -0.0822), (0, -0.342, -0.940), 0.0048, 0.0012, "slot"))
strip = flat_section(0.0140, 0.0022)
bow = sweep([(0, y, z) for y, z in smooth_path([(-0.0160, 0.0150), (-0.0175, 0.0020), (-0.0190, -0.0150), (-0.0130, -0.0235), (0.0050, -0.0250), (0.0290, -0.0250), (0.0390, -0.0220), (0.0420, -0.0100), (0.0425, 0.0150)], 6)], strip)
g.add("body", "steel", bevel(bow, 0.0005, 2))
catch = prism([(0.0445, 0.016), (0.0520, 0.016), (0.0535, -0.002), (0.0520, -0.0185), (0.0465, -0.0230), (0.0440, -0.0190), (0.0475, -0.0050)], 0.0052)
g.add("body", "steel_grey", bevel(catch, 0.0009, 2))
g.add("trigger", "steel_grey", trigger())

# ---------------------------------------------------------------- bolt carrier with its handle (forward)
g.add("bolt", "bright", bevel(box((0.0113, 0.046, 0.0660), (0.0065, 0.086, 0.0125)), 0.0012, 2))
g.add("bolt", "steel_grey", bevel(box((0.0107, 0.086, 0.0660), (0.0072, 0.010, 0.0130)), 0.001, 2))
hook = smooth_path([(0.0115, 0.0800, 0.0655), (0.0185, 0.0800, 0.0657), (0.0250, 0.0785, 0.0672), (0.0305, 0.0745, 0.0700), (0.0330, 0.0700, 0.0728)], 6)
rings = []
for i, p in enumerate(hook):
    t = i / (len(hook) - 1)
    size = 0.0043 + 0.0006 * math.sin(t * math.pi) if t < 0.86 else 0.0045 * math.sqrt(max(1 - ((t - 0.86) / 0.142) ** 2, 0.0))
    along = (Vector(hook[min(i + 1, len(hook) - 1)]) - Vector(hook[max(i - 1, 0)])).normalized()
    side = Vector((0, 0, 1)).cross(along).normalized()
    high = along.cross(side)
    rings.append([tuple(Vector(p) + (side * math.cos(math.tau * k / 16) + high * math.sin(math.tau * k / 16) * 1.12) * size) for k in range(16)])
g.add("bolt", "bright", loft(rings))

# ---------------------------------------------------------------- magazine: 5.45, a gentler curve, moulded reinforcements
RADIUS, START = 0.46, math.radians(-3)
def spot(t, f=0.0):
    """t metres down the magazine; f across it from the back (-1) to the front (1), in half depths."""
    a = START + t / RADIUS
    cy = 0.0935 + RADIUS * (math.cos(START) - math.cos(a))
    cz = 0.030 - RADIUS * (math.sin(a) - math.sin(START))
    return cy + math.cos(a) * 0.0315 * f, cz + math.sin(a) * 0.0315 * f

def slice_of_magazine(t, grow=0.0, half=0.0122):
    cross = [(-1.00, 0.55), (-0.95, 0.88), (-0.84, 1.0), (-0.56, 1.0), (-0.52, 0.89), (-0.28, 0.89), (-0.24, 1.0), (0.14, 1.0), (0.18, 0.89), (0.44, 0.89), (0.48, 1.0), (0.82, 1.0), (0.95, 0.86), (1.00, 0.45)]
    d, w = 0.0315 + grow, half + grow
    a = START + t / RADIUS
    cy, cz = spot(t)
    ring = [(w * x, cy + math.cos(a) * d * f, cz + math.sin(a) * d * f) for f, x in cross]
    return ring + [(-w * x, cy + math.cos(a) * d * f, cz + math.sin(a) * d * f) for f, x in reversed(cross)]
g.add("magazine", "bakelite", bevel(loft([slice_of_magazine(t) for t in np.linspace(0.0, 0.196, 15)]), 0.0006, 2, 25))
g.add("magazine", "bakelite", bevel(loft([slice_of_magazine(t, 0.0013) for t in (0.194, 0.2025)]), 0.0008, 2, 25))
# Raised spines front and back, and the short ribs across the sides near the top and the foot.
for f in (-0.965, 0.965):
    path = [(0.0, *spot(t, f)) for t in np.linspace(0.028, 0.190, 9)]
    g.add("magazine", "bakelite", bevel(sweep(path, flat_section(0.0090, 0.0030)), 0.0007, 2))
for t in (0.040, 0.052, 0.166, 0.178):
    for s in (-1, 1):
        path = [(s * 0.0122, *spot(t, f)) for f in (-0.86, -0.3, 0.3, 0.86)]
        g.add("magazine", "bakelite", bevel(sweep(path, flat_section(0.0016, 0.0030)), 0.0005, 1))
g.add("magazine", "steel_grey", bevel(box((0, 0.1262, 0.0235), (0.0090, 0.0060, 0.0090)), 0.001, 2), bevel(box((0, 0.0595, 0.0225), (0.0080, 0.0050, 0.0080)), 0.001, 2))
# Steel feed lips and the top round.
for s in (-1, 1):
    g.add("magazine", "steel_grey", bevel(box((s * 0.0093, 0.0850, 0.0335), (0.0044, 0.0420, 0.0066), (0, s * -24, 0)), 0.0008, 2))
cartridge(g, "magazine", (0.0014, 0.0640, 0.0355), "5.45")
cartridge(g, "round", (0.0, 0.0, 0.0), "5.45")

for name, at in {"sight_rear": (0, REAR_Y, SIGHT), "sight_front": (0, FRONT_Y, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.018, 0.055, 0.066), "handle": (0.0355, 0.077, 0.068),
                 "grip": (0, -0.052, -0.030), "guard": (0, 0.215, 0.0136), "load_point": (0, 0.115, -0.092), "trigger_pivot": (0, 0.002, 0.015)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_RIGHT", handle_pull=(0, -0.082, 0), load_rock=20,
    bolt_travel=0.082, locks_open=False, eye_relief=0.22, grip_lean=20, guard_half=0.0232)
