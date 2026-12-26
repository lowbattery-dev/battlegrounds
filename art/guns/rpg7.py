"""RPG-7 with a loaded PG-7V round: steel tube, wooden heat guard, flared tail, two grips, sights on the left."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _heavy import *

# Real sizes (m): tube 0.95 long, 40 mm bore, about 50 mm outside and 72 mm over the wood; the tail flares
# to 120 mm. The warhead is 85 mm across and the loaded round sticks 0.32 out of the front.
# The sights stand on the left of the tube, so they are on the centre plane and the tube is to the right.
g = Gun("rpg7")
X, AXIS = 0.0300, 0.0570
MUZZLE, TAIL = 0.335, -0.615
SIGHT = 0.1380
R = 0.0255


def turned(y0, profile, n=40, edge=0.0008):
    """Turned round the bore: profile is (distance forward of y0, radius)."""
    return bevel(lathe((X, y0, AXIS), (X, y0 + 1, AXIS), profile, n), edge, 2, 40)


def collar(y0, y1, r, inner=R - 0.002):
    return turned(y0, [(0, inner), (0, r - 0.001), (0.0012, r), (y1 - y0 - 0.0012, r), (y1 - y0, r - 0.001), (y1 - y0, inner)])


def radial(angle, out, y):
    """A point out from the bore at an angle: 90 is up, 180 left."""
    a = math.radians(angle)
    return (X + math.cos(a) * out, y, AXIS + math.sin(a) * out)


# ---------------------------------------------------------------- the tube: muzzle, breech chamber and flared tail
g.add("body", "paint_black", turned(0.060, [(0, 0.0205), (0, R), (MUZZLE - 0.060, R), (MUZZLE - 0.060, 0.0215)]))
g.add("body", "steel", collar(MUZZLE - 0.022, MUZZLE + 0.001, R + 0.0030, 0.0212), collar(0.245, 0.258, R + 0.0022))
g.add("body", "dark", rod((X, 0.262, AXIS), (X, 0.264, AXIS), 0.0214, n=32))
g.add("body", "paint_black", turned(-0.420, [(0, R - 0.004), (0, R), (0.012, 0.0300), (0.040, 0.0350), (0.170, 0.0350), (0.200, 0.0290), (0.225, R), (0.480, R), (0.480, R - 0.004)]))
g.add("body", "steel", turned(TAIL, [(0, 0.0560), (0, 0.0615), (0.010, 0.0605), (0.062, 0.0300), (0.098, 0.0235), (0.200, 0.0245), (0.200, 0.0200), (0.095, 0.0190), (0.060, 0.0255)], 40))
g.add("body", "dark", rod((X, -0.520, AXIS), (X, -0.522, AXIS), 0.0192, n=32))
g.add("body", "steel", collar(-0.424, -0.405, R + 0.0055), collar(TAIL + 0.092, TAIL + 0.106, 0.0285, 0.022))
g.add("body", "steel_grey", collar(-0.335, -0.322, 0.0366, 0.033))

# ---------------------------------------------------------------- wooden heat guard with its bands and air holes
WOOD = 0.0362
for y0, y1 in ((-0.205, -0.070), (-0.062, 0.064)):
    sleeve = turned(y0, [(0, R - 0.001), (0, WOOD - 0.0022), (0.006, WOOD), (y1 - y0 - 0.006, WOOD), (y1 - y0, WOOD - 0.0022), (y1 - y0, R - 0.001)], 48, 0.0006)
    drills = [rod(radial(a, 0.020, y), radial(a, 0.050, y), 0.0042, n=14) for y in (y0 + 0.026, y1 - 0.026) for a in (-10, 35, 80, 125, 170, 215)]
    cut(sleeve, *drills)
    g.add("body", "wood", sleeve)
g.add("body", "dark", turned(-0.195, [(0, R + 0.0002), (0, R + 0.0004), (0.250, R + 0.0004), (0.250, R + 0.0002)], 40, 0.0001))
for y0, y1 in ((-0.219, -0.203), (-0.072, -0.060), (0.062, 0.078)):
    g.add("body", "steel", collar(y0, y1, WOOD + 0.0016))
    g.add("body", "steel_grey", bevel(box(radial(-35, WOOD + 0.0030, (y0 + y1) / 2), (0.0075, 0.0090, 0.0105), (0, 35, 0)), 0.0012, 2))
    g.add("body", "steel_grey", screw(radial(-35, WOOD + 0.0065, (y0 + y1) / 2), (0.82, 0, -0.57), 0.0030, 0.0010, "slot"))

# ---------------------------------------------------------------- iron sights
def foot(y0, y1, z):
    """A bracket from the upper left of the tube out to the sight line."""
    ring = lambda y, lift: [(-0.0085, y, z + lift), (0.0085, y, z + lift), (0.026, y, AXIS + 0.020), (0.008, y, AXIS + 0.006)]
    return bevel(loft([ring(y0, 0.0), ring(y1, 0.0)]), 0.0014, 2)


# Front: a post between two ears on a hinge block.
FRONT, REAR = 0.150, -0.135
g.add("body", "steel", foot(FRONT - 0.020, FRONT + 0.016, 0.1000), collar(FRONT - 0.022, FRONT + 0.018, R + 0.0024))
g.add("body", "steel_grey", rod((-0.012, FRONT, 0.1040), (0.012, FRONT, 0.1040), 0.0044, n=14))
g.add("body", "steel", bevel(box((0, FRONT, 0.1090), (0.0180, 0.0110, 0.0100)), 0.0014, 2))
g.add("body", "steel", *front_post(FRONT, SIGHT, 0.1120, 0.0014, 0.0100, 0.0075, "ears"))
# Rear: the folding leaf with its notch, range marks and slider.
g.add("body", "steel", foot(REAR - 0.026, REAR + 0.024, 0.1040))
g.add("body", "steel_grey", rod((-0.0135, REAR, 0.1070), (0.0135, REAR, 0.1070), 0.0044, n=14))
g.add("body", "steel", notch(REAR, SIGHT, 0.0105, 0.0056, 0.0058, SIGHT - 0.1080, 0.0040))
g.add("body", "steel", bevel(box((0, REAR, 0.1230), (0.0250, 0.0072, 0.0060)), 0.0012, 2))
g.add("body", "steel_grey", knob((0.0125, REAR, 0.1230), (0.0180, REAR, 0.1230), 0.0042, 14))
g.add("body", "white_paint", *[text(s, (0, REAR - 0.0022, z), 0.0046, (0, -1, 0), (1, 0, 0), 0.0001) for s, z in (("2", 0.1180), ("3", 0.1122))])
# The dovetail for an optic on the left wall of the guard.
g.add("body", "steel", bevel(box((X - WOOD - 0.0035, -0.012, AXIS + 0.010), (0.0070, 0.085, 0.0250)), 0.0018, 2))
g.add("body", "steel_grey", bevel(box((X - WOOD - 0.0080, -0.012, AXIS + 0.010), (0.0032, 0.100, 0.0150), (0, 0, 0)), 0.0008, 2))
for y in (-0.045, 0.020):
    g.add("body", "steel_grey", screw((X - WOOD - 0.0096, y, AXIS + 0.010), (-1, 0, 0), 0.0036, 0.0010, "hex"))

# ---------------------------------------------------------------- the firing grip, its guard, trigger and hammer
def held(top, lean, length, surface="bakelite"):
    body = grip(top, lean=lean, length=length, width=0.0152, depth=0.0205, fingers=0, swell=1.10)
    move(body, (X, 0, 0))
    g.add("body", surface, body)
    a = math.radians(lean)
    ribs = []
    for i in range(5):
        t = length * (0.30 + 0.12 * i)
        y, z = top[0] - math.sin(a) * t, top[1] - math.cos(a) * t
        ribs.append(move(turn(bevel(box((0, 0, 0), (0.0338, 0.030, 0.0022)), 0.0010, 2), -lean, "X"), (X, y, z)))
    g.add("body", surface, *ribs)
    y, z = top[0] - math.sin(a) * length, top[1] - math.cos(a) * length
    cap = loft([oval((X, y - math.sin(a) * d, z - math.cos(a) * d), 0.0162, 0.0250, n=28, power=2.7, tilt=90 - lean) for d in (-0.002, 0.0050)])
    g.add("body", "steel", bevel(cap, 0.0014, 2))


held((-0.040, 0.018), 17, 0.098)
g.add("body", "steel", bevel(prism([(-0.068, 0.0180), (-0.062, 0.0060), (0.022, 0.0050), (0.052, 0.0180), (0.060, 0.0340), (-0.075, 0.0340)], 0.0118, X), 0.0022, 2))
for y, z in ((-0.052, 0.022), (0.034, 0.022)):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((X + s * 0.0118, y, z), (s, 0, 0), 0.0034, 0.0008, "slot"))
bow = guard_bow([(-0.028, 0.008), (-0.030, -0.014), (-0.016, -0.028), (0.008, -0.029), (0.028, -0.022), (0.036, 0.008)], 0.0100, 0.0030)
g.add("body", "steel", move(bow, (X, 0, 0)))
g.add("trigger", "steel_grey", move(trigger(0.0, 0.010, -0.018, 0.0033), (X, 0, 0)))
g.add("body", "steel_grey", rod((X - 0.0150, 0.022, 0.0120), (X + 0.0150, 0.022, 0.0120), 0.0040, n=14))
spur = prism([(-0.052, 0.0180), (-0.062, 0.0220), (-0.078, 0.0340), (-0.086, 0.0335), (-0.083, 0.0285), (-0.072, 0.0240), (-0.064, 0.0130), (-0.054, 0.0100)], 0.0040, X)
g.add("hammer", "steel_grey", bevel(spur, 0.0012, 2))
# The rear grip, for the left hand.
held((-0.182, 0.022), 10, 0.092)
g.add("body", "steel", bevel(prism([(-0.208, 0.0150), (-0.156, 0.0150), (-0.150, 0.0340), (-0.214, 0.0340)], 0.0110, X), 0.0020, 2))

# Sling swivels and the stamped plate.
for y, r in ((0.205, R), (-0.370, 0.0350)):
    g.add("body", "steel", collar(y - 0.008, y + 0.008, r + 0.0022, r - 0.001))
    g.add("body", "steel_grey", sling_loop((X - r - 0.0030, y, AXIS), 0.026, 0.014, 0.0018, side=True))
g.add("body", "white_paint", stencil("No 7-41285  1974", -0.300, 172, 0.0350, 0.0090, AXIS, X))
g.add("body", "red_paint", stencil("BACK BLAST", -0.480, 170, R, 0.0085, AXIS, X))

# ---------------------------------------------------------------- the round, hidden once fired
def shot(y0, profile, n=32):
    return turned(y0, profile, n, 0.0005)


g.add("projectile", "steel_grey", shot(0.070, [(0, 0.0), (0.001, 0.0178), (0.160, 0.0178), (0.161, 0.0195), (0.280, 0.0195)]))
g.add("projectile", "steel", *[turned(y, [(0, 0.0178), (0, 0.0196), (0.006, 0.0196), (0.006, 0.0178)], 32, 0.0004) for y in (0.072, 0.130, 0.222)])
g.add("projectile", "paint_olive", shot(0.337, [(0, 0.0195), (0, 0.0208), (0.020, 0.0208), (0.024, 0.0185), (0.038, 0.0200), (0.092, 0.0425), (0.100, 0.0430),
    (0.130, 0.0430), (0.136, 0.0415), (0.232, 0.0145), (0.250, 0.0110)]))
g.add("projectile", "steel", shot(0.463, [(0, 0.0420), (0, 0.0436), (0.0075, 0.0436), (0.0075, 0.0420)]))
g.add("projectile", "bright", shot(0.586, [(0, 0.0112), (0.012, 0.0112), (0.015, 0.0090), (0.030, 0.0062), (0.038, 0.0020), (0.039, 0.0)], 28))
g.add("projectile", "steel_grey", shot(0.356, [(0, 0.0200), (0, 0.0222), (0.006, 0.0222), (0.006, 0.0190)]))
g.add("projectile", "yellow_paint", shot(0.436, [(0, 0.0335), (0, 0.0345), (0.006, 0.0372), (0.006, 0.0360)]))
g.add("projectile", "white_paint", stencil("PG-7V  85", 0.478, 160, 0.0437, 0.0090, AXIS, X))

for name, at in {"sight_rear": (0, REAR, SIGHT), "sight_front": (0, FRONT, SIGHT), "muzzle": (X, MUZZLE, AXIS), "breech": (X, TAIL, AXIS),
                 "grip": (X, -0.055, -0.026), "guard": (X, -0.192, -0.028), "load_point": (X, 0.372, AXIS - 0.022), "trigger_pivot": (X, 0.002, 0.011),
                 "hinge_hammer": (X, -0.055, 0.016)}.items():
    g.point(name, at)
finish(g, 2048, hold="FOREGRIP", feed="MUZZLE", chamber="NONE", locks_open=False, flash=1.8, hip_offset=(-0.014, 0, -0.004),
    eye_relief=0.21, grip_lean=17, guard_half=0.0165)
