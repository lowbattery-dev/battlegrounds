"""Colt Python: six-inch .357 with a ventilated rib, full-length lug, part-fluted cylinder and checkered walnut. 0.28 m long."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
import kit
from _pistol import *

# Real gun, in metres: 0.29 overall, 0.152 barrel, 0.14 tall, cylinder 0.040 across and 0.042 long,
# bore 0.0135 over the cylinder's axis, grip raked about 22 degrees.
BORE = 0.0480
AXIS = 0.0345          # the cylinder's axis
CYL_R = 0.0195
CYL_BACK, CYL_FRONT = -0.0040, 0.0385
FACE = 0.0405          # where the barrel leaves the frame
MUZZLE = FACE + 0.1520
SIGHT = 0.0760
HALF = 0.0086

g = Pistol("python")
Pistol.ASIDE = {"round": (0.35, 0, 0), "cylinder": (-0.35, 0, 0)}
surface("royal", "steel", base=(0.070, 0.080, 0.108), own=0.12, rough=(0.16, 0.34), wear=0.45, worn=(0.36, 0.37, 0.40), bump=0.1)
surface("walnut", "wood_grip", base=(0.68, 0.46, 0.33), rough=(0.20, 0.38), wear=0.4)
surface("walnut_checker", "walnut", pattern="checker", pitch=0.0024, wear=0.15, rough=(0.36, 0.55))
surface("red_insert", "red_paint", base=(0.75, 0.08, 0.03), wear=0.0)


def part(name, surface_name, obj, width=0.0006, segments=1, angle=32):
    g.add(name, surface_name, bevel(obj, width, segments, angle))


def round_at(angle, radius):
    """A point (x, z) round the cylinder's axis; 90 degrees is straight up."""
    a = math.radians(angle)
    return radius * math.cos(a), AXIS + radius * math.sin(a)


# ---------------------------------------------------------------- frame, with a window for the cylinder
frame = prism([(-0.0300, 0.0605), (-0.0180, 0.0645), (0.0560, 0.0645), (0.0560, 0.0590), (0.0520, 0.0240), (0.0480, 0.0120), (0.0380, 0.0040), (0.0080, 0.0025),
               (-0.0180, 0.0020), (-0.0320, -0.0090), (-0.0520, -0.0080), (-0.0470, 0.0060), (-0.0400, 0.0180), (-0.0400, 0.0420), (-0.0370, 0.0530)], HALF)
cut(frame, box((0, (CYL_BACK + CYL_FRONT) / 2, 0.0348), (0.05, CYL_FRONT - CYL_BACK + 0.0012, 0.0426)))
cut(frame, box((0, -0.0340, 0.0450), (0.0080, 0.0260, 0.0500)))
part("body", "royal", frame, 0.0016, 2)
g.add("body", "dark", box((0, -0.0222, 0.0400), (0.0078, 0.0024, 0.0380)))
# Recoil shields either side of the cylinder's back, and the side plate with its screws.
for s in (-1, 1):
    shield = lathe((s * (HALF - 0.0020), -0.0040 - 0.0050, AXIS), (s * (HALF + 0.0022), -0.0040 - 0.0050, AXIS), [(0, 0.0186), (0.0030, 0.0180), (0.0042, 0.0158)], 32)
    cut(shield, box((0, CYL_BACK + 0.0150, AXIS), (0.05, 0.0312, 0.06)))
    part("body", "royal", shield, 0.0006)
plate = [(-0.0330, 0.0070), (-0.0350, 0.0200), (-0.0260, 0.0170), (-0.0050, 0.0115), (0.0280, 0.0105), (0.0300, 0.0070), (0.0150, 0.0045), (-0.0180, 0.0042)]
part("body", "royal", flank(plate, 1, HALF - 0.0002, HALF + 0.0004), 0.0002)
for y, z, r in ((-0.0280, 0.0080, 0.0030), (0.0180, 0.0080, 0.0030), (0.0440, 0.0190, 0.0028)):
    g.add("body", "steel_grey", screw((HALF + 0.0002, y, z), (1, 0, 0), r, 0.0006, "slot"))
