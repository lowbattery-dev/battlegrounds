"""Makarov PM: blued blowback pistol, one-piece red-brown bakelite grip, slide safety, ring hammer. 0.161 m long."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _pistol import *

# Real gun, in metres: 0.161 overall, 0.093 barrel, 0.127 tall, 0.029 across the grip, sights 0.130 apart,
# 8 rounds of 9x18, grip raked about 15 degrees.
BORE = 0.0270
SIGHT = 0.0468
MUZZLE = 0.0950
SLIDE_BACK = -0.0555
HALF = 0.0108
LOW = 0.0140
TOP = 0.0405

g = Pistol("makarov")
surface("plum", "bakelite", base=(0.165, 0.040, 0.017), wear=0.35, rough=(0.20, 0.38))
surface("plum_checker", "plum", pattern="checker", pitch=0.0023, wear=0.1)
surface("blued", "steel", base=(0.085, 0.090, 0.104), rough=(0.24, 0.46), wear=0.55, worn=(0.33, 0.33, 0.35))


def part(name, surface_name, obj, width=0.0006, segments=1, angle=32):
    g.add(name, surface_name, bevel(obj, width, segments, angle))


# ---------------------------------------------------------------- slide
slide = along([(SLIDE_BACK, HALF - 0.0006, LOW, TOP - 0.0012, 0.0100), (SLIDE_BACK + 0.0030, HALF, LOW, TOP, 0.0108), (MUZZLE - 0.0050, HALF, LOW, TOP, 0.0108),
               (MUZZLE - 0.0006, HALF - 0.0014, LOW + 0.0022, TOP - 0.0016, 0.0100)])
cut(slide, rod((0, -0.004, BORE), (0, 0.12, BORE), 0.0083, n=28))
cut(slide, box((0, 0.0150, BORE), (0.0170, 0.0360, 0.0190)), box((0.0125, 0.0140, 0.0440), (0.0220, 0.0320, 0.0240)))
grooves(slide, [-0.0185 - i * 0.0024 for i in range(11)], 0.0270, HALF, 0.0220, 0.0011, 0.0007)
# The step along each side and the hammer's slot at the back.
for s in (-1, 1):
    cut(slide, box((s * HALF, 0.040, LOW + 0.0050), (0.0010, 0.110, 0.0009)))
cut(slide, box((0, SLIDE_BACK, 0.0230), (0.0086, 0.0110, 0.0200)))
part("bolt", "blued", slide, 0.0009, 2)
g.add("bolt", "dark", box((0, SLIDE_BACK + 0.0060, 0.0225), (0.0084, 0.0006, 0.0180)))
part("bolt", "steel_grey", box((HALF - 0.0001, -0.0090, 0.0315), (0.0008, 0.0140, 0.0036)), 0.0003)
# The matted rib along the top, with its fine lines.
rib = box((0, 0.0520, TOP + 0.0002), (0.0072, 0.0640, 0.0010))
cut(rib, *[box((x, 0.052, TOP + 0.0007), (0.0006, 0.070, 0.0006)) for x in (-0.0022, -0.0008, 0.0008, 0.0022)])
part("bolt", "blued", rib, 0.0002)
# Sights: a notched blade in a dovetail, and a ramp at the muzzle.
rear = prism([(-0.0485, TOP - 0.002), (-0.0370, TOP - 0.002), (-0.0410, SIGHT), (-0.0485, SIGHT)], 0.0068)
cut(rear, box((0, -0.045, SIGHT + 0.0008), (0.0042, 0.030, 0.0084)))
part("bolt", "blued", rear, 0.0004, 2)
part("bolt", "blued", prism([(0.0760, TOP - 0.001), (0.0895, TOP - 0.001), (0.0865, SIGHT - 0.0006), (0.0850, SIGHT), (0.0825, SIGHT)], 0.0016), 0.0003)

# Safety: a hub on the left, a short lever with a ridged pad standing back and up.
part("bolt", "blued", stud((-HALF - 0.0004, -0.0400, 0.0262), -1, 0.0056, 0.0018, 24), 0.0004)
flag = [(-0.0420, 0.0235), (-0.0368, 0.0262), (-0.0400, 0.0310), (-0.0440, 0.0372), (-0.0515, 0.0388), (-0.0535, 0.0345), (-0.0475, 0.0315), (-0.0455, 0.0252)]
part("bolt", "blued", flank(flag, -1, HALF - 0.0002, HALF + 0.0030), 0.0008, 2)
for i in range(4):
    part("bolt", "steel_grey", box((-HALF - 0.0031, -0.0505 + i * 0.0022, 0.0352 - i * 0.0004), (0.0008, 0.0010, 0.0058), (30, 0, 0)), 0.0002)
part("bolt", "steel_grey", stud((-HALF - 0.0020, -0.0400, 0.0262), -1, 0.0026, 0.0006), 0.0002)
# The safety's mark: a red dot shows when it is off.
g.add("bolt", "red_paint", stud((-HALF - 0.0007, -0.0372, 0.0335), -1, 0.0012, 0.0001, 10))
g.add("bolt", "steel_grey", mark("MAK  9x18   KA 7316", (-HALF - 0.00005, 0.038, 0.0300), 0.0048))

# ---------------------------------------------------------------- barrel, fixed to the frame, inside its spring
barrel = lathe((0, -0.0040, BORE), (0, MUZZLE, BORE), [(0, 0.0064), (MUZZLE + 0.0032, 0.0064), (MUZZLE + 0.0040, 0.0058), (MUZZLE + 0.0040, 0.0047), (MUZZLE - 0.014, 0.0047)], 28)
part("body", "steel_grey", barrel, 0.0003, 1, 40)
g.add("body", "dark", rod((0, 0.070, BORE), (0, MUZZLE - 0.0100, BORE), 0.0046, n=20))
g.add("body", "steel_grey", spring((0, 0.036, BORE), (0, MUZZLE - 0.004, BORE), 0.0072, 0.0008, 9))
part("body", "bright", lathe((0, -0.0040, BORE), (0, 0.0330, BORE), [(0, 0.0079), (0.033, 0.0079), (0.037, 0.0067)], 24), 0.0004, 1, 40)

# ---------------------------------------------------------------- frame and trigger guard
frame = prism([(-0.0560, 0.0140), (0.0600, 0.0140), (0.0600, 0.0105), (0.0500, 0.0030), (0.0200, 0.0020), (-0.0150, 0.0010), (-0.0220, -0.0080), (-0.0520, -0.0060), (-0.0575, 0.0070)], 0.0092)
part("body", "blued", frame, 0.0012, 2)
strap = upright([(0.0030, -0.0155, -0.0340, 0.0082), (-0.0200, -0.0210, -0.0390, 0.0082), (-0.0420, -0.0270, -0.0450, 0.0082), (-0.0600, -0.0318, -0.0500, 0.0082), (-0.0750, -0.0358, -0.0540, 0.0082)])
part("body", "blued", strap, 0.0008)
# The guard is one thick bow that drops from the front of the frame.
path = smooth_path([(0.0445, 0.0075), (0.0405, -0.0080), (0.0325, -0.0190), (0.0180, -0.0225), (0.0000, -0.0215), (-0.0120, -0.0195), (-0.0230, -0.0150)], 6)
part("body", "blued", sweep([(0, y, z) for y, z in path], flat_section(0.0095, 0.0036)), 0.0012, 2)
g.add("body", "dark", box((0, -0.0010, 0.0017), (0.0080, 0.0240, 0.0016)))
part("trigger", "blued", trigger(0.0, 0.0060, -0.0145, 0.0030), 0.0006)
for s in (-1, 1):
    part("body", "steel_grey", stud((s * 0.0090, -0.0020, 0.0092), s, 0.0022, 0.0006), 0.0002)
    part("body", "steel_grey", stud((s * 0.0090, -0.0480, 0.0075), s, 0.0020, 0.0005), 0.0002)
    part("body", "steel_grey", stud((s * 0.0090, 0.0420, 0.0080), s, 0.0024, 0.0004), 0.0002)
# Slide stop lever on the left, with its ridged tab.
stop = [(-0.0440, 0.0105), (-0.0425, 0.0150), (-0.0315, 0.0150), (-0.0300, 0.0120), (-0.0130, 0.0108), (-0.0130, 0.0078), (-0.0400, 0.0072)]
part("body", "blued", flank(stop, -1, 0.0090, 0.0118), 0.0006)
for i in range(4):
    part("body", "steel_grey", box((-0.0119, -0.0410 + i * 0.0028, 0.0128), (0.0009, 0.0012, 0.0040)), 0.0002)

# ---------------------------------------------------------------- one-piece grip, wrapping the back
grip_shell = upright([(0.0060, -0.0270, -0.0545, 0.0098), (-0.0050, -0.0215, -0.0580, 0.0128), (-0.0180, -0.0235, -0.0630, 0.0142), (-0.0350, -0.0285, -0.0705, 0.0146),
                      (-0.0520, -0.0330, -0.0765, 0.0146), (-0.0660, -0.0370, -0.0800, 0.0144), (-0.0752, -0.0390, -0.0825, 0.0140)], 3.4)
# The left side has the slot for the sling.
cut(grip_shell, bevel(box((-0.0145, -0.0690, -0.0560), (0.0080, 0.0050, 0.0170), (-15, 0, 0)), 0.0020, 3))
part("body", "plum", grip_shell, 0.0010, 2, 45)
g.add("body", "dark", box((-0.0100, -0.0690, -0.0560), (0.0010, 0.0050, 0.0160), (-15, 0, 0)))
axis = lambda t: (-0.0420 - 0.259 * t, -0.006 - 0.966 * t)
across = lambda t, f: (axis(t)[0] + 0.966 * f, axis(t)[1] - 0.259 * f)
field = [across(0.0240, 0.0140), across(0.0690, 0.0148), across(0.0705, -0.0130), across(0.0450, -0.0165), across(0.0240, -0.0170)]
for s in (-1, 1):
    part("body", "plum_checker", flank(field, s, 0.0120, 0.0149), 0.0005)
    # A round boss of our own near the top, and the grip's screw on the back.
    y, z = axis(0.0145)
    x = s * 0.0139
    part("body", "plum", stud((x, y, z), s, 0.0078, 0.0006, 28), 0.0003)
    ring = lathe((x + s * 0.0012, y, z), (x + s * 0.0024, y, z), [(0, 0.0056), (0.0006, 0.0052), (0.0006, 0.0038), (0, 0.0038)], 28)
    g.add("body", "plum", ring)
    part("body", "plum", stud((x + s * 0.0010, y, z), s, 0.0016, 0.0004, 14), 0.0002)
g.add("body", "steel", screw((0, -0.0745, -0.0405), (0, -0.966, 0.259), 0.0034, 0.0008))
# The catch for the magazine, at the heel.
part("body", "blued", prism([(-0.0800, -0.0720), (-0.0843, -0.0735), (-0.0848, -0.0798), (-0.0805, -0.0806), (-0.0760, -0.0760)], 0.0058), 0.0008, 2)
for i in range(3):
    part("body", "steel_grey", box((0, -0.0849, -0.0752 - i * 0.0017), (0.0096, 0.0009, 0.0007)), 0.0002)

# ---------------------------------------------------------------- hammer with a ring, cocked
ring = arc((-0.0632, 0.0278), 0.0072, 20, 250, 16)
hammer = prism([(-0.0520, 0.0105), (-0.0522, 0.0215), (-0.0560, 0.0262)] + ring + [(-0.0618, 0.0150), (-0.0580, 0.0085)], 0.0034)
cut(hammer, rod((-0.01, -0.0635, 0.0282), (0.01, -0.0635, 0.0282), 0.0032, n=20))
part("hammer", "blued", hammer, 0.0006, 2)

# ---------------------------------------------------------------- magazine
pistol_magazine(g, (-0.0300, 0.0030), (-0.0520, -0.0775), 0.0056, 0.0128, "9x18", floor=0.0055, lip=0.0016)
part("magazine", "blued", prism([(-0.0440, -0.0780), (-0.0355, -0.0792), (-0.0345, -0.0826), (-0.0450, -0.0830)], 0.0060), 0.0012, 2)

for name, at in {"sight_rear": (0, -0.0485, SIGHT), "sight_front": (0, 0.0830, SIGHT), "muzzle": (0, MUZZLE + 0.001, BORE), "port": (0.011, 0.013, 0.038),
                 "handle": (0, -0.032, 0.038), "grip": (0, -0.047, -0.032), "guard": (0, -0.032, -0.042), "load_point": (0, -0.054, -0.084),
                 "trigger_pivot": (0, -0.003, 0.009), "hinge_hammer": (0, -0.0555, 0.0120)}.items():
    g.point(name, at)
g.finish(1024, hold="PISTOL", feed="GRIP", chamber="THUMB", handle_pull=(0, -0.038, 0), load_way=(0, -0.259, -0.966),
         bolt_travel=0.038, locks_open=True, eye_relief=0.33, grip_lean=15, guard_half=0.0145, flash=0.45, brass=1)
