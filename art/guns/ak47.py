"""AK-47: milled receiver, laminated wood, 30-round ribbed steel magazine. 0.87 m long."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from kit import *

g = Gun("ak47")
BORE = 0.052
SIGHT = 0.103


# ---------------------------------------------------------------- receiver
shell = prism([(-0.104, 0.020), (-0.098, 0.014), (0.150, 0.014), (0.162, 0.022), (0.162, 0.060), (-0.104, 0.060)], 0.0162)
# The magazine well, the ejection port with the slot for the handle, and the lightening cut on both sides.
well = box((0, 0.093, 0.012), (0.0262, 0.074, 0.03))
port = box((0.0162, 0.052, 0.063), (0.012, 0.115, 0.020))
panels = [box((s * 0.0168, 0.094, 0.034), (0.0022, 0.050, 0.013)) for s in (-1, 1)]
for p in panels:
    bevel(p, 0.004, 3)
cut(shell, well, port, *panels)
bevel(shell, 0.0009, 2)
g.add("body", "steel", shell)
g.add("body", "dark", box((0, 0.050, 0.047), (0.026, 0.12, 0.018)))

# Dust cover: a pressed arch with raised ribs, a little shorter than the receiver.
def arch(y, w=0.0154, z0=0.0585, h=0.0285, grow=0.0):
    pts = []
    for i in range(17):
        a = math.pi * i / 16
        pts.append(((w + grow) * math.copysign(abs(math.cos(a)) ** 0.62, math.cos(a)), y, z0 + (h + grow) * abs(math.sin(a)) ** 0.72))
    return pts
cover = loft([arch(-0.101, 0.0135, h=0.020), arch(-0.0985), arch(0.0885), arch(0.0905, 0.0146, h=0.0270)])
cut(cover, box((0.017, 0.045, 0.0665), (0.012, 0.094, 0.0115)))
bevel(cover, 0.0005, 2)
g.add("body", "steel", cover)
for y in (-0.080, -0.052, 0.040, 0.068):
    rib = loft([arch(y - 0.0034, grow=-0.0002), arch(y - 0.0016, grow=0.0006), arch(y + 0.0016, grow=0.0006), arch(y + 0.0034, grow=-0.0002)])
    if y > -0.01:
        cut(rib, box((0.017, 0.045, 0.0665), (0.012, 0.094, 0.0115)))
    g.add("body", "steel", rib)
# Spring guide button at the back of the cover.
g.add("body", "steel_grey", bevel(box((0, -0.1035, 0.0675), (0.0075, 0.005, 0.0085)), 0.001, 2))

# Rivets and pins.
for y, z, r in ((-0.086, 0.024, 0.0030), (-0.070, 0.046, 0.0027), (0.134, 0.026, 0.0030), (0.148, 0.046, 0.0027), (0.030, 0.021, 0.0022), (-0.004, 0.021, 0.0022), (0.052, 0.0215, 0.0020)):
    for s in (-1, 1):
        g.add("body", "steel_grey", lathe((s * 0.0158, y, z), (s * 0.02, y, z), [(0, r), (0.0007, r), (0.0012, r * 0.72), (0.0014, 0)], 14))

# Selector: the long lever on the right.
lever = prism([(-0.068, 0.030), (-0.056, 0.029), (-0.040, 0.038), (0.030, 0.0505), (0.062, 0.0535), (0.066, 0.0565), (0.062, 0.0590), (0.020, 0.0580), (-0.048, 0.0490), (-0.066, 0.0420)], 0.0008, 0.0174)
g.add("body", "steel", bevel(lever, 0.0004, 2))
g.add("body", "steel_grey", rod((0.016, -0.057, 0.038), (0.0196, -0.057, 0.038), 0.0062, n=20))
g.add("body", "steel", bevel(box((0.0200, 0.058, 0.0566), (0.005, 0.0055, 0.0030)), 0.0008, 2))
# Markings: safe, automatic, single, and a serial of our own.
g.add("body", "white_paint", text("AB", (0.01625, 0.0745, 0.0495), 0.0042, (1, 0, 0), (0, 1, 0), 0.00005), text("OD", (0.01625, 0.0745, 0.0405), 0.0042, (1, 0, 0), (0, 1, 0), 0.00005))
g.add("body", "dark", text("KA 4127 1956", (-0.01625, 0.026, 0.0485), 0.0052, (-1, 0, 0), (0, -1, 0), 0.00005))

# ---------------------------------------------------------------- sights, barrel, gas system
block = prism([(0.090, 0.058), (0.168, 0.058), (0.170, 0.070), (0.166, 0.0800), (0.140, 0.0868), (0.112, 0.0935), (0.098, 0.0935), (0.090, 0.0880)], 0.0112)
g.add("body", "steel", bevel(block, 0.0009, 2))
leaf = prism([(0.100, 0.0940), (0.156, 0.0862), (0.160, 0.0880), (0.158, 0.0905), (0.108, 0.0985), (0.1005, 0.0985)], 0.0058)
g.add("body", "steel_grey", bevel(leaf, 0.0004, 2))
notch = box((0, 0.1035, SIGHT - 0.0037), (0.0165, 0.0042, 0.0074))
# A real notch is 2 mm wide. This one is opened up, because a screen has no second eye to look round it.
cut(notch, bevel(box((0, 0.1035, SIGHT + 0.0006), (0.0056, 0.01, 0.0092)), 0.0015, 3))
g.add("body", "steel", bevel(notch, 0.0004, 2))
g.add("body", "steel_grey", bevel(box((0, 0.128, 0.0948), (0.0165, 0.0085, 0.0062), (-8, 0, 0)), 0.0009, 2))

g.add("body", "steel", lathe((0, 0.150, BORE), (0, 0.515, BORE), [(0, 0.0118), (0.018, 0.0118), (0.020, 0.0092), (0.170, 0.0086), (0.200, 0.0078), (0.365, 0.0078)], 28))
g.add("body", "steel", rod((0, 0.160, 0.0835), (0, 0.352, 0.0835), 0.0088))
# Gas block: a sleeve on the barrel and a slanted neck up to the tube.
neck = prism([(0.340, 0.044), (0.374, 0.044), (0.376, 0.056), (0.362, 0.076), (0.362, 0.0900), (0.338, 0.0900), (0.338, 0.060)], 0.0098)
g.add("body", "steel", bevel(neck, 0.0022, 3))
g.add("body", "steel", rod((0, 0.342, BORE), (0, 0.376, BORE), 0.0128), rod((0, 0.337, 0.0835), (0, 0.364, 0.0835), 0.0112))
for a in range(4):
    g.add("body", "dark", rod((math.cos(a * 1.2 - 0.3) * 0.0092, 0.3335, 0.0835 + math.sin(a * 1.2 - 0.3) * 0.0092), (math.cos(a * 1.2 - 0.3) * 0.0096, 0.3335, 0.0835 + math.sin(a * 1.2 - 0.3) * 0.0096), 0.0016, n=10))
g.add("body", "steel_grey", rod((0, 0.330, 0.0355), (0, 0.497, 0.0355), 0.0024, n=12), rod((0, 0.497, 0.0355), (0, 0.503, 0.0355), 0.0033, n=12))
# Front sight: collar, tower, two ears almost closing over the post.
g.add("body", "steel", rod((0, 0.449, BORE), (0, 0.488, BORE), 0.0126))
tower = prism([(0.452, 0.060), (0.485, 0.060), (0.480, 0.082), (0.459, 0.082)], 0.0066)
g.add("body", "steel", bevel(tower, 0.0012, 2))
# Two ears almost closing over the post.
hood = ears((0, 0.4695, 0.0965), 0.0132, 0.0026, 0.0165, 126, 414, 30)
g.add("body", "steel", bevel(hood, 0.0005, 2))
g.add("body", "steel_grey", rod((0, 0.4695, 0.081), (0, 0.4695, SIGHT), 0.0017, 0.0014, n=14))
g.add("body", "steel", prism([(0.449, 0.0415), (0.488, 0.0415), (0.486, 0.032), (0.455, 0.032)], 0.0042))
# Muzzle: a slant-cut compensator.
muzzle = lathe((0, 0.505, BORE), (0, 0.537, BORE), [(0, 0.0112), (0.004, 0.0112), (0.005, 0.0122), (0.031, 0.0122), (0.031, 0.0060), (0.004, 0.0060)], 32)
slant = box((0, 0.5445, BORE + 0.0095), (0.04, 0.02, 0.05), (38, 0, 0))
cut(muzzle, slant)
g.add("body", "steel", bevel(muzzle, 0.0005, 2))
g.add("body", "dark", rod((0, 0.500, BORE), (0, 0.514, BORE), 0.0056))

# ---------------------------------------------------------------- wood
def guard(y, w, top, bottom, power=3.4):
    return oval((0, y, (top + bottom) / 2), w, (top - bottom) / 2, n=32, power=power)
lower = loft([guard(0.168, 0.0195, 0.0600, 0.0215), guard(0.172, 0.0205, 0.0605, 0.0205), guard(0.200, 0.0220, 0.0612, 0.0150), guard(0.245, 0.0238, 0.0615, 0.0120),
              guard(0.290, 0.0228, 0.0612, 0.0150), guard(0.322, 0.0208, 0.0605, 0.0200), guard(0.3265, 0.0198, 0.0600, 0.0212)])
grooves = [sweep([(s * 0.0232, y, 0.0385) for y in (0.198, 0.206, 0.245, 0.286, 0.294)], [(0.0014, -0.0036), (-0.0014, -0.0036), (-0.0014, 0.0036), (0.0014, 0.0036)]) for s in (-1, 1)]
cut(lower, *grooves)
g.add("body", "wood", bevel(lower, 0.0009, 3, 40))
upper = loft([oval((0, y, 0.0785), w, h, n=32, power=2.5) for y, w, h in ((0.180, 0.0150, 0.0165), (0.183, 0.0162, 0.0176), (0.215, 0.0172, 0.0188), (0.290, 0.0168, 0.0184), (0.323, 0.0160, 0.0172), (0.3255, 0.0150, 0.0162))])
cut(upper, box((0, 0.25, 0.0530), (0.06, 0.2, 0.020)))
slots = []
for y in (0.226, 0.262):
    for s in (-1, 1):
        slot = box((s * 0.0155, y, 0.0835), (0.012, 0.0230, 0.0062))
        slots.append(bevel(slot, 0.0029, 4))
cut(upper, *slots)
g.add("body", "wood", bevel(upper, 0.0009, 3, 40))
# Steel cap and band holding the wood.
g.add("body", "steel", bevel(loft([guard(0.3262, 0.0212, 0.0612, 0.0192), guard(0.3385, 0.0205, 0.0608, 0.0205)]), 0.0008, 2))
g.add("body", "steel", bevel(loft([oval((0, y, 0.0785), 0.0168, 0.0180, n=32, power=2.5) for y in (0.1735, 0.1815)]), 0.0006, 2))
g.add("body", "steel_grey", rod((0.018, 0.333, 0.040), (0.0245, 0.333, 0.040), 0.0028, n=14))

def butt(y, w, top, bottom, power=2.7):
    return oval((0, y, (top + bottom) / 2), w, (top - bottom) / 2, n=36, power=power)
stock = loft([butt(-0.1010, 0.0150, 0.0585, 0.0190, 4.0), butt(-0.1100, 0.0158, 0.0585, 0.0165, 3.6), butt(-0.1300, 0.0166, 0.0570, 0.0100, 3.0), butt(-0.1650, 0.0172, 0.0535, -0.0060),
              butt(-0.2200, 0.0182, 0.0490, -0.0280), butt(-0.2800, 0.0192, 0.0450, -0.0490), butt(-0.3300, 0.0200, 0.0410, -0.0660), butt(-0.3440, 0.0202, 0.0400, -0.0705)])
g.add("body", "wood", bevel(stock, 0.0008, 2, 45))
plate = loft([butt(-0.3436, 0.0207, 0.0408, -0.0713), butt(-0.3478, 0.0207, 0.0408, -0.0713), butt(-0.3492, 0.0190, 0.0385, -0.0690)])
g.add("body", "steel", bevel(plate, 0.0007, 2))
g.add("body", "steel_grey", rod((0, -0.3488, 0.028), (0, -0.3502, 0.028), 0.0046, n=18), rod((0, -0.3488, -0.056), (0, -0.3502, -0.056), 0.0046, n=18), rod((0, -0.3488, 0.002), (0, -0.3500, 0.002), 0.0105, n=24))
tang = prism([(-0.099, 0.0560), (-0.099, 0.0608), (-0.150, 0.0580), (-0.156, 0.0555), (-0.150, 0.0530)], 0.0085)
g.add("body", "steel", bevel(tang, 0.0010, 2))
for y, z in ((-0.118, 0.0598), (-0.141, 0.0587)):
    screw = lathe((0, y, z - 0.003), (0, y, z + 0.002), [(0, 0.0036), (0.0034, 0.0036), (0.0042, 0.0028), (0.0044, 0)], 18)
    cut(screw, box((0, y, z + 0.0016), (0.0010, 0.0090, 0.0016)))
    g.add("body", "steel_grey", screw)
# Sling loops.
g.add("body", "steel_grey", sweep(smooth_path([(-0.0195, -0.268, -0.014), (-0.0270, -0.268, -0.018), (-0.0285, -0.268, -0.036), (-0.0270, -0.268, -0.054), (-0.0195, -0.268, -0.058)], 5), [(0.0013 * math.cos(math.tau * i / 8), 0.0013 * math.sin(math.tau * i / 8)) for i in range(8)], up=(0, 1, 0)))
g.add("body", "steel_grey", sweep(smooth_path([(-0.0120, 0.356, 0.046), (-0.0200, 0.356, 0.044), (-0.0215, 0.356, 0.030), (-0.0150, 0.356, 0.022), (-0.0060, 0.356, 0.026)], 5), [(0.0013 * math.cos(math.tau * i / 8), 0.0013 * math.sin(math.tau * i / 8)) for i in range(8)], up=(0, 1, 0)))

# ---------------------------------------------------------------- grip and trigger
def handle(t, w, d, power=2.6):
    """A slice of the grip, t metres down its axis, which leans back."""
    lean = math.radians(20)
    cy, cz = -0.036 - math.sin(lean) * t, 0.013 - math.cos(lean) * t
    ring = []
    for i in range(28):
        a = math.tau * i / 28
        c, s = math.cos(a), math.sin(a)
        x = w * math.copysign(abs(c) ** (2 / power), c)
        f = d * math.copysign(abs(s) ** (2 / power), s)
        ring.append((x, cy + f * math.cos(lean), cz - f * math.sin(lean)))
    return ring
grip = loft([handle(-0.002, 0.0148, 0.0250), handle(0.010, 0.0150, 0.0235), handle(0.030, 0.0156, 0.0205), handle(0.055, 0.0160, 0.0200), handle(0.080, 0.0158, 0.0212), handle(0.098, 0.0154, 0.0224), handle(0.102, 0.0140, 0.0206)])
g.add("body", "wood_grip", bevel(grip, 0.0007, 2, 45))
g.add("body", "steel_grey", lathe((0, -0.0712, -0.0838), (0, -0.0732, -0.0893), [(0, 0.0042), (0.0044, 0.0042), (0.0052, 0.003), (0.0052, 0)], 18))
strip = [(-0.0070, -0.0011), (0.0070, -0.0011), (0.0070, 0.0011), (-0.0070, 0.0011)]
bow = sweep([(0, y, z) for y, z in smooth_path([(-0.0160, 0.0150), (-0.0175, 0.0020), (-0.0190, -0.0150), (-0.0130, -0.0235), (0.0050, -0.0250), (0.0290, -0.0250), (0.0390, -0.0220), (0.0420, -0.0100), (0.0425, 0.0150)], 6)], strip)
g.add("body", "steel", bevel(bow, 0.0005, 2))
catch = prism([(0.0445, 0.016), (0.0520, 0.016), (0.0535, -0.002), (0.0520, -0.0185), (0.0465, -0.0230), (0.0440, -0.0190), (0.0475, -0.0050)], 0.0052)
g.add("body", "steel_grey", bevel(catch, 0.0009, 2))
trigger = prism(smooth_path([(-0.0040, 0.016), (-0.0045, 0.004), (-0.0010, -0.008), (0.0060, -0.0165)], 5) + smooth_path([(0.0085, -0.0155), (0.0032, -0.007), (0.0012, 0.004), (0.0040, 0.016)], 5), 0.0032)
g.add("trigger", "steel_grey", bevel(trigger, 0.0010, 2))

# ---------------------------------------------------------------- bolt carrier with its handle (forward)
g.add("bolt", "bright", bevel(box((0.0118, 0.046, 0.0660), (0.0065, 0.086, 0.0125)), 0.0012, 2))
g.add("bolt", "steel_grey", bevel(box((0.0112, 0.086, 0.0660), (0.0072, 0.010, 0.0130)), 0.001, 2))
# The handle: a stubby hook, curling back and up, with a round nose.
hook = smooth_path([(0.0120, 0.0800, 0.0655), (0.0190, 0.0800, 0.0657), (0.0255, 0.0785, 0.0672), (0.0310, 0.0745, 0.0700), (0.0335, 0.0700, 0.0728)], 6)
rings = []
for i, p in enumerate(hook):
    t = i / (len(hook) - 1)
    size = 0.0043 + 0.0006 * math.sin(t * math.pi) if t < 0.86 else 0.0045 * math.sqrt(max(1 - ((t - 0.86) / 0.142) ** 2, 0.0))
    along = (Vector(hook[min(i + 1, len(hook) - 1)]) - Vector(hook[max(i - 1, 0)])).normalized()
    side = Vector((0, 0, 1)).cross(along).normalized()
    high = along.cross(side)
    rings.append([tuple(Vector(p) + (side * math.cos(math.tau * k / 16) + high * math.sin(math.tau * k / 16) * 1.12) * size) for k in range(16)])
g.add("bolt", "bright", loft(rings))

# ---------------------------------------------------------------- magazine: a curve with stamped ribs
def slice_of_magazine(t, grow=0.0, half=0.0126):
    """A cross-cut t along the curve, 0 at the top. Ribs run down both sides."""
    radius, start = 0.330, math.radians(-4)
    a = start + t / radius
    # The curve bends forwards as it goes down.
    cy = 0.0935 + radius * (1 - math.cos(a)) - radius * (1 - math.cos(start)) + 0.01 * t
    cz = 0.030 - radius * (math.sin(a) - math.sin(start))
    forward = Vector((0, math.cos(a), math.sin(a)))
    d = 0.0335 + grow
    w = half + grow
    cross = [(-1.00, 0.55), (-0.93, 0.90), (-0.80, 1.0), (-0.66, 1.0), (-0.62, 0.86), (-0.36, 0.86), (-0.32, 1.0), (-0.12, 1.0), (-0.08, 0.86), (0.18, 0.86), (0.22, 1.0), (0.42, 1.0), (0.46, 0.86), (0.66, 0.86), (0.70, 1.0), (0.86, 0.96), (0.97, 0.80), (1.00, 0.45)]
    ring = [(w * x, cy + forward.y * d * f, cz + forward.z * d * f) for f, x in cross]
    ring += [(-w * x, cy + forward.y * d * f, cz + forward.z * d * f) for f, x in reversed(cross)]
    return ring
mag = loft([slice_of_magazine(t) for t in np.linspace(0.0, 0.200, 22)])
g.add("magazine", "steel", bevel(mag, 0.0006, 2, 25))
foot = loft([slice_of_magazine(0.1985, 0.0012), slice_of_magazine(0.2050, 0.0012)])
g.add("magazine", "steel_grey", bevel(foot, 0.0007, 2, 25))
# Front and rear lugs, feed lips, and the top round.
g.add("magazine", "steel_grey", bevel(box((0, 0.1285, 0.0240), (0.0090, 0.0060, 0.0090)), 0.001, 2), bevel(box((0, 0.0575, 0.0230), (0.0080, 0.0050, 0.0080)), 0.001, 2))
for s in (-1, 1):
    g.add("magazine", "steel_grey", bevel(box((s * 0.0098, 0.0840, 0.0335), (0.0045, 0.0420, 0.0070), (0, s * -24, 0)), 0.0008, 2))
def cartridge(part, at, surface_tip="copper"):
    x, y, z = at
    g.add(part, "brass", lathe((x, y, z), (x, y + 0.0387, z), [(0, 0.0056), (0.0012, 0.0056), (0.0018, 0.0048), (0.0030, 0.0048), (0.0034, 0.0056), (0.0300, 0.0051), (0.0335, 0.0043), (0.0387, 0.0043)], 18))
    g.add(part, surface_tip, lathe((x, y + 0.0375, z), (x, y + 0.0560, z), [(0, 0.0039), (0.0070, 0.0038), (0.0130, 0.0027), (0.0170, 0.0011), (0.0182, 0.0002)], 16))
cartridge("magazine", (0.0016, 0.0660, 0.0360))
cartridge("round", (0.0, 0.0, 0.0))

for name, at in {"sight_rear": (0, 0.1035, SIGHT), "sight_front": (0, 0.4695, SIGHT), "muzzle": (0, 0.537, BORE), "port": (0.018, 0.055, 0.066), "handle": (0.036, 0.077, 0.068),
                 "grip": (0, -0.052, -0.030), "guard": (0, 0.245, 0.012), "load_point": (0, 0.120, -0.095), "trigger_pivot": (0, 0.002, 0.015)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_RIGHT", handle_pull=(0, -0.082, 0), load_rock=20,
    bolt_travel=0.082, locks_open=False, eye_relief=0.235, grip_lean=20, guard_half=0.0236)