g.add("body", "steel_grey", screw((-HALF, 0.0440, 0.0190), (-1, 0, 0), 0.0028, 0.0006, "slot"))
for y, z in ((-0.0180, 0.0140), (0.0080, 0.0085), (-0.0300, 0.0240)):
    part("body", "steel_grey", stud((-HALF, y, z), -1, 0.0022, 0.0003), 0.0002)
# The thumb latch that frees the cylinder, checkered.
latch = [(-0.0310, 0.0285), (-0.0255, 0.0350), (-0.0150, 0.0352), (-0.0125, 0.0310), (-0.0165, 0.0265), (-0.0275, 0.0245)]
part("body", "royal", flank(latch, -1, HALF, HALF + 0.0034), 0.0012, 2)
part("body", "part_checker", stud((-HALF - 0.0022, -0.0215, 0.0303), -1, 0.0048, 0.0012, 20), 0.0004)
g.add("body", "steel_grey", mark("PYTHON .357", (-HALF - 0.00005, 0.0130, 0.0085), 0.0050))

# ---------------------------------------------------------------- barrel, full lug and ventilated rib
def barrel_ring(y, shrink=0.0):
    """A cross-cut of barrel and lug together: round on top, flat flanks, a rounded belly."""
    r = 0.0100 - shrink
    ring = []
    for i in range(13):
        a = math.pi * i / 12
        ring.append((r * math.cos(a), y, BORE + r * math.sin(a)))
    ring += [(-r, y, BORE - 0.0040), (-0.0074 + shrink, y, BORE - 0.0075), (-0.0074 + shrink, y, BORE - 0.0170 + shrink)]
    for i in range(7):
        a = math.pi + math.pi * i / 6
        ring.append(((0.0074 - shrink) * math.cos(a), y, BORE - 0.0170 + 0.0052 * math.sin(a) + shrink))
    ring += [(0.0074 - shrink, y, BORE - 0.0075), (r, y, BORE - 0.0040)]
    return ring

barrel = loft([barrel_ring(FACE), barrel_ring(MUZZLE - 0.0020), barrel_ring(MUZZLE, 0.0012)])
cut(barrel, rod((0, MUZZLE - 0.030, BORE), (0, MUZZLE + 0.01, BORE), 0.0046, n=28))
cut(barrel, rod((0, MUZZLE - 0.012, AXIS), (0, MUZZLE + 0.01, AXIS), 0.0030, n=16))
part("body", "royal", barrel, 0.0007, 2)
g.add("body", "dark", rod((0, MUZZLE - 0.031, BORE), (0, MUZZLE - 0.029, BORE), 0.0047, n=24), rod((0, MUZZLE - 0.012, AXIS), (0, MUZZLE - 0.011, AXIS), 0.0030, n=14))
part("body", "steel_grey", lathe((0, MUZZLE - 0.0120, AXIS), (0, MUZZLE - 0.0020, AXIS), [(0, 0.0026), (0.0085, 0.0026), (0.0100, 0.0016)], 14), 0.0002)
# The rib: a flat bar standing on posts over the barrel.
rib = prism([(FACE, BORE + 0.0085), (MUZZLE - 0.0010, BORE + 0.0085), (MUZZLE - 0.0030, 0.0655), (FACE, 0.0655)], 0.0046)
cut(rib, *[bevel(box((0, FACE + 0.0245 + i * 0.0335, BORE + 0.0123), (0.03, 0.0250, 0.0042)), 0.0019, 3) for i in range(4)])
part("body", "royal", rib, 0.0005)
for i in range(46):
    g.add("body", "royal", box((0, FACE + 0.0050 + i * 0.0030, 0.0655), (0.0062, 0.0011, 0.0006)))
