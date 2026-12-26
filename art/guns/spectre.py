"""Spectre M4: black stamped 9x19 submachine gun, stock folded over the top, front grip, four-column magazine."""
# Real gun: 580 mm with the stock open, 350 mm folded, barrel 130 mm, 30 rounds in a short four-column magazine.
# Here: receiver from y -0.112 to 0.172, shroud to 0.250, muzzle at 0.264.
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _smg_b import *

g = Gun("spectre")
BORE, SIGHT = 0.052, 0.118
HALF = 0.0196
BACK, FRONT, SHROUD, MUZZLE = -0.112, 0.172, 0.250, 0.264
TOP = 0.080
MAG_Y, GRIP2_Y = 0.064, 0.140
REAR_Y, FRONT_Y = -0.086, 0.160    # the two sights


# ---------------------------------------------------------------- upper receiver: a stamped box with a narrower crown
upper = loft([section(y, w, lo, hi, 6.0) for y, w, lo, hi in (
    (BACK, 0.0178, 0.033, 0.077), (BACK + 0.005, HALF, 0.030, TOP), (FRONT - 0.004, HALF, 0.030, TOP), (FRONT, 0.0180, 0.033, 0.077))])
cut(upper, box((0.019, 0.050, 0.061), (0.014, 0.050, 0.020)))
g.add("body", "steel", bevel(upper, 0.0009, 1))
g.add("body", "dark", box((0, 0.050, 0.054), (0.027, 0.060, 0.021)))
crown = prism([(BACK + 0.008, TOP - 0.003), (FRONT - 0.008, TOP - 0.003), (FRONT - 0.012, TOP + 0.0035), (BACK + 0.012, TOP + 0.0035)], 0.0100)
cut(crown, box((0, 0.100, TOP + 0.004), (0.0060, 0.070, 0.006)))
g.add("body", "steel", bevel(crown, 0.0010, 2))
g.add("body", "dark", box((0, 0.100, TOP + 0.0012), (0.0056, 0.068, 0.001)))
for s in (-1, 1):
    # A long pressed channel along each side and the lip where upper meets lower.
    channel = prism([(-0.096, 0.062), (-0.092, 0.058), (0.004, 0.058), (0.008, 0.062), (0.004, 0.067), (-0.092, 0.067)], 0.0009, s * HALF)
    g.add("body", "steel", bevel(channel, 0.0006, 2))
    g.add("body", "steel", bevel(box((s * (HALF - 0.0002), 0.030, 0.0315), (0.0022, 0.268, 0.0034)), 0.0007, 2))
    front = prism([(0.090, 0.050), (0.094, 0.044), (0.162, 0.044), (0.166, 0.050), (0.162, 0.072), (0.094, 0.072)], 0.0009, s * HALF)
    g.add("body", "steel", bevel(front, 0.0007, 2))
    for k in range(3):
        g.add("body", "dark", box((s * (HALF + 0.0009), 0.108 + 0.018 * k, 0.058), (0.0004, 0.0055, 0.018), (-16, 0, 0)))
for y, z, dy, dz in ((0.050, 0.0725, 0.056, 0.0022), (0.050, 0.0495, 0.056, 0.0022), (0.0238, 0.061, 0.0028, 0.022), (0.0762, 0.061, 0.0028, 0.022)):
    g.add("body", "steel", bevel(box((HALF, y, z), (0.0022, dy, dz)), 0.0006, 2))
g.add("bolt", "bright", bevel(box((0.0126, 0.048, 0.061), (0.0100, 0.058, 0.0175)), 0.0016, 2))
g.add("bolt", "steel_grey", bevel(box((0.0176, 0.062, 0.061), (0.0012, 0.004, 0.012)), 0.0004, 1))
# Back plate with its cross pin.
g.add("body", "steel_grey", bevel(loft([section(y, w, lo, hi, 5) for y, w, lo, hi in ((BACK - 0.006, 0.0165, 0.037, 0.072), (BACK + 0.001, 0.0180, 0.034, 0.076))]), 0.0010, 1))
g.add("body", "steel_grey", screw((0, BACK - 0.006, 0.054), (0, -1, 0), 0.0050, 0.0010, "hex"))

