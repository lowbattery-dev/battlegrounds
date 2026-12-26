"""SPAS-12: black combat shotgun, slotted heat shield, ribbed fore-end, hooked stock folded over the top."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _heavy import *

# Real sizes (m): barrel 0.55 (21.5 in), 0.80 long with the stock folded, receiver 0.20 x 0.045 x 0.085.
# The tube under the barrel holds eight; the heat shield covers the top of the barrel.
g = Gun("spas12")
BORE, TUBE = 0.0520, 0.0160
MUZZLE = 0.640
SIGHT = 0.1180
HALF = 0.0222
TOP = 0.0820

# ---------------------------------------------------------------- receiver
body = prism([(-0.076, 0.012), (-0.060, -0.004), (0.150, -0.004), (0.168, 0.006), (0.168, 0.070), (0.156, TOP), (-0.052, TOP), (-0.076, 0.062)], HALF)
port = box((HALF, 0.066, 0.0560), (0.020, 0.090, 0.026))
feed_port = bevel(box((0, 0.070, -0.004), (0.027, 0.100, 0.024)), 0.006, 3)
flats = [box((s * (HALF + 0.0016), 0.012, 0.028), (0.005, 0.120, 0.030)) for s in (-1, 1)]
for f in flats:
    bevel(f, 0.006, 3)
cut(body, port, feed_port, *flats)
# A rounded roof and soft corners, as the alloy casting has.
keep(body, slices([(y, HALF + 0.0004, TOP + 0.0006, -0.040, 3.4) for y in (-0.090, 0.180)], 48))
g.add("body", "paint_black", bevel(body, 0.0022, 3))
g.add("body", "dark", box((0.0090, 0.066, 0.0560), (0.020, 0.092, 0.025)), box((0, 0.070, 0.0140), (0.026, 0.098, 0.012)))
g.add("body", "steel_grey", bevel(box((0, 0.064, 0.0055), (0.0180, 0.076, 0.0030), (-3, 0, 0)), 0.0008, 2))
for s in (-1, 1):
    g.add("body", "steel", bevel(box((s * 0.0112, 0.068, -0.0010), (0.0028, 0.094, 0.0042)), 0.0009, 2))
    for y, z, r, kind in ((-0.046, 0.030, 0.0046, "hex"), (-0.022, 0.006, 0.0030, "plain"), (0.048, 0.010, 0.0030, "plain"), (0.146, 0.016, 0.0042, "hex"), (0.146, 0.062, 0.0028, "plain")):
        g.add("body", "steel_grey", screw((s * (HALF - (0.0009 if -0.048 < y < 0.072 and 0.012 < z < 0.044 else 0.0)), y, z), (s, 0, 0), r, 0.0010, kind))
# The rim round the ejection port, and the seam between the upper and lower halves.
rim = [(HALF + 0.0001, y, z) for y, z in ((0.019, 0.042), (0.113, 0.042), (0.114, 0.070), (0.019, 0.070), (0.019, 0.042))]
g.add("body", "steel", sweep(rim, round_section(0.0012, 8)))
for s in (-1, 1):
    g.add("body", "dark", line([(-0.064, 0.0455), (0.016, 0.0455)], s * HALF, 0.0004), line([(0.118, 0.0455), (0.168, 0.0455)], s * HALF, 0.0004))
g.add("body", "white_paint", text("SPECIAL PURPOSE 12 GA", (-HALF - 0.0001, 0.064, 0.0600), 0.0060, (-1, 0, 0), (0, -1, 0), 0.0001),
      text("SP12 04417", (-HALF - 0.0001, 0.110, 0.0500), 0.0048, (-1, 0, 0), (0, -1, 0), 0.0001))
# The selector for pump or self-loading, on the left, with its marks.
g.add("body", "steel", bevel(prism([(0.126, 0.014), (0.152, 0.016), (0.158, 0.024), (0.152, 0.031), (0.126, 0.030), (0.120, 0.022)], 0.0022, -HALF - 0.0016), 0.0008, 2))
g.add("body", "steel_grey", screw((-HALF - 0.0038, 0.146, 0.0235), (-1, 0, 0), 0.0034, 0.0008))

# ---------------------------------------------------------------- bolt with its cocking handle (goes back with each shot)
g.add("bolt", "bright", bevel(box((0.0172, 0.066, 0.0565), (0.0060, 0.089, 0.0220)), 0.0022, 3))
g.add("bolt", "steel_grey", bevel(box((0.0208, 0.052, 0.0500), (0.0016, 0.044, 0.0032)), 0.0005, 1))
g.add("bolt", "steel_grey", rod((0.019, 0.096, 0.0575), (0.038, 0.096, 0.0590), 0.0042, n=18))
g.add("bolt", "steel_grey", knob((0.034, 0.096, 0.0587), (0.047, 0.096, 0.0596), 0.0070, 18))

# ---------------------------------------------------------------- barrel, tube and heat shield
barrel = lathe((0, 0.160, BORE), (0, MUZZLE, BORE), [(0, 0.0152), (0.020, 0.0152), (0.022, 0.0132), (MUZZLE - 0.178, 0.0124), (MUZZLE - 0.176, 0.0136),
    (MUZZLE - 0.160, 0.0136), (MUZZLE - 0.160, 0.0095), (0.300, 0.0095)], 32)
g.add("body", "steel", bevel(barrel, 0.0005, 1, 40))
g.add("body", "dark", rod((0, 0.560, BORE), (0, 0.562, BORE), 0.0097, n=24))
g.add("body", "steel", rod((0, 0.160, TUBE), (0, 0.536, TUBE), 0.0128, n=28))
g.add("body", "steel", knob((0, 0.530, TUBE), (0, 0.556, TUBE), 0.0150, 24, 0.0008))
g.add("body", "steel_grey", lathe((0, 0.555, TUBE), (0, 0.564, TUBE), [(0, 0.0100), (0.005, 0.0092), (0.0085, 0.0045), (0.009, 0.0)], 20))
g.add("body", "steel", bevel(prism([(0.505, TUBE), (0.524, TUBE), (0.524, BORE), (0.505, BORE)], 0.0095), 0.0018, 2))
g.add("body", "steel", round_band(0.505, 0.524, BORE, 0.0152), round_band(0.505, 0.524, TUBE, 0.0150))
g.add("body", "steel_grey", sling_loop((0, 0.5145, TUBE - 0.0135), 0.024, 0.014, 0.0017))

SHIELD = 0.0232
shield = lathe((0, 0.168, BORE), (0, 0.500, BORE), [(0, SHIELD - 0.0022), (0, SHIELD), (0.332, SHIELD), (0.332, SHIELD - 0.0022)], 40)
cut(shield, box((0, 0.334, BORE - 0.026), (0.08, 0.40, 0.040)))
openings = []
for i in range(7):
    y = 0.202 + i * 0.0435
    for angle in (-50, 0, 50):
        slot = bevel(box((0, y, BORE + SHIELD), (0.0115, 0.030, 0.016)), 0.0054, 3)
        openings.append(turn(slot, angle, "Y", (0, 0, BORE)))
cut(shield, *openings)
g.add("body", "paint_black", bevel(shield, 0.0005, 1))
for y in (0.171, 0.496):
    g.add("body", "steel", ears((0, y, BORE), SHIELD + 0.0004, 0.0016, 0.007, -6, 186, 24))
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * (SHIELD + 0.001), y, BORE), (s, 0, 0), 0.0032, 0.0008, "hex"))

# ---------------------------------------------------------------- front sight: a tall blade on a ramp
ramp = prism([(0.586, BORE + 0.010), (0.624, BORE + 0.010), (0.620, 0.088), (0.612, 0.092), (0.604, 0.092), (0.592, 0.072)], 0.0052)
g.add("body", "steel", bevel(ramp, 0.0009, 2))
g.add("body", "steel", round_band(0.588, 0.622, BORE, 0.0142))
g.add("body", "steel_grey", bevel(prism([(0.601, 0.089), (0.616, 0.089), (0.6125, SIGHT), (0.6075, SIGHT)], 0.0017), 0.0003, 1))
g.add("body", "white_paint", rod((0, 0.6060, SIGHT - 0.0030), (0, 0.6070, SIGHT - 0.0030), 0.0013, n=12))
for s in (-1, 1):
    wing = prism([(0.598, 0.086), (0.622, 0.086), (0.616, SIGHT + 0.001), (0.606, SIGHT + 0.001)], 0.0012, s * 0.0090)
    g.add("body", "steel", bevel(wing, 0.0007, 2))
g.add("body", "steel", bevel(box((0, 0.610, 0.0865), (0.0205, 0.022, 0.0042)), 0.0012, 2))

# ---------------------------------------------------------------- rear ghost ring
g.add("body", "steel", bevel(prism([(-0.040, TOP - 0.001), (0.004, TOP - 0.001), (-0.002, TOP + 0.010), (-0.034, TOP + 0.010)], 0.0095), 0.001, 2))
g.add("body", "steel", *peep(-0.018, SIGHT, 0.0052, 0.0086, 0.0042, TOP + 0.008))
for s in (-1, 1):
    g.add("body", "steel_grey", screw((s * 0.0095, -0.018, TOP + 0.0045), (s, 0, 0), 0.0030, 0.0009, "slot"))

# ---------------------------------------------------------------- the stock, folded forward over the top
ARM = 0.0255
for s in (-1, 1):
    path = [(s * ARM, y, z) for y, z in smooth_path([(-0.066, 0.064), (-0.072, 0.082), (-0.058, 0.093), (0.000, 0.0945), (0.150, 0.0945), (0.214, 0.0935), (0.240, 0.0860)], 6)]
    g.add("body", "steel", bevel(sweep(path, flat_section(0.0062, 0.0090), up=(1, 0, 0)), 0.0012, 2))
    g.add("body", "steel_grey", screw((s * (ARM + 0.0030), -0.065, 0.064), (s, 0, 0), 0.0068, 0.0016, "hex"))
    g.add("body", "steel", bevel(box((s * (HALF + 0.0012), -0.062, 0.062), (0.0045, 0.024, 0.026)), 0.0016, 2))
# The butt plate rests on the shield, hollowed in the middle so the sights stay clear.
butt = prism([(0.226, 0.0720), (0.250, 0.0720), (0.256, 0.0800), (0.256, 0.0960), (0.244, 0.1020), (0.226, 0.0960)], ARM + 0.006)
cut(butt, bevel(box((0, 0.240, 0.106), (0.030, 0.050, 0.036)), 0.009, 4))
g.add("body", "paint_black", bevel(butt, 0.0028, 3))
g.add("body", "rubber_ribs", bevel(box((0, 0.2575, 0.0840), (0.052, 0.0040, 0.0200)), 0.0012, 2))
# The forearm hook, swung back along the left arm.
hook = [(x, y, z) for x, y, z in smooth_path([(-0.0300, 0.238, 0.086), (-0.0360, 0.214, 0.086), (-0.0370, 0.150, 0.088), (-0.0365, 0.116, 0.084), (-0.0355, 0.108, 0.070),
    (-0.0345, 0.118, 0.059), (-0.0340, 0.140, 0.058)], 6)]
g.add("body", "steel", sweep(hook, round_section(0.0040, 10), up=(1, 0, 0)))
g.add("body", "steel_grey", knob((-0.030, 0.236, 0.086), (-0.041, 0.236, 0.086), 0.0062, 16))

# ---------------------------------------------------------------- the thick ribbed fore-end
rows = [(0.172, 0.0240, 0.0360, -0.0090, 3.0), (0.186, 0.0292, 0.0390, -0.0180, 3.0), (0.210, 0.0296, 0.0395, -0.0215, 2.8),
        (0.340, 0.0286, 0.0395, -0.0205, 2.8), (0.366, 0.0280, 0.0390, -0.0180, 2.8), (0.384, 0.0225, 0.0365, -0.0080, 2.8)]
fore = slices(rows, 40)
grooves = [lathe((0, y - 0.0036, 0.0140), (0, y + 0.0036, 0.0140), [(0, 0.052), (0.0036, 0.0262), (0.0072, 0.052), (0.0072, 0.070), (0, 0.070), (0, 0.052)], 30)
           for y in (0.214 + i * 0.0165 for i in range(9))]
cut(fore, *grooves)
cut(fore, rod((0, 0.14, BORE), (0, 0.42, BORE), 0.0145, n=28))
g.add("body", "polymer", bevel(fore, 0.0010, 2, 45))
g.add("body", "steel", round_band(0.3835, 0.3900, TUBE, 0.0162))

# ---------------------------------------------------------------- grip, guard, safety, trigger
g.add("body", "polymer", grip((-0.052, 0.004), lean=17, length=0.104, width=0.0165, depth=0.0250, fingers=0, swell=1.10))
panel = keep(grip((-0.052, 0.004), lean=17, length=0.104, width=0.0170, depth=0.0255, swell=1.10),
             side([(-0.066, -0.020), (-0.036, -0.026), (-0.052, -0.078), (-0.092, -0.082)]))
g.add("body", "polymer_stipple", panel)
a = math.radians(17)
foot = (-0.052 - math.sin(a) * 0.103, 0.004 - math.cos(a) * 0.103)
g.add("body", "polymer", bevel(loft([oval((0, foot[0] - math.sin(a) * d, foot[1] - math.cos(a) * d), 0.0182, 0.0305, n=28, power=2.8, tilt=73) for d in (0.0, 0.0080)]), 0.0020, 2))
g.add("body", "steel", guard_bow([(-0.034, -0.002), (-0.036, -0.020), (-0.022, -0.0345), (0.008, -0.0370), (0.036, -0.0340), (0.050, -0.018), (0.054, -0.002)], 0.0120, 0.0036))
g.add("body", "steel_grey", bevel(box((0, 0.040, -0.0100), (0.0060, 0.0085, 0.0180), (-12, 0, 0)), 0.0012, 2))
g.add("body", "red_paint", bevel(rod((0.0135, -0.020, 0.0050), (0.0245, -0.020, 0.0050), 0.0040, n=14), 0.0008, 1))
g.add("trigger", "steel", trigger(0.0, 0.008, -0.022, 0.0035))

shell(g, "round", (0, 0, 0), "red_paint", 0.0680)

for name, at in {"sight_rear": (0, -0.018, SIGHT), "sight_front": (0, 0.610, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.024, 0.066, 0.058), "handle": (0.047, 0.096, 0.059),
                 "grip": (0, -0.069, -0.040), "guard": (0, 0.265, -0.0205), "load_point": (0, 0.072, -0.004), "trigger_pivot": (0, 0.002, 0.010)}.items():
    g.point(name, at)
finish(g, 2048, hold="GUARD", feed="SHELLS", chamber="HANDLE_RIGHT", handle_pull=(0, -0.072, 0), bolt_travel=0.072, locks_open=True, brass=2, flash=1.4,
    eye_relief=0.23, peep=0.0052, grip_lean=17, guard_half=0.0292)