# Ramp front sight with a red face.
ramp = prism([(MUZZLE - 0.0300, 0.0650), (MUZZLE - 0.0035, 0.0650), (MUZZLE - 0.0070, SIGHT - 0.0004), (MUZZLE - 0.0100, SIGHT)], 0.0016)
part("body", "royal", ramp, 0.0003)
a, b = Vector((0, MUZZLE - 0.0262, 0.0670)), Vector((0, MUZZLE - 0.0122, 0.0749))
g.add("body", "red_insert", sweep([a, b], flat_section(0.0031, 0.0006), up=(1, 0, 0)))
for s in (-1, 1):
    g.add("body", "steel_grey", mark("COLT TYPE  .357 MAGNUM CTG" if s < 0 else "No K 30812", (s * 0.01002, 0.118, BORE + 0.0005), 0.0052, s))

# Adjustable rear sight on the top strap.
bed = prism([(-0.0300, 0.0605), (0.0100, 0.0640), (0.0100, 0.0668), (-0.0230, 0.0690), (-0.0300, 0.0690)], 0.0058)
part("body", "royal", bed, 0.0006)
blade = box((0, -0.0280, SIGHT - 0.0042), (0.0160, 0.0036, 0.0084))
cut(blade, box((0, -0.028, SIGHT + 0.0010), (0.0044, 0.02, 0.0090)))
part("body", "royal", blade, 0.0004, 2)
g.add("body", "steel_grey", screw((0.0058, -0.0170, 0.0650), (1, 0, 0), 0.0022, 0.0008, "slot"), screw((0, -0.0050, 0.0668), (0, 0, 1), 0.0024, 0.0004, "slot"))

# ---------------------------------------------------------------- cylinder: fluted forward of the stop notches
cylinder = lathe((0, CYL_BACK, AXIS), (0, CYL_FRONT, AXIS), [(0, CYL_R - 0.0016), (0.0016, CYL_R), (CYL_FRONT - CYL_BACK - 0.0014, CYL_R), (CYL_FRONT - CYL_BACK, CYL_R - 0.0014)], 48)
cutters = []
for i in range(6):
    x, z = round_at(60 + 60 * i, CYL_R + 0.0030)
    cutters.append(lathe((x, 0.0100, z), (x, 0.06, z), [(0, 0.0008), (0.0018, 0.0042), (0.0045, 0.0060), (0.05, 0.0060)], 20))
    x, z = round_at(90 + 60 * i, 0.0130)
    cutters.append(rod((x, CYL_BACK - 0.005, z), (x, CYL_FRONT + 0.005, z), 0.0049, n=18))
cut(cylinder, *cutters)
notches = []
for i in range(6):
    x, z = round_at(90 + 60 * i, CYL_R)
    notches.append(box((x, 0.0050, z), (0.0030, 0.0058, 0.0016), (0, -60 * i, 0)))
cut(cylinder, *notches)
part("cylinder", "royal", cylinder, 0.0005)
for i in range(6):
    x, z = round_at(90 + 60 * i, 0.0130)
    part("cylinder", "brass", lathe((x, CYL_BACK + 0.0030, z), (x, CYL_BACK - 0.0012, z), [(0, 0.0047), (0.0030, 0.0047), (0.0030, 0.0055), (0.0042, 0.0055)], 18), 0.0002)
    g.add("cylinder", "steel_grey", rod((x, CYL_BACK - 0.0010, z), (x, CYL_BACK - 0.0015, z), 0.0019, n=12))
    g.add("cylinder", "dark", rod((x, CYL_FRONT - 0.0090, z), (x, CYL_FRONT - 0.0080, z), 0.0050, n=16))
# Ratchet at the back, the collar and ejector rod in front.
part("cylinder", "steel_grey", knob((0, CYL_BACK - 0.0022, AXIS), (0, CYL_BACK + 0.001, AXIS), 0.0062, 6, 0.0016), 0.0002)
part("cylinder", "royal", rod((0, CYL_FRONT - 0.001, AXIS), (0, FACE + 0.0060, AXIS), 0.0064, n=24), 0.0005)
part("cylinder", "steel_grey", rod((0, FACE + 0.005, AXIS), (0, FACE + 0.085, AXIS), 0.0027, n=14), 0.0003)