# ---------------------------------------------------------------- barrel and slotted shroud
g.add("body", "steel_grey", bevel(knob((0, FRONT - 0.001, BORE), (0, FRONT + 0.012, BORE), 0.0192, 24, 0.0007), 0.0004, 1))
shroud = lathe((0, FRONT + 0.008, BORE), (0, SHROUD, BORE), [(0, 0.0130), (0, 0.0168), (SHROUD - FRONT - 0.008, 0.0168), (SHROUD - FRONT - 0.008, 0.0130)], 36)
cut(shroud, rod((0, FRONT, BORE), (0, SHROUD + 0.02, BORE), 0.0132, n=28))
cutters = []
for i in range(8):
    c = box((0, 0.2130, BORE + 0.0168), (0.0062, 0.048, 0.012))
    cutters.append(turn(bevel(c, 0.0030, 2, 60), 45 * i + 22.5, "Y", (0, 0, BORE)))
cut(shroud, *cutters)
g.add("body", "steel", bevel(shroud, 0.0005, 1))
g.add("body", "steel_grey", rod((0, FRONT, BORE), (0, SHROUD - 0.002, BORE), 0.0082, n=24))
g.add("body", "steel", bevel(pipe((0, SHROUD - 0.004, BORE), (0, MUZZLE, BORE), 0.0100, 0.0048, 28, 0.012), 0.0007, 2))
g.add("body", "dark", rod((0, MUZZLE - 0.014, BORE), (0, MUZZLE - 0.011, BORE), 0.0049))

# ---------------------------------------------------------------- sights (both stand on the crown)
g.add("body", "steel", bevel(prism([(REAR_Y - 0.016, TOP + 0.002), (REAR_Y + 0.016, TOP + 0.002), (REAR_Y + 0.009, 0.097), (REAR_Y - 0.009, 0.097)], 0.0090), 0.0008, 2))
g.add("body", "steel_grey", *peep(REAR_Y, SIGHT, hole=0.0050, outer=0.0080, thick=0.0034, base=0.096))
for s in (-1, 1):
    ear = prism([(REAR_Y - 0.009, 0.095), (REAR_Y + 0.009, 0.095), (REAR_Y + 0.005, 0.119), (REAR_Y - 0.005, 0.119)], 0.0012, s * 0.0114)
    g.add("body", "steel", bevel(ear, 0.0008, 2))
g.add("body", "steel", bevel(prism([(FRONT_Y - 0.016, TOP + 0.002), (FRONT_Y + 0.011, TOP + 0.002), (FRONT_Y + 0.006, 0.100), (FRONT_Y - 0.006, 0.100)], 0.0068), 0.0009, 2))
g.add("body", "steel", *front_post(FRONT_Y, SIGHT, 0.099, r=0.0012, guard=0.0100, wide=0.0080))

# ---------------------------------------------------------------- cocking handle on top: two ribbed ears, open between
g.add("handle", "steel_grey", bevel(box((0, 0.104, TOP + 0.0040), (0.0054, 0.020, 0.0070)), 0.0006, 2))
g.add("handle", "steel_grey", bevel(box((0, 0.104, TOP + 0.0072), (0.0240, 0.014, 0.0034)), 0.0009, 2))
for s in (-1, 1):
    ear = prism([(0.095, TOP + 0.006), (0.112, TOP + 0.006), (0.110, TOP + 0.0175), (0.099, TOP + 0.0175)], 0.0030, s * 0.0115)
    cut(ear, *[box((s * 0.0115, 0.0995 + 0.0036 * k, TOP + 0.0180), (0.010, 0.0012, 0.0024)) for k in range(4)])
    g.add("handle", "steel_grey", bevel(ear, 0.0006, 1))

