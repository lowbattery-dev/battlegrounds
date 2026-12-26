"""Heckler & Koch G11: caseless bullpup in a smooth black shell, sight in the carry handle, magazine lying along the top. 0.75 m long."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _bullpup import *

# Real gun (K2): 750 mm long, 540 mm barrel, 60 mm wide. The trigger face is 360 mm ahead of the butt.
BUTT, MUZZLE = -0.360, 0.390
BORE, SIGHT = 0.055, 0.186
REAR, FRONT = -0.048, 0.052                  # the two ends of the sight tube
W = 0.0272                                   # half the width of the shell
MAG_Z, MAG_HALF = 0.1135, 0.0118             # the middle of the flat magazine
DIAL_Y, DIAL_Z = -0.150, 0.056

SURFACES["g11_grip"] = dict(SURFACES["polymer_checker"], wear=0.08)

g = Gun("g11")

# ---------------------------------------------------------------- the shell: one smooth black body
side = smooth_path([(-0.352, 0.100), (-0.340, 0.109), (-0.322, 0.110)], 3) + [(-0.130, 0.108), (-0.040, 0.124), (0.268, 0.126)] + smooth_path([(0.292, 0.124), (0.314, 0.113), (0.328, 0.094), (0.331, 0.070), (0.331, 0.040), (0.326, 0.024), (0.312, 0.012), (0.290, 0.006)], 3) + [
        (0.116, 0.006), (0.084, 0.019), (-0.062, 0.015), (-0.104, -0.001), (-0.205, -0.020), (-0.318, -0.062)] + smooth_path([(-0.338, -0.066), (-0.350, -0.062), (-0.352, -0.048)], 3)
shell = prism(side, W)
# The magazine channel along the top, the finger grooves of the fore-end and the moulded hollows.
channel = box((0, 0.180, MAG_Z + 0.012), (MAG_HALF * 2 + 0.0016, 0.400, 0.052))
hollows = []
for s in (-1, 1):
    hollows.append(prism(smooth_path([(-0.318, 0.074), (-0.215, 0.078), (-0.196, 0.052), (-0.222, 0.008), (-0.312, -0.034), (-0.330, -0.010), (-0.332, 0.056), (-0.318, 0.074)], 2), 0.004, s * (W + 0.0022)))
    hollows.append(prism([(0.110, 0.030), (0.290, 0.030), (0.304, 0.044), (0.290, 0.058), (0.110, 0.058), (0.098, 0.044)], 0.004, s * (W + 0.0022)))
for h in hollows:
    bevel(h, 0.0022, 2)
seams = []
for s in (-1, 1):
    seams.append(line([(-0.352, 0.090), (-0.130, 0.090), (-0.100, 0.082), (0.060, 0.082), (0.085, 0.092), (0.318, 0.092)], s * W, 0.0012, 0.0016))
    seams.append(line([(-0.337, 0.108), (-0.337, -0.063)], s * W, 0.0010, 0.0012))
    seams.append(line([(0.092, 0.009), (0.092, 0.092)], s * W, 0.0010, 0.0012))
cut(shell, channel, *hollows, *seams)
g.add("body", "polymer", bevel(shell, 0.0085, 3, 40))
# Grooves on the fore-end that the fingers find.
for s in (-1, 1):
    for i in range(9):
        y = 0.122 + i * 0.019
        g.add("body", "polymer_stipple", bevel(box((s * (W - 0.0022), y, 0.044), (0.0030, 0.0092, 0.0225)), 0.0012, 1))
# Butt pad, ribbed, with its pin.
pad = hull([(BUTT, 0.0240, 0.096, -0.056), (BUTT + 0.004, 0.0280, 0.105, -0.066), (-0.351, 0.0278, 0.106, -0.065)])
cut(pad, *[box((0, BUTT, -0.040 + 0.013 * i), (0.08, 0.0042, 0.0045)) for i in range(11)])
g.add("body", "rubber", bevel(pad, 0.0012, 2))
# Screws and cross pins that hold the two halves.
for y, z, r in ((-0.322, 0.086, 0.0052), (-0.322, -0.040, 0.0052), (-0.090, 0.040, 0.0064), (0.070, 0.064, 0.0064), (0.300, 0.072, 0.0052), (0.300, 0.026, 0.0044)):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * W, y, z), (s, 0, 0), r, 0.0012, "plain"), rod((s * (W + 0.001), y, z), (s * (W + 0.0019), y, z), r * 0.48, n=6))
# Selector above the grip on both sides, with its marks on the left.
g.add("body", "steel_grey", rod((-W - 0.0042, -0.034, 0.046), (W + 0.0042, -0.034, 0.046), 0.0078, n=18))
for s in (-1, 1):
    g.add("body", "steel", bevel(prism([(-0.038, 0.0425), (-0.008, 0.0355), (-0.005, 0.0405), (-0.034, 0.0520)], 0.0017, s * (W + 0.0035)), 0.0010, 1))
g.add("body", "white_paint", text("0    1", (-W - 0.0001, -0.034, 0.064), 0.0070, (-1, 0, 0), (0, -1, 0), 0.00006))
g.add("body", "red_paint", text("3   50", (-W - 0.0001, -0.014, 0.027), 0.0064, (-1, 0, 0), (0, -1, 0), 0.00006))
g.add("body", "white_paint", text("BG 11 0274   4,73", (-W - 0.0001, -0.235, 0.098), 0.0062, (-1, 0, 0), (0, -1, 0), 0.00006))
# The raised ring the cocking dial turns in, and the hatch underneath for clearing the chamber.
g.add("body", "polymer", bevel(lathe((-W + 0.001, DIAL_Y, DIAL_Z), (-W - 0.0036, DIAL_Y, DIAL_Z), [(0, 0.0335), (0.0034, 0.0335), (0.0046, 0.0318), (0.0046, 0.0270)], 36), 0.0007, 1))
g.add("body", "steel", bevel(box((0, -0.150, -0.010), (0.034, 0.060, 0.006), (-11, 0, 0)), 0.0018, 2))
g.add("body", "steel_grey", rod((-0.017, -0.121, -0.0062), (0.017, -0.121, -0.0062), 0.0034, n=10))
g.add("body", "steel_grey", loop((-W + 0.001, -0.300, -0.030), -1, 0.028, 0.012), loop((-W + 0.001, 0.284, 0.072), -1, 0.022, 0.011))

# ---------------------------------------------------------------- muzzle: a short stub of barrel out of the shell
g.add("body", "steel", bevel(lathe((0, 0.322, BORE), (0, 0.338, BORE), [(0, 0.0185), (0.012, 0.0185), (0.016, 0.0150)], 28), 0.0012, 2))
g.add("body", "steel", lathe((0, 0.334, BORE), (0, 0.372, BORE), [(0, 0.0105), (0.020, 0.0105), (0.022, 0.0090), (0.038, 0.0090)], 20))
g.add("body", "steel", flash_hider(0.364, MUZZLE, BORE, 0.0112, 0.0034, 4))
g.add("body", "dark", rod((0, 0.368, BORE), (0, 0.378, BORE), 0.0050, n=14))
g.add("body", "dark", box((0, 0.300, MAG_Z - 0.012), (0.020, 0.060, 0.004)))

# ---------------------------------------------------------------- carry handle and the sight inside it
outline = [(-0.092, 0.110)] + smooth_path([(-0.070, 0.160), (-0.056, 0.190), (-0.036, 0.202), (0.000, 0.204), (0.046, 0.202), (0.066, 0.190), (0.080, 0.172)], 3) + [(0.130, 0.110)]
for s in (-1, 1):
    wall = prism(outline, 0.0036, s * 0.0192)
    cut(wall, bevel(prism([(-0.058, 0.118), (-0.040, 0.162), (0.040, 0.162), (0.082, 0.118)], 0.02, s * 0.019), 0.004, 2))
    g.add("body", "polymer", bevel(wall, 0.0024, 2))
    for y, z in ((-0.072, 0.124), (0.108, 0.120)):
        g.add("body", "steel_grey", screw((s * 0.0228, y, z), (s, 0, 0), 0.0044, 0.0011, "hex"))
# The sight: a tube to look through, a post and two side bars at its far end.
tube = lathe((0, REAR, SIGHT), (0, FRONT, SIGHT), [(0, 0.0182), (0.004, 0.0188), (0.012, 0.0168), (0.078, 0.0168), (0.086, 0.0188), (FRONT - REAR, 0.0182)], 36)
cut(tube, rod((0, REAR - 0.02, SIGHT), (0, FRONT + 0.02, SIGHT), 0.0145, n=36))
g.add("body", "steel", bevel(tube, 0.0006, 1))
g.add("body", "dark", box((0, FRONT - 0.006, SIGHT - 0.0076), (0.0013, 0.0014, 0.0142)))
g.add("body", "red_paint", rod((0, FRONT - 0.0068, SIGHT - 0.0009), (0, FRONT - 0.0054, SIGHT - 0.0009), 0.0009, n=10))
for s in (-1, 1):
    g.add("body", "dark", box((s * 0.0103, FRONT - 0.006, SIGHT), (0.0090, 0.0014, 0.0009)))
g.add("body", "steel", bevel(box((0, 0.006, 0.1685), (0.034, 0.090, 0.0080)), 0.0026, 2))
g.add("body", "steel_grey", knob((0.0162, 0.004, SIGHT), (0.0250, 0.004, SIGHT), 0.0080, 14))
g.add("body", "steel_grey", screw((0.0250, 0.004, SIGHT), (1, 0, 0), 0.0050, 0.0008, "slot"))

# ---------------------------------------------------------------- grip with its guard, trigger
g.add("body", "polymer", grip((-0.031, 0.022), 13, 0.108, 0.0160, 0.0232, 1.05, 3.0))
for s in (-1, 1):
    g.add("body", "g11_grip", bevel(prism([(-0.042, -0.004), (-0.020, -0.006), (-0.037, -0.070), (-0.060, -0.068)], 0.0010, s * 0.0165), 0.0006, 1))
bow = smooth_path([(0.070, 0.022), (0.069, -0.010), (0.059, -0.038), (0.034, -0.048), (0.000, -0.046), (-0.020, -0.038), (-0.026, -0.014)], 4)
g.add("body", "polymer", bevel(sweep([(0, y, z) for y, z in bow], flat_section(0.0180, 0.0070)), 0.0024, 2))
g.add("body", "polymer", bevel(hull([(-0.074, 0.0180, -0.074, -0.090), (-0.036, 0.0180, -0.078, -0.092)]), 0.0030, 2))
g.add("trigger", "steel_grey", trigger(0.0, 0.020, -0.019, 0.0040))

# ---------------------------------------------------------------- the cocking dial on the left (only its bar and knob move)
face = -W - 0.0036
dial = knob((-W, DIAL_Y, DIAL_Z), (face - 0.0046, DIAL_Y, DIAL_Z), 0.0262, 30, 0.0010)
g.add("body", "steel", bevel(dial, 0.0006, 1))
g.add("handle", "steel_grey", bevel(box((face - 0.0062, DIAL_Y, DIAL_Z), (0.0045, 0.0105, 0.046), (-35, 0, 0)), 0.0016, 2))
g.add("handle", "steel_grey", screw((face - 0.0084, DIAL_Y, DIAL_Z), (-1, 0, 0), 0.0054, 0.0012, "hex"))
g.add("handle", "polymer", bevel(rod((face - 0.004, DIAL_Y + 0.010, DIAL_Z + 0.018), (face - 0.0155, DIAL_Y + 0.010, DIAL_Z + 0.018), 0.0058, 0.0052, n=16), 0.0016, 2))

# ---------------------------------------------------------------- magazine: long, flat, pulled out forwards
mag = hull([(-0.028, MAG_HALF, MAG_Z + 0.0165, MAG_Z - 0.015, 8.0), (0.338, MAG_HALF, MAG_Z + 0.0165, MAG_Z - 0.015, 8.0)])
cuts = [box((0, 0.050 + 0.036 * i, MAG_Z + 0.0170), (0.012, 0.024, 0.0032)) for i in range(7)]
cuts += [rod((-0.02, 0.040 + 0.030 * i, MAG_Z + 0.006), (0.02, 0.040 + 0.030 * i, MAG_Z + 0.006), 0.0025, n=10) for i in range(9)]
cut(mag, *cuts)
g.add("magazine", "polymer", bevel(mag, 0.0016, 2))
g.add("magazine", "dark", box((0, 0.160, MAG_Z + 0.004), (0.012, 0.280, 0.012)))
cap = hull([(0.336, MAG_HALF + 0.0016, MAG_Z + 0.0182, MAG_Z - 0.0165, 6.0), (0.350, MAG_HALF + 0.0016, MAG_Z + 0.0182, MAG_Z - 0.0165, 6.0)])
cut(cap, *[box((0, y, MAG_Z + 0.0182), (0.04, 0.0026, 0.0030)) for y in (0.340, 0.346)])
g.add("magazine", "steel", bevel(cap, 0.0012, 2))

for name, at in {"sight_rear": (0, REAR, SIGHT), "sight_front": (0, FRONT - 0.006, SIGHT), "muzzle": (0, MUZZLE, BORE),
                 "handle": (face - 0.012, DIAL_Y + 0.010, DIAL_Z + 0.018), "grip": (0, -0.045, -0.032), "guard": (0, 0.175, 0.006),
                 "load_point": (0, 0.325, MAG_Z), "trigger_pivot": (0, 0.002, 0.020)}.items():
    g.point(name, at)
# The dial stays put; its bar and knob are what the hand takes, back and down round the face.
g.point("hinge_lever", (face, DIAL_Y, DIAL_Z))
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_LEFT", handle_pull=(0, -0.019, -0.017), handle_turn=(100, 0, 0), load_way=(0, 1, 0), load_rock=0,
    bolt_travel=0.0, locks_open=False, eye_relief=0.15, grip_lean=13, guard_half=0.0272, **HIP)
