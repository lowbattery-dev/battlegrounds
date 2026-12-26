"""M1911A1: parkerised .45 with walnut diamond grips, grip and thumb safeties, spur hammer. 0.216 m long."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _pistol import *

# Real gun, in metres: 0.216 overall, 0.127 barrel, 0.135 tall with magazine, slide 0.187 long and 0.0234 wide,
# 0.033 across the grips, grip raked 18 degrees, sights 0.165 apart, 7-round magazine.
BORE = 0.030
SIGHT = 0.0505
MUZZLE = 0.130
SLIDE_BACK = -0.057
SLIDE_HALF = 0.0117
SLIDE_LOW = 0.0172
SLIDE_TOP = 0.0440
FRAME_HALF = 0.0096

g = Pistol("m1911")


def part(name, surface, obj, width=0.0006, segments=1, angle=32):
    g.add(name, surface, bevel(obj, width, segments, angle))


# ---------------------------------------------------------------- slide
slide = along([(y, SLIDE_HALF, SLIDE_LOW, SLIDE_TOP, 0.0095) for y in (SLIDE_BACK, MUZZLE - 0.0015)])
# The housing of the recoil spring plug, below the front of the slide.
merge(slide, prism([(0.0880, 0.0185), (MUZZLE - 0.0015, 0.0185), (MUZZLE - 0.0015, 0.0085), (0.0890, 0.0085)], 0.0098),
      rod((0, 0.0885, 0.0140), (0, MUZZLE - 0.0015, 0.0140), 0.0092, n=28))
cut(slide, rod((0, -0.005, BORE), (0, 0.15, BORE), 0.0083, n=28), rod((0, 0.089, 0.0135), (0, 0.15, 0.0135), 0.0062, n=24))
cut(slide, box((0, 0.020, BORE), (0.0196, 0.050, 0.0225)))
# Ejection port on the right, lowered at the back as on the A1.
cut(slide, box((0.0140, 0.0195, 0.0480), (0.0240, 0.0440, 0.0260)))
# Notches the slide stop and the takedown sit in, and the flats cut beside the muzzle.
cut(slide, box((-SLIDE_HALF, 0.0145, SLIDE_LOW), (0.0030, 0.0085, 0.0075)), box((-SLIDE_HALF, -0.0130, SLIDE_LOW), (0.0022, 0.0100, 0.0055)))
grooves(slide, [-0.0245 - i * 0.00215 for i in range(14)], 0.0292, SLIDE_HALF, 0.0215, 0.0010, 0.0007, -4)
# A shallow seam round the firing pin plate at the back.
cut(slide, box((0, SLIDE_BACK, 0.0295), (0.0125, 0.0012, 0.0165)))
part("bolt", "park", slide, 0.0008, 2)
part("bolt", "steel_grey", box((0, SLIDE_BACK + 0.0004, 0.0295), (0.0105, 0.0010, 0.0150)), 0.0003, 1)
part("bolt", "steel_grey", lathe((0, SLIDE_BACK + 0.002, BORE), (0, SLIDE_BACK - 0.0008, BORE), [(0, 0.0030), (0.0028, 0.0030), (0.0028, 0.0017), (0.0022, 0.0017)], 18), 0.0002, 1)
# The extractor's tail above it, and the extractor beside the port.
part("bolt", "steel_grey", box((0.0058, SLIDE_BACK + 0.0003, 0.0335), (0.0034, 0.0012, 0.0044)), 0.0004, 1)
part("bolt", "steel_grey", box((SLIDE_HALF - 0.0001, -0.0125, 0.0335), (0.0008, 0.0190, 0.0034)), 0.0003, 1)

# Barrel bushing and recoil spring plug.
bushing = lathe((0, MUZZLE - 0.008, BORE), (0, MUZZLE + 0.0012, BORE), [(0, 0.0106), (0.0080, 0.0106), (0.0092, 0.0096), (0.0092, 0.0074), (0.0030, 0.0074)], 32)
part("bolt", "park", bushing, 0.0004, 1, 40)
part("bolt", "park", box((0, MUZZLE - 0.0040, BORE - 0.0110), (0.0090, 0.0090, 0.0072)), 0.0012, 2)
plug = lathe((0, MUZZLE - 0.010, 0.0135), (0, MUZZLE + 0.0006, 0.0135), [(0, 0.0059), (0.0094, 0.0059), (0.0106, 0.0048), (0.0106, 0.0030), (0.0096, 0.0026)], 24)
part("bolt", "steel_grey", plug, 0.0003, 1, 40)

# Sights: a rear blade in a dovetail and a short front blade, opened up so they read on a screen.
rear = prism([(-0.0490, SLIDE_TOP - 0.001), (-0.0355, SLIDE_TOP - 0.001), (-0.0400, SIGHT - 0.0012), (-0.0430, SIGHT), (-0.0490, SIGHT)], 0.0078)
cut(rear, box((0, -0.045, SIGHT + 0.0008), (0.0044, 0.030, 0.0088)))
part("bolt", "park", rear, 0.0004, 2)
part("bolt", "park", box((0, -0.0420, SLIDE_TOP - 0.0006), (0.0196, 0.0105, 0.0022)), 0.0004, 1)
front = prism([(0.1125, SLIDE_TOP - 0.001), (0.1240, SLIDE_TOP - 0.001), (0.1215, SIGHT - 0.0008), (0.1195, SIGHT), (0.1175, SIGHT)], 0.0016)
part("bolt", "park", front, 0.0003, 1)
# Our own markings.
g.add("bolt", "steel_grey", mark("MODEL OF 1911 A1  CAL .45", (-SLIDE_HALF - 0.00005, 0.052, 0.0305), 0.0048))
g.add("bolt", "steel_grey", mark("US ARMY", (-SLIDE_HALF - 0.00005, 0.058, 0.0234), 0.0038))

# ---------------------------------------------------------------- barrel
barrel = lathe((0, -0.0040, BORE), (0, MUZZLE + 0.0004, BORE), [(0, 0.0072), (0.1330, 0.0072), (0.1344, 0.0066), (0.1344, 0.0058), (0.1200, 0.0058)], 28)
part("body", "bright", barrel, 0.0003, 1, 40)
g.add("body", "dark", rod((0, 0.100, BORE), (0, 0.1190, BORE), 0.0057, n=24))
hood = along([(-0.0040, 0.0093, 0.0215, 0.0420, 0.0080), (0.0420, 0.0093, 0.0215, 0.0420, 0.0080), (0.0470, 0.0070, 0.0230, 0.0372, 0.0068)])
part("body", "bright", hood, 0.0005, 2)
part("body", "steel_grey", box((0, 0.0010, 0.0421), (0.0130, 0.0008, 0.0006)), 0.0002, 1)

# ---------------------------------------------------------------- frame
frame = prism([(-0.0600, 0.0170), (0.0878, 0.0170), (0.0878, 0.0095), (0.0855, 0.0055), (0.0400, 0.0050), (-0.0150, 0.0035), (-0.0200, -0.0060), (-0.0560, -0.0040), (-0.0600, 0.0080)], FRAME_HALF)
part("body", "park", frame, 0.0010, 2)
# Rails where the slide rides, and the seam of the dust cover.
for s in (-1, 1):
    part("body", "park", flank([(-0.0560, 0.0140), (0.0840, 0.0140), (0.0840, 0.0168), (-0.0560, 0.0168)], s, FRAME_HALF - 0.0002, FRAME_HALF + 0.0009), 0.0003, 1)
g.add("body", "dark", box((0, 0.0140, 0.0171), (0.0180, 0.130, 0.0004)))
grip_frame = upright([(0.0060, -0.0150, -0.0600, FRAME_HALF), (-0.0120, -0.0210, -0.0605, FRAME_HALF), (-0.0300, -0.0270, -0.0665, FRAME_HALF),
                      (-0.0500, -0.0330, -0.0755, FRAME_HALF), (-0.0700, -0.0395, -0.0825, FRAME_HALF), (-0.0860, -0.0445, -0.0860, FRAME_HALF)], 4.0)
part("body", "park", grip_frame, 0.0008)
# Checkered arched mainspring housing, pinned at the bottom, with the lanyard loop.
housing = loft([level(z, b + 0.0080, b - 0.0022, 0.0090, 3.0, 20) for z, b in ((-0.0260, -0.0640), (-0.0380, -0.0715), (-0.0500, -0.0773), (-0.0620, -0.0815), (-0.0740, -0.0841), (-0.0855, -0.0857))])
part("body", "park_checker", housing, 0.0006, 2)
for s in (-1, 1):
    g.add("body", "steel_grey", stud((s * 0.0094, -0.0790, -0.0790), s, 0.0022, 0.0008, 14))
part("body", "steel_grey", box((0, -0.0795, -0.0868), (0.0100, 0.0120, 0.0040)), 0.0012, 2)
g.add("body", "steel_grey", hoop((0, -0.0800, -0.0915), 0.0052, 0.0014, "y", 18, 6))

# Grip safety with its long tang.
tang = prism(smooth_path([(-0.0560, 0.0165), (-0.0650, 0.0140), (-0.0760, 0.0115), (-0.0795, 0.0075)], 4) + smooth_path([(-0.0765, 0.0050), (-0.0675, 0.0045), (-0.0630, -0.0030), (-0.0622, -0.0130),
             (-0.0660, -0.0260), (-0.0700, -0.0340), (-0.0640, -0.0345), (-0.0560, -0.0150), (-0.0520, 0.0040)], 4), 0.0062)
part("body", "park", tang, 0.0022, 2)

# ---------------------------------------------------------------- grips: walnut, checkered, smooth diamonds round the screws
axis = lambda t: (-0.0392 - 0.309 * t, -0.012 - 0.951 * t)          # (y, z) t metres down the grip
across = lambda t, f: (axis(t)[0] + 0.951 * f, axis(t)[1] - 0.309 * f)
panel = [across(-0.0075, 0.0040), across(0.0050, 0.0165), across(0.030, 0.0185), across(0.070, 0.0195), across(0.0705, -0.0185), across(0.040, -0.0195), across(0.006, -0.0165), across(-0.010, -0.0110)]
for s in (-1, 1):
    plate = flank(panel, s, FRAME_HALF - 0.0004, 0.0154)
    part("body", "grip_wood", plate, 0.0026, 2)
    # A plain border and two diamonds, a little proud of the checkering.
    for t in (0.0050, 0.0580):
        diamond = [across(t - 0.0135, 0.0), across(t, 0.0105), across(t + 0.0135, 0.0), across(t, -0.0105)]
        part("body", "wood_grip", flank(diamond, s, 0.0145, 0.01575), 0.0007, 2)
        y, z = axis(t)
        washer = stud((s * 0.01575, y, z), s, 0.0048, 0.0005, 24)
        part("body", "steel_grey", washer, 0.0002, 1)
        head = screw((s * 0.0163, y, z), (s, 0, 0), 0.0036, 0.0011, "slot")
        g.add("body", "park", head)

# ---------------------------------------------------------------- controls
# Trigger guard, round in front, squared into the grip.
path = smooth_path([(0.0345, 0.0075), (0.0335, -0.0070), (0.0280, -0.0185), (0.0160, -0.0232), (0.0000, -0.0228), (-0.0130, -0.0215), (-0.0245, -0.0170)], 6)
part("body", "park", sweep([(0, y, z) for y, z in path], flat_section(0.0100, 0.0030)), 0.0008, 2)
g.add("body", "dark", box((0, -0.0030, 0.0040), (0.0090, 0.0250, 0.0020)))
# Short trigger with a checkered face.
blade = prism([(-0.0105, 0.0080), (0.0030, 0.0080), (0.0008, 0.0030), (-0.0004, -0.0030), (0.0012, -0.0100), (0.0000, -0.0120), (-0.0060, -0.0125), (-0.0075, -0.0060), (-0.0105, -0.0040)], 0.0036)
part("trigger", "part_checker", blade, 0.0009, 2)

# Magazine catch: a checkered button on the left, its end on the right.
part("body", "park_checker", stud((-FRAME_HALF - 0.0008, -0.0215, -0.0090), -1, 0.0050, 0.0020, 24), 0.0005, 1)
part("body", "steel_grey", stud((FRAME_HALF - 0.0002, -0.0215, -0.0090), 1, 0.0034, 0.0008), 0.0002, 1)
# Slide stop: the long lever over the trigger, its pin and the ridged thumb piece.
lever = [(-0.0215, 0.0125), (-0.0200, 0.0175), (-0.0085, 0.0172), (0.0070, 0.0150), (0.0190, 0.0150), (0.0215, 0.0110), (0.0180, 0.0070), (0.0080, 0.0068), (-0.0060, 0.0100), (-0.0180, 0.0095)]
part("body", "park", flank(lever, -1, 0.0100, 0.0130), 0.0006, 2)
for i in range(4):
    part("body", "steel_grey", box((-0.0131, -0.0190 + i * 0.0027, 0.0145), (0.0012, 0.0012, 0.0052), (-12, 0, 0)), 0.0003, 1)
part("body", "steel_grey", stud((-0.0130, 0.0135, 0.0108), -1, 0.0030, 0.0008), 0.0002, 1)
part("body", "steel_grey", stud((FRAME_HALF, 0.0135, 0.0108), 1, 0.0028, 0.0006), 0.0002, 1)
# Plunger tube along the top of the left grip.
part("body", "park", rod((-0.0103, -0.0465, 0.0082), (-0.0103, -0.0190, 0.0082), 0.0022, n=14), 0.0004, 1)
part("body", "steel_grey", rod((-0.0103, -0.0495, 0.0082), (-0.0103, -0.0465, 0.0082), 0.0015, n=12), 0.0002, 1)
# Thumb safety, cocked and unlocked: boss, arm and ridged pad.
safety = [(-0.0600, 0.0105), (-0.0590, 0.0165), (-0.0500, 0.0170), (-0.0430, 0.0150), (-0.0330, 0.0150), (-0.0300, 0.0118), (-0.0330, 0.0096), (-0.0450, 0.0100), (-0.0530, 0.0062), (-0.0585, 0.0068)]
part("body", "park", flank(safety, -1, 0.0098, 0.0132), 0.0007, 2)
part("body", "park", flank([(-0.0435, 0.0150), (-0.0310, 0.0152), (-0.0295, 0.0130), (-0.0420, 0.0125)], -1, 0.0125, 0.0158), 0.0006, 2)
for i in range(5):
    part("body", "steel_grey", box((-0.01575, -0.0415 + i * 0.0025, 0.0138), (0.0008, 0.0011, 0.0024)), 0.0002, 1)
part("body", "steel_grey", stud((-0.0133, -0.0540, 0.0112), -1, 0.0026, 0.0007), 0.0002, 1)
part("body", "steel_grey", stud((FRAME_HALF, -0.0540, 0.0112), 1, 0.0028, 0.0005), 0.0002, 1)
# Hammer pin and the serial.
for s in (-1, 1):
    part("body", "steel_grey", stud((s * (FRAME_HALF + 0.0009), -0.0480, 0.0090), s, 0.0021, 0.0005, 14), 0.0002, 1)
g.add("body", "steel_grey", mark("No 518204", (-0.01062, 0.046, 0.0102), 0.0044))

# ---------------------------------------------------------------- hammer, cocked, with a ridged spur
hammer = prism([(-0.0585, 0.0100), (-0.0578, 0.0200), (-0.0590, 0.0265), (-0.0625, 0.0300), (-0.0665, 0.0305), (-0.0735, 0.0335), (-0.0800, 0.0345), (-0.0822, 0.0318),
                (-0.0795, 0.0285), (-0.0720, 0.0262), (-0.0685, 0.0215), (-0.0690, 0.0130), (-0.0650, 0.0085)], 0.0038)
cut(hammer,
    *[box((0, -0.0712 - i * 0.0022, 0.0335 + i * 0.00075), (0.012, 0.0009, 0.0022), (20, 0, 0)) for i in range(5)])
part("hammer", "steel_grey", hammer, 0.0006, 2)
part("hammer", "park", rod((-0.0044, -0.0628, 0.0130), (0.0044, -0.0628, 0.0130), 0.0028, n=16), 0.0004, 1)

# ---------------------------------------------------------------- magazine and the loose round
pistol_magazine(g, (-0.0335, 0.0050), (-0.0660, -0.0920), 0.0066, 0.0158, ".45")

for name, at in {"sight_rear": (0, -0.0490, SIGHT), "sight_front": (0, 0.1180, SIGHT), "muzzle": (0, MUZZLE + 0.0012, BORE), "port": (0.012, 0.018, 0.041),
                 "handle": (0, -0.040, 0.040), "grip": (0, -0.050, -0.036), "guard": (0, -0.033, -0.045), "load_point": (0, -0.0678, -0.097),
                 "trigger_pivot": (0, -0.003, 0.012), "hinge_hammer": (0, -0.0628, 0.0130)}.items():
    g.point(name, at)
g.finish(1024, hold="PISTOL", feed="GRIP", chamber="SLIDE", handle_pull=(0, -0.048, 0), load_way=(0, -0.309, -0.951),
         bolt_travel=0.046, locks_open=True, eye_relief=0.33, grip_lean=18, guard_half=0.0155, flash=0.55, brass=1)