# ---------------------------------------------------------------- stock folded forward over the top
PIVOT = (BACK - 0.001, 0.075)
for s in (-1, 1):
    g.add("body", "steel_grey", bevel(box((s * 0.0196, BACK + 0.004, 0.072), (0.0070, 0.020, 0.020)), 0.0012, 2))
    g.add("body", "steel_grey", disc(s * 0.0228, BACK + 0.001, 0.074, 0.0060, 0.0026, s), screw((s * 0.0254, BACK + 0.001, 0.074), (s, 0, 0), 0.0032, 0.0006, "slot"))
    arm = [(s * 0.0222, BACK + 0.004, 0.079), (s * 0.0222, BACK + 0.030, 0.0862), (s * 0.0222, 0.080, 0.0862), (s * 0.0232, 0.155, 0.0862), (s * 0.0262, 0.184, 0.0840)]
    g.add("body", "paint_black", sweep(smooth_path(arm, 4), flat_section(0.0048, 0.0090), up=(1, 0, 0)))
# The butt plate hangs over the barrel, ahead of the front sight and below it.
plate = prism([(0.180, 0.0905), (0.190, 0.0900), (0.196, 0.082), (0.188, 0.070), (0.180, 0.070)], 0.0300)
cut(plate, box((0, 0.186, 0.070), (0.036, 0.040, 0.0290)))
g.add("body", "paint_black", bevel(plate, 0.0018, 2))
for s in (-1, 1):
    for k in range(3):
        g.add("body", "rubber", bevel(box((s * 0.0242, 0.1955 - 0.0004 * k, 0.0735 + 0.0055 * k), (0.0100, 0.0030, 0.0030)), 0.0009, 1))

# ---------------------------------------------------------------- lower receiver: magazine well, guard, grips
lower = prism([(-0.096, 0.032), (-0.086, 0.010), (-0.052, 0.006), (0.030, 0.006), (MAG_Y - 0.026, -0.016), (MAG_Y + 0.028, -0.016), (MAG_Y + 0.030, 0.004), (0.150, 0.008), (0.168, 0.018), (FRONT - 0.002, 0.032)], 0.0180)
cut(lower, box((0, MAG_Y, -0.01), (0.0340, 0.0410, 0.070)))
g.add("body", "polymer", bevel(lower, 0.0022, 2))
g.add("body", "polymer", bevel(loft([section(y, 0.0207, -0.0195, -0.0120, 9) for y in (MAG_Y - 0.0275, MAG_Y + 0.0295)]), 0.0012, 2))
guard_bow = [(0, -0.030, 0.010), (0, -0.031, -0.020), (0, -0.020, -0.033), (0, 0.012, -0.035), (0, 0.035, -0.030), (0, MAG_Y - 0.026, -0.015)]
g.add("body", "polymer", bevel(sweep(smooth_path(guard_bow, 5), flat_section(0.0120, 0.0040), up=(1, 0, 0)), 0.0008, 1))
g.add("body", "steel_grey", bevel(prism([(0.0335, -0.006), (0.0385, -0.004), (0.040, -0.024), (0.034, -0.028), (0.0345, -0.018)], 0.0050), 0.0008, 2))
g.add("body", "polymer_checker", grip((-0.037, 0.012), lean=16, length=0.102, width=0.0166, depth=0.0232, swell=1.05, power=3.0))
g.add("body", "polymer", bevel(loft([section(y, w, -0.0905, -0.0830, 4) for y, w in ((-0.087, 0.0140), (-0.080, 0.0172), (-0.050, 0.0172), (-0.043, 0.0140))]), 0.0016, 2))
for s in (-1, 1):
    g.add("body", "steel_grey", screw((s * 0.0167, -0.055, -0.038), (s, 0, 0), 0.0040, 0.0008, "hex"))
# The short front grip, leaning a little forward, with finger grooves and a lip.
front_grip = grip((GRIP2_Y - 0.003, 0.014), lean=-7, length=0.078, width=0.0150, depth=0.0170, swell=1.04, power=3.0, fingers=3)
g.add("body", "polymer_stipple", front_grip)
g.add("body", "polymer", bevel(loft([section(y, w, -0.071, -0.0625, 4) for y, w in ((0.1240, 0.0130), (0.1310, 0.0168), (0.1600, 0.0168), (0.1700, 0.0110))]), 0.0018, 2))
g.add("trigger", "steel_grey", trigger(top=0.014, bottom=-0.019))

