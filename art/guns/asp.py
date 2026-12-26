"""ASP: a smoothed-down compact 9 mm, clear grips that show the rounds, hooked guard, a trench sight. 0.173 m, matt black."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _pistol import *

# Real gun, in metres: 0.173 overall, 0.083 barrel, 0.117 tall, slide 0.022 wide, 0.028 across the grips,
# 7 rounds of 9 mm, grip raked about 15 degrees. The top carries a long open trough instead of sights.
BORE = 0.0285
SIGHT = 0.0508
MUZZLE = 0.0960
SLIDE_BACK = -0.0560
HALF = 0.0108
LOW = 0.0155
TOP = 0.0420

g = Pistol("asp")
surface("teflon", "steel", base=(0.040, 0.041, 0.044), rough=(0.40, 0.56), metal=0.55, wear=0.35, worn=(0.24, 0.24, 0.25))
surface("smoke", "polymer", base=(0.135, 0.145, 0.150), rough=(0.08, 0.20), wear=0.5, worn=(0.30, 0.31, 0.32), bump=0.05)
surface("sight_yellow", "white_paint", base=(0.85, 0.55, 0.05), wear=0.0)


def part(name, surface_name, obj, width=0.0006, segments=1, angle=32):
    g.add(name, surface_name, bevel(obj, width, segments, angle))


# ---------------------------------------------------------------- slide, every edge melted away
slide = along([(SLIDE_BACK, HALF - 0.0016, LOW, TOP - 0.0025, 0.0095), (SLIDE_BACK + 0.0050, HALF, LOW, TOP, 0.0108), (MUZZLE - 0.0120, HALF, LOW, TOP, 0.0108),
               (MUZZLE - 0.0040, HALF - 0.0010, LOW + 0.0012, TOP - 0.0012, 0.0110), (MUZZLE, HALF - 0.0030, LOW + 0.0040, TOP - 0.0040, 0.0095)])
cut(slide, rod((0, -0.004, BORE), (0, 0.15, BORE), 0.0078, n=28))
cut(slide, box((0, 0.0140, BORE), (0.0164, 0.0350, 0.0190)), box((0.0125, 0.0130, 0.0455), (0.0222, 0.0310, 0.0240)))
grooves(slide, [-0.0225 - i * 0.0032 for i in range(9)], 0.0285, HALF, 0.0210, 0.0014, 0.0009, -8)
part("bolt", "teflon", slide, 0.0018, 3)
part("bolt", "steel_grey", box((HALF - 0.0001, -0.0090, 0.0345), (0.0008, 0.0140, 0.0034)), 0.0003)
g.add("bolt", "dark", box((0, SLIDE_BACK - 0.00005, 0.0270), (0.0085, 0.0004, 0.0150)))
part("bolt", "steel_grey", stud((-HALF + 0.0002, 0.0650, 0.0250), -1, 0.0016, 0.0002), 0.0001)
g.add("bolt", "steel_grey", mark("ASP  9 mm   No 0293", (-HALF - 0.00005, 0.042, 0.0310), 0.0046))

# The trough: two walls that open out as they rise, painted yellow inside, with a bead at the far end.
def wall(side, y0, y1, high0, high1):
    rows = []
    for y, high in ((y0, high0), (y1, high1)):
        rows.append([(side * x, y, z) for x, z in ((0.0034, TOP - 0.0012), (0.0082, TOP - 0.0012), (0.0074, high), (0.0054, high))])
    return loft(rows)

for s in (-1, 1):
    part("bolt", "teflon", wall(s, -0.0470, -0.0300, SIGHT - 0.0012, SIGHT - 0.0012), 0.0006)
    part("bolt", "teflon", wall(s, -0.0300, 0.0560, SIGHT - 0.0034, SIGHT - 0.0040), 0.0005)
    part("bolt", "teflon", wall(s, 0.0560, 0.0770, SIGHT - 0.0040, TOP + 0.0006), 0.0004)
    g.add("bolt", "sight_yellow", loft([[(s * (x - 0.00012), y, z) for x, z in ((0.0036, TOP + 0.0006), (0.0051, SIGHT - 0.0050), (0.0054, SIGHT - 0.0050), (0.0039, TOP + 0.0006))] for y in (-0.0280, 0.0540)]))
part("bolt", "teflon", prism([(0.0560, TOP - 0.001), (0.0660, TOP - 0.001), (0.0625, SIGHT - 0.0008), (0.0600, SIGHT)], 0.0011), 0.0002)
g.add("bolt", "sight_yellow", box((0, 0.0593, SIGHT - 0.0019), (0.0018, 0.0006, 0.0026)))

# The safety lever of the slide, on the left near the back.
part("bolt", "teflon", stud((-HALF, -0.0405, 0.0300), -1, 0.0054, 0.0014, 22), 0.0004)
lever = [(-0.0420, 0.0275), (-0.0395, 0.0335), (-0.0300, 0.0350), (-0.0225, 0.0335), (-0.0230, 0.0295), (-0.0320, 0.0290), (-0.0380, 0.0262)]
part("bolt", "teflon", flank(lever, -1, HALF - 0.0002, HALF + 0.0030), 0.0012, 2)
for i in range(3):
    part("bolt", "steel_grey", box((-HALF - 0.0030, -0.0285 + i * 0.0022, 0.0320), (0.0008, 0.0010, 0.0036)), 0.0002)
g.add("bolt", "red_paint", stud((-HALF - 0.0006, -0.0320, 0.0372), -1, 0.0012, 0.0001, 10))

# ---------------------------------------------------------------- barrel
barrel = lathe((0, -0.0040, BORE), (0, MUZZLE + 0.0005, BORE), [(0, 0.0064), (MUZZLE + 0.0026, 0.0068), (MUZZLE + 0.0045, 0.0060), (MUZZLE + 0.0045, 0.0047), (MUZZLE - 0.012, 0.0047)], 28)
part("body", "steel_grey", barrel, 0.0003, 1, 40)
g.add("body", "dark", rod((0, 0.072, BORE), (0, MUZZLE - 0.0080, BORE), 0.0046, n=20))
part("body", "bright", along([(-0.0040, 0.0079, 0.0215, 0.0405, 0.0078), (0.0285, 0.0079, 0.0215, 0.0405, 0.0078), (0.0340, 0.0060, 0.0230, 0.0348, 0.0058)]), 0.0005, 2)

# ---------------------------------------------------------------- frame, with the window the rounds show through
axis = lambda t: (-0.0385 - 0.259 * t, -0.008 - 0.966 * t)
across = lambda t, f: (axis(t)[0] + 0.966 * f, axis(t)[1] - 0.259 * f)
window = [across(0.0110, 0.0105), across(0.0600, 0.0105), across(0.0630, -0.0095), across(0.0150, -0.0110)]

frame = prism([(-0.0555, LOW), (0.0720, LOW), (0.0700, 0.0100), (0.0520, 0.0055), (0.0180, 0.0050), (-0.0140, 0.0035), (-0.0200, -0.0070), (-0.0520, -0.0050), (-0.0575, 0.0080)], 0.0093)
part("body", "teflon", frame, 0.0024, 2)
grip_frame = upright([(0.0050, -0.0150, -0.0550, 0.0096), (-0.0120, -0.0195, -0.0570, 0.0096), (-0.0300, -0.0240, -0.0630, 0.0096),
                      (-0.0500, -0.0295, -0.0700, 0.0096), (-0.0680, -0.0345, -0.0740, 0.0096), (-0.0755, -0.0368, -0.0750, 0.0096)], 3.6)
cut(grip_frame, flank(window, -1, -0.03, 0.03))
part("body", "teflon", grip_frame, 0.0010, 2)
tang = prism(smooth_path([(-0.0530, 0.0150), (-0.0640, 0.0125), (-0.0715, 0.0085)], 4) + smooth_path([(-0.0680, 0.0058), (-0.0590, 0.0040), (-0.0545, -0.0090), (-0.0500, 0.0060)], 4), 0.0066)
part("body", "teflon", tang, 0.0024, 2)

# The clear panels: a moulded rim round the window, a screw top and bottom.
panel = [across(-0.0060, 0.0030), across(0.0060, 0.0155), across(0.0680, 0.0160), across(0.0690, -0.0165), across(0.0350, -0.0185), across(0.0050, -0.0170), across(-0.0070, -0.0100)]
for s in (-1, 1):
    plate = flank(panel, s, 0.0092, 0.0140)
    cut(plate, flank(window, s, 0.0, 0.03))
    part("body", "smoke", plate, 0.0016, 2)
    for t in (0.0035, 0.0665):
        y, z = axis(t)
        g.add("body", "steel_grey", screw((s * 0.0139, y, z), (s, 0, 0), 0.0029, 0.0007, "hex"))

# ---------------------------------------------------------------- controls
path = smooth_path([(0.0410, 0.0075), (0.0385, -0.0060), (0.0390, -0.0170), (0.0455, -0.0250), (0.0360, -0.0262), (0.0190, -0.0245), (0.0000, -0.0232), (-0.0110, -0.0205), (-0.0215, -0.0150)], 5)
part("body", "teflon", sweep([(0, y, z) for y, z in path], flat_section(0.0095, 0.0036)), 0.0013, 2)
g.add("body", "dark", box((0, -0.0010, 0.0036), (0.0080, 0.0240, 0.0018)))
part("trigger", "teflon", trigger(0.0, 0.0080, -0.0150, 0.0030), 0.0008, 2)
part("body", "park_checker", stud((-0.0092, -0.0215, -0.0060), -1, 0.0045, 0.0018, 22), 0.0004)
part("body", "steel_grey", stud((0.0090, -0.0215, -0.0060), 1, 0.0030, 0.0005), 0.0002)
stop = [(-0.0250, 0.0115), (-0.0235, 0.0162), (-0.0110, 0.0160), (0.0100, 0.0135), (0.0150, 0.0100), (0.0115, 0.0075), (-0.0060, 0.0095), (-0.0220, 0.0085)]
part("body", "teflon", flank(stop, -1, 0.0092, 0.0118), 0.0008, 2)
for i in range(4):
    part("body", "steel_grey", box((-0.0118, -0.0220 + i * 0.0026, 0.0137), (0.0009, 0.0011, 0.0040)), 0.0002)
part("body", "steel_grey", stud((-0.0117, 0.0085, 0.0105), -1, 0.0027, 0.0007), 0.0002)
for s in (-1, 1):
    part("body", "steel_grey", stud((s * 0.0092, -0.0470, 0.0080), s, 0.0021, 0.0004), 0.0002)
    part("body", "steel_grey", stud((s * 0.0092, 0.0440, 0.0105), s, 0.0019, 0.0003), 0.0002)

# ---------------------------------------------------------------- hammer, its spur bobbed to a rounded nub
hammer = prism([(-0.0560, 0.0120), (-0.0562, 0.0230), (-0.0580, 0.0285)] + arc((-0.0620, 0.0270), 0.0048, 60, 240, 10) + [(-0.0650, 0.0170), (-0.0610, 0.0105)], 0.0036)
cut(hammer, rod((-0.01, -0.0618, 0.0262), (0.01, -0.0618, 0.0262), 0.0019, n=14))
part("hammer", "steel_grey", hammer, 0.0009, 2)

# ---------------------------------------------------------------- magazine: slotted, so the rounds show
pistol_magazine(g, (-0.0300, 0.0030), (-0.0505, -0.0760), 0.0050, 0.0140, "9mm", floor=0.0065, lip=0.0042)
for i in range(5):
    y, z = axis(0.0180 + i * 0.0100)
    for x in (-0.0031, 0.0031):
        y0, z0 = y - 0.0140, z - 0.0022
        g.add("magazine", "brass", lathe((x, y0, z0), (x, y0 + 1, z0), [(0, 0.0046), (0.0012, 0.0050), (0.0020, 0.0042), (0.0032, 0.0042), (0.0038, 0.0050), (0.0192, 0.0048)], 12))
        g.add("magazine", "copper", lathe((x, y0 + 0.0190, z0), (x, y0 + 1, z0), [(0, 0.0045), (0.0060, 0.0040), (0.0100, 0.0018)], 12))

for name, at in {"sight_rear": (0, -0.0470, SIGHT), "sight_front": (0, 0.0600, SIGHT), "muzzle": (0, MUZZLE + 0.001, BORE), "port": (0.011, 0.012, 0.039),
                 "handle": (0, -0.036, 0.040), "grip": (0, -0.046, -0.032), "guard": (0, -0.031, -0.042), "load_point": (0, -0.0525, -0.0825),
                 "trigger_pivot": (0, -0.003, 0.010), "hinge_hammer": (0, -0.0590, 0.0140)}.items():
    g.point(name, at)
g.finish(1024, hold="PISTOL", feed="GRIP", chamber="THUMB", handle_pull=(0, -0.036, 0), load_way=(0, -0.259, -0.966),
         bolt_travel=0.036, locks_open=True, eye_relief=0.33, grip_lean=15, guard_half=0.014, flash=0.55, brass=1)