# ---------------------------------------------------------------- hammer with a wide checkered spur, trigger and guard
hammer = prism([(-0.0300, 0.0280), (-0.0245, 0.0400), (-0.0245, 0.0530), (-0.0300, 0.0590), (-0.0370, 0.0605), (-0.0460, 0.0650), (-0.0570, 0.0668),
                (-0.0590, 0.0635), (-0.0520, 0.0605), (-0.0440, 0.0555), (-0.0420, 0.0450), (-0.0400, 0.0300)], 0.0036)
part("hammer", "steel_grey", hammer, 0.0006)
part("hammer", "part_checker", prism([(-0.0450, 0.0640), (-0.0575, 0.0662), (-0.0590, 0.0643), (-0.0578, 0.0625), (-0.0460, 0.0622)], 0.0058), 0.0008, 2)
part("trigger", "steel_grey", trigger(0.0, 0.0090, -0.0180, 0.0042), 0.0012, 2)
path = smooth_path([(0.0340, 0.0050), (0.0355, -0.0120), (0.0290, -0.0245), (0.0140, -0.0290), (-0.0040, -0.0280), (-0.0160, -0.0220), (-0.0270, -0.0090)], 6)
part("body", "royal", sweep([(0, y, z) for y, z in path], flat_section(0.0100, 0.0038)), 0.0014, 2)
g.add("body", "dark", box((0, -0.0010, 0.0020), (0.0090, 0.0260, 0.0020)))

# ---------------------------------------------------------------- walnut grips
rows = [(0.0140, -0.0345, -0.0435, 0.0094), (0.0040, -0.0265, -0.0505, 0.0118), (-0.0100, -0.0235, -0.0555, 0.0140), (-0.0260, -0.0305, -0.0650, 0.0156),
        (-0.0450, -0.0345, -0.0740, 0.0168), (-0.0650, -0.0400, -0.0830, 0.0176), (-0.0830, -0.0450, -0.0915, 0.0174), (-0.0880, -0.0480, -0.0930, 0.0158)]
part("body", "walnut", upright(rows, 2.6), 0.0014, 2, 45)
for s in (-1, 1):
    field = [(-0.0340, -0.0240), (-0.0440, -0.0180), (-0.0600, -0.0340), (-0.0740, -0.0620), (-0.0810, -0.0800), (-0.0560, -0.0810), (-0.0470, -0.0600), (-0.0385, -0.0420)]
    shell = upright([(z, f, b, h + 0.0006) for z, f, b, h in rows], 2.6)
    keep = flank([(y, z) for y, z in field], s, 0.004, 0.05)
    patch = kit._combine(shell, (keep,), "INTERSECT")
    g.add("body", "walnut_checker", patch)
    y, z = -0.0410, -0.0045
    g.add("body", "brass", stud((s * 0.0132, y, z), s, 0.0058, 0.0004, 24))
    g.add("body", "royal", lathe((s * 0.0138, y, z), (s * 0.0150, y, z), [(0, 0.0044), (0.0005, 0.0042), (0.0005, 0.0030), (0, 0.0030)], 24))
    g.add("body", "royal", stud((s * 0.0138, y, z), s, 0.0014, 0.0003, 12))
g.add("body", "steel_grey", screw((-0.0172, -0.0600, -0.0440), (-1, 0, 0), 0.0034, 0.0004, "slot"))

cartridge(g, "round", (0, 0, 0), ".357")

for name, at in {"sight_rear": (0, -0.0280, SIGHT), "sight_front": (0, MUZZLE - 0.0090, SIGHT), "muzzle": (0, MUZZLE + 0.001, BORE),
                 "grip": (0, -0.050, -0.033), "guard": (0, -0.040, -0.052), "load_point": (0, 0.0170, AXIS), "handle": (0, -0.050, 0.064),
                 "trigger_pivot": (0, -0.002, 0.014), "hinge_hammer": (0, -0.0320, 0.0330), "hinge_cylinder": (0, 0.0170, AXIS),
                 "hinge_crane": (0, 0.0170, AXIS - 0.0260)}.items():
    g.point(name, at)
g.finish(1024, hold="PISTOL", feed="CYLINDER", chamber="NONE", locks_open=False, bolt_travel=0.0,
         eye_relief=0.33, grip_lean=20, guard_half=0.017, flash=0.8, brass=1)