# Decocker and selector levers over the grip, both sides, with their marks.
for s in (-1, 1):
    g.add("body", "steel_grey", disc(s * HALF - s * 0.001, -0.032, 0.042, 0.0072, 0.0034, s))
    lever = prism([(-0.037, 0.045), (-0.031, 0.048), (-0.002, 0.040), (-0.002, 0.0345), (-0.009, 0.0335), (-0.034, 0.0370)], 0.0014, s * (HALF + 0.0030))
    g.add("body", "steel_grey", bevel(lever, 0.0008, 2))
    for k in range(3):
        g.add("body", "dark", box((s * (HALF + 0.0045), -0.009 + 0.0028 * k, 0.0372), (0.0006, 0.0010, 0.0052), (-14, 0, 0)))
    g.add("body", "white_paint", marks("S", s * (HALF + 0.0001), -0.056, 0.043))
    g.add("body", "red_paint", marks("F", s * (HALF + 0.0001), 0.009, 0.045))
    g.add("body", "steel_grey", disc(s * (HALF - 0.002), 0.012, 0.018, 0.0046, 0.0030, s))
g.add("body", "dark", marks("SPECTRE  9x19  M4-20613", -HALF - 0.00005, -0.052, 0.052, 0.0050))
g.add("body", "steel_grey", *pins([(-0.082, 0.020), (-0.012, 0.018), (0.030, 0.038), (0.084, 0.020), (0.162, 0.030)], HALF - 0.0012, 0.0030, 0.0010))
g.add("body", "steel_grey", sling_loop((-HALF + 0.001, 0.150, 0.036), wide=0.020, tall=0.010, side=True))
g.add("body", "steel_grey", sling_loop((-HALF + 0.001, -0.094, 0.047), wide=0.016, tall=0.009, side=True))

# ---------------------------------------------------------------- magazine: short, thick, four rows of rounds
body, plate = magazine(MAG_Y, 0.030, 0.172, depth=0.0197, half=0.0164, curve=0.0, ribs=((-0.62, -0.30), (-0.14, 0.18), (0.34, 0.66)), flare=0.0016, base=0.008)
g.add("magazine", "steel", body)
g.add("magazine", "steel_grey", plate)
for s in (-1, 1):
    g.add("magazine", "dark", *[rod((s * 0.01655, MAG_Y - 0.0163, -0.045 - 0.024 * i), (s * 0.0150, MAG_Y - 0.0163, -0.045 - 0.024 * i), 0.0022, n=10) for i in range(4)])
for x, y, z in ((-0.0095, MAG_Y - 0.0150, 0.0315), (0.0004, MAG_Y - 0.0150, 0.0335), (0.0095, MAG_Y - 0.0150, 0.0300)):
    cartridge(g, "magazine", (x, y, z), "9mm")
cartridge(g, "round", (0, 0, 0), "9mm")

for name, at in {"sight_rear": (0, REAR_Y, SIGHT), "sight_front": (0, FRONT_Y, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.021, 0.050, 0.062),
                 "handle": (0, 0.104, TOP + 0.014), "grip": (0, -0.050, -0.032), "guard": (0, GRIP2_Y + 0.001, -0.032), "load_point": (0, MAG_Y, -0.082),
                 "trigger_pivot": (0, 0.002, 0.014)}.items():
    g.point(name, at)
g.finish(2048, hold="FOREGRIP", feed="BOX", chamber="HANDLE_TOP", handle_pull=(0, -0.055, 0), load_way=(0, 0, -1),
    bolt_travel=0.036, locks_open=False, eye_relief=0.21, grip_lean=16, guard_half=0.0160, flash=0.6, brass=1,
    hold_offset=(0, GRIP2_Y - 0.200, -0.032 + 0.045))
