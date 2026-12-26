"""CZ 75: steel 9 mm with the slide riding inside the frame rails, black checkered grips, spur-ring hammer. 0.206 m long."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _pistol import *

# Real gun, in metres: 0.206 overall, 0.120 barrel, 0.138 tall, slide 0.025 wide, 0.034 across the grips,
# sights 0.161 apart, grip raked about 18 degrees.
BORE = 0.0310
SIGHT = 0.0522
MUZZLE = 0.1240
SLIDE_BACK = -0.0600
HALF = 0.0103
RAIL = 0.0310          # the top of the frame rails: the slide shows only above this
FRAME_HALF = 0.0118
TOP = 0.0455

g = Pistol("cz75")
surface("blued", "steel", base=(0.080, 0.084, 0.092), rough=(0.28, 0.50), wear=0.55, worn=(0.34, 0.34, 0.36))
surface("grip_black", "polymer", pattern="checker", pitch=0.0023, wear=0.15, rough=(0.42, 0.62))


def part(name, surface_name, obj, width=0.0006, segments=1, angle=32):
    g.add(name, surface_name, bevel(obj, width, segments, angle))


# ---------------------------------------------------------------- slide: full width at the back, slim and round in front
slide = along([(SLIDE_BACK, HALF - 0.0005, 0.0200, TOP - 0.0012, 0.0095), (SLIDE_BACK + 0.0030, HALF, 0.0200, TOP, 0.0100), (0.0550, HALF, 0.0200, TOP, 0.0100),
               (0.0700, HALF - 0.0012, 0.0200, TOP - 0.0006, 0.0106), (MUZZLE - 0.0030, HALF - 0.0016, 0.0200, TOP - 0.0012, 0.0106),
               (MUZZLE, HALF - 0.0028, 0.0215, TOP - 0.0026, 0.0095)])
merge(slide, prism([(0.0934, 0.0205), (MUZZLE, 0.0218), (MUZZLE - 0.0010, 0.0150), (0.0934, 0.0140)], HALF - 0.0022))
cut(slide, rod((0, -0.004, BORE), (0, 0.15, BORE), 0.0076, n=28), rod((0, 0.080, 0.0200), (0, 0.15, 0.0200), 0.0052, n=20))
cut(slide, box((0, 0.0190, BORE), (0.0164, 0.0420, 0.0200)), box((0.0125, 0.0180, 0.0480), (0.0225, 0.0400, 0.0230)))
grooves(slide, [-0.0265 - i * 0.0028 for i in range(11)], 0.0400, HALF, 0.0160, 0.0013, 0.0008, -12)
part("bolt", "blued", slide, 0.0009, 2)
# Firing pin plate, extractor, and the line along the flank.
part("bolt", "steel_grey", lathe((0, SLIDE_BACK + 0.0010, BORE + 0.0040), (0, SLIDE_BACK - 0.0008, BORE + 0.0040), [(0, 0.0038), (0.0018, 0.0038), (0.0018, 0.0017), (0.0012, 0.0017)], 18), 0.0002)
part("bolt", "steel_grey", box((HALF - 0.0001, -0.0095, 0.0380), (0.0008, 0.0170, 0.0036)), 0.0003)
part("bolt", "steel_grey", box((HALF - 0.0002, 0.0420, 0.0360), (0.0007, 0.0030, 0.0030)), 0.0002)
g.add("bolt", "steel_grey", mark("CZ 75   9 LUGER", (-HALF + 0.0012 - 0.00005, 0.092, 0.0370), 0.0044))
g.add("bolt", "steel_grey", mark("B 4162", (-HALF - 0.00005, 0.042, 0.0370), 0.0044))
# Sights: notched rear blade in a dovetail, ramped front blade.
rear = prism([(-0.0535, TOP - 0.002), (-0.0390, TOP - 0.002), (-0.0445, SIGHT - 0.0006), (-0.0465, SIGHT), (-0.0535, SIGHT)], 0.0074)
cut(rear, box((0, -0.05, SIGHT + 0.0008), (0.0044, 0.030, 0.0086)))
part("bolt", "blued", rear, 0.0004, 2)
part("bolt", "blued", box((0, -0.0462, TOP - 0.0006), (0.0180, 0.0100, 0.0022)), 0.0004)
part("bolt", "blued", prism([(0.0990, TOP - 0.0020), (0.1190, TOP - 0.0022), (0.1155, SIGHT - 0.0006), (0.1135, SIGHT), (0.1105, SIGHT)], 0.0016), 0.0003)

# ---------------------------------------------------------------- barrel
barrel = lathe((0, -0.0040, BORE), (0, MUZZLE + 0.0006, BORE), [(0, 0.0066), (0.1270, 0.0070), (0.1286, 0.0062), (0.1286, 0.0047), (0.1140, 0.0047)], 28)
part("body", "steel_grey", barrel, 0.0003, 1, 40)
g.add("body", "dark", rod((0, 0.095, BORE), (0, MUZZLE - 0.010, BORE), 0.0046, n=20))
part("body", "bright", along([(-0.0040, 0.0079, 0.0235, 0.0435, 0.0078), (0.0360, 0.0079, 0.0235, 0.0435, 0.0078), (0.0420, 0.0060, 0.0245, 0.0372, 0.0058)]), 0.0005, 2)
part("body", "steel_grey", rod((0, 0.084, 0.0200), (0, MUZZLE - 0.0006, 0.0200), 0.0046, n=18), 0.0006)

# ---------------------------------------------------------------- frame: tall rails that cradle the slide
frame = prism([(-0.0610, RAIL), (0.0870, RAIL), (0.0930, 0.0270), (0.0930, 0.0150), (0.0880, 0.0075), (0.0500, 0.0060), (-0.0140, 0.0040), (-0.0210, -0.0070),
               (-0.0580, -0.0060), (-0.0640, 0.0110), (-0.0640, 0.0220)], FRAME_HALF)
# The inside of the frame is open between the rails, where the slide runs.
cut(frame, box((0, 0.020, 0.0355), (HALF * 2 + 0.0002, 0.175, 0.0310)))
# A long flat milled along the dust cover.
for s in (-1, 1):
    cut(frame, bevel(box((s * FRAME_HALF, 0.0560, 0.0170), (0.0022, 0.0600, 0.0085)), 0.0010, 2))
part("body", "blued", frame, 0.0014, 2)
for s in (-1, 1):
    part("body", "blued", flank([(-0.0560, 0.0245), (0.0860, 0.0245), (0.0890, 0.0262), (0.0860, RAIL - 0.0006), (-0.0560, RAIL - 0.0006)], s, FRAME_HALF - 0.0003, FRAME_HALF + 0.0007), 0.0003)
g.add("body", "dark", box((0, 0.012, 0.0199), (HALF * 2 - 0.0006, 0.135, 0.0004)))

grip_rows = [(0.0050, -0.0150, -0.0610, 0.0100), (-0.0120, -0.0205, -0.0605, 0.0100), (-0.0300, -0.0260, -0.0690, 0.0100), (-0.0500, -0.0320, -0.0800, 0.0100),
             (-0.0700, -0.0385, -0.0880, 0.0100), (-0.0860, -0.0440, -0.0925, 0.0100), (-0.0925, -0.0460, -0.0945, 0.0100)]
part("body", "blued", upright(grip_rows, 3.6), 0.0008)
# The long curved tang over the hand.
tang = prism(smooth_path([(-0.0560, 0.0230), (-0.0700, 0.0195), (-0.0805, 0.0160), (-0.0830, 0.0120)], 4) + smooth_path([(-0.0795, 0.0100), (-0.0680, 0.0090), (-0.0600, 0.0010), (-0.0580, -0.0130), (-0.0520, -0.0060), (-0.0500, 0.0120)], 4), 0.0074)
part("body", "blued", tang, 0.0026, 2)

# ---------------------------------------------------------------- black checkered grips, one screw a side
axis = lambda t: (-0.0410 - 0.309 * t, -0.010 - 0.951 * t)
across = lambda t, f: (axis(t)[0] + 0.951 * f, axis(t)[1] - 0.309 * f)
panel = [across(-0.0080, 0.0030), across(0.0060, 0.0170), across(0.0400, 0.0185), across(0.0830, 0.0190), across(0.0840, -0.0220), across(0.0600, -0.0245),
         across(0.0350, -0.0228), across(0.0120, -0.0165), across(-0.0090, -0.0130)]
for s in (-1, 1):
    part("body", "grip_black", flank(panel, s, 0.0096, 0.0166), 0.0036, 3)
    y, z = axis(0.038)
    part("body", "blued", stud((s * 0.0158, y, z), s, 0.0056, 0.0009, 24), 0.0003)
    g.add("body", "steel_grey", screw((s * 0.0170, y, z), (s, 0, 0), 0.0036, 0.0009, "slot"))

# ---------------------------------------------------------------- controls
path = smooth_path([(0.0480, 0.0085), (0.0420, -0.0030), (0.0410, -0.0150), (0.0455, -0.0235), (0.0380, -0.0265), (0.0200, -0.0262), (0.0000, -0.0252), (-0.0130, -0.0220), (-0.0240, -0.0170)], 5)
part("body", "blued", sweep([(0, y, z) for y, z in path], flat_section(0.0100, 0.0036)), 0.0011, 2)
g.add("body", "dark", box((0, -0.0010, 0.0046), (0.0080, 0.0250, 0.0018)))
part("trigger", "blued", trigger(0.0, 0.0090, -0.0165, 0.0032), 0.0006)
part("body", "park_checker", stud((-FRAME_HALF - 0.0002, -0.0230, -0.0080), -1, 0.0054, 0.0024, 24), 0.0005)
part("body", "steel_grey", stud((FRAME_HALF - 0.0004, -0.0230, -0.0080), 1, 0.0034, 0.0006), 0.0002)
# The long slide stop, its pin by the trigger.
stop = [(-0.0230, 0.0215), (-0.0215, 0.0275), (-0.0095, 0.0272), (0.0050, 0.0225), (0.0180, 0.0222), (0.0215, 0.0170), (0.0170, 0.0130), (0.0060, 0.0135), (-0.0080, 0.0185), (-0.0200, 0.0170)]
part("body", "blued", flank(stop, -1, FRAME_HALF, FRAME_HALF + 0.0030), 0.0007, 2)
for i in range(4):
    part("body", "steel_grey", box((-FRAME_HALF - 0.0031, -0.0200 + i * 0.0028, 0.0232), (0.0009, 0.0012, 0.0058), (-12, 0, 0)), 0.0002)
part("body", "steel_grey", stud((-FRAME_HALF - 0.0028, 0.0135, 0.0175), -1, 0.0030, 0.0008), 0.0002)
part("body", "steel_grey", stud((FRAME_HALF, 0.0135, 0.0175), 1, 0.0032, 0.0008), 0.0002)
# Thumb safety at the rear of the frame.
safety = [(-0.0615, 0.0165), (-0.0590, 0.0232), (-0.0510, 0.0245), (-0.0400, 0.0255), (-0.0330, 0.0240), (-0.0345, 0.0198), (-0.0470, 0.0195), (-0.0545, 0.0130), (-0.0600, 0.0130)]
part("body", "blued", flank(safety, -1, FRAME_HALF, FRAME_HALF + 0.0034), 0.0008, 2)
for i in range(4):
    part("body", "steel_grey", box((-FRAME_HALF - 0.0034, -0.0430 + i * 0.0027, 0.0228), (0.0010, 0.0012, 0.0040)), 0.0002)
part("body", "steel_grey", stud((-FRAME_HALF - 0.0032, -0.0555, 0.0178), -1, 0.0026, 0.0007), 0.0002)
g.add("body", "red_paint", stud((-FRAME_HALF - 0.0006, -0.0320, 0.0180), -1, 0.0013, 0.0001, 10))
for s in (-1, 1):
    part("body", "steel_grey", stud((s * FRAME_HALF, -0.0480, 0.0080), s, 0.0022, 0.0005), 0.0002)

# ---------------------------------------------------------------- hammer: a rounded spur with a hole
hammer = prism([(-0.0605, 0.0140), (-0.0610, 0.0250), (-0.0625, 0.0320)] + arc((-0.0752, 0.0338), 0.0064, 75, 285, 12) + [(-0.0700, 0.0262), (-0.0690, 0.0160), (-0.0650, 0.0125)], 0.0038)
cut(hammer, rod((-0.01, -0.0748, 0.0338), (0.01, -0.0748, 0.0338), 0.0029, n=18))
part("hammer", "steel_grey", hammer, 0.0008, 2)

# ---------------------------------------------------------------- magazine
pistol_magazine(g, (-0.0300, 0.0040), (-0.0622, -0.0945), 0.0064, 0.0160, "9mm", floor=0.0070, lip=0.0030)

for name, at in {"sight_rear": (0, -0.0535, SIGHT), "sight_front": (0, 0.1110, SIGHT), "muzzle": (0, MUZZLE + 0.001, BORE), "port": (0.011, 0.016, 0.043),
                 "handle": (0, -0.040, 0.043), "grip": (0, -0.052, -0.038), "guard": (0, -0.035, -0.048), "load_point": (0, -0.0645, -0.1015),
                 "trigger_pivot": (0, -0.003, 0.012), "hinge_hammer": (0, -0.0645, 0.0170)}.items():
    g.point(name, at)
g.finish(1024, hold="PISTOL", feed="GRIP", chamber="THUMB", handle_pull=(0, -0.045, 0), load_way=(0, -0.309, -0.951),
         bolt_travel=0.044, locks_open=True, eye_relief=0.33, grip_lean=18, guard_half=0.0165, flash=0.5, brass=1)
