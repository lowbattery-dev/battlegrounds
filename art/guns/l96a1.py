"""L96A1: green polymer thumb-hole stock bolted in two halves, round steel action, heavy barrel, 6x42 glass, bolt action."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _snipers import *

# Real measure: 1.18 m overall, 655 mm heavy barrel, 7.62x51, 5-round box, 6x42 telescope, folding bipod.
BUTT, MUZZLE = -0.362, 0.818
BORE = 0.056
BACK, FRONT = -0.090, 0.142          # the action
ACTION_R = 0.0185
FORE_END, TOP = 0.372, 0.048         # front of the stock and its upper face
SCOPE_Z, EYE, OBJECTIVE = 0.126, -0.128, 0.205
RINGS = (-0.050, 0.092)
MAG_Y, MAG_TOP, MAG_LONG, MAG_DEPTH = 0.076, 0.030, 0.078, 0.0405

g = Gun("l96a1")

# ---------------------------------------------------------------- the stock: fore-end and bedding
fore = stock_of([(-0.082, 0.0222, TOP - 0.006, -0.0020), (-0.050, 0.0262, TOP, -0.0060), (0.140, 0.0272, TOP, -0.0070), (0.185, 0.0300, TOP, -0.0100),
                 (0.340, 0.0292, TOP, -0.0095), (FORE_END - 0.008, 0.0262, TOP - 0.002, -0.0050), (FORE_END, 0.0215, TOP - 0.007, 0.0010)], 4.2, 36)
# Channel for the floating barrel and the action, the magazine well, and the long hollows along the fore-end.
cut(fore, rod((0, BACK - 0.01, BORE), (0, FORE_END + 0.02, BORE), ACTION_R + 0.0012, n=32),
    box((0, MAG_Y, -0.004), (0.031, MAG_DEPTH * 2 + 0.006, 0.040)),
    *[bevel(prism([(0.182, 0.008), (0.196, 0.022), (0.336, 0.022), (0.350, 0.008), (0.336, -0.001), (0.196, -0.001)], 0.0040, s * 0.0305), 0.0032, 2) for s in (-1, 1)])
g.add("body", "polymer_green", bevel(fore, 0.0016, 2, 40))
for s in (-1, 1):
    pad = prism([(0.204, 0.0000), (0.330, 0.0000), (0.338, 0.0100), (0.330, 0.0200), (0.204, 0.0200), (0.196, 0.0100)], 0.0012, s * 0.0262)
    g.add("body", "polymer_green_stipple", bevel(pad, 0.0009, 2))

# ---------------------------------------------------------------- the stock: grip, thumb hole and butt
outline = [(-0.078, TOP - 0.006), (-0.105, 0.0330), (-0.135, 0.0420), (-0.165, 0.0580), (-0.200, 0.0650), (BUTT + 0.034, 0.0650), (BUTT + 0.034, -0.0880), (-0.296, -0.0860)]
outline += smooth_path([(-0.230, -0.0660), (-0.160, -0.0500), (-0.118, -0.0700), (-0.095, -0.0980)], 3) + [(-0.050, -0.1000), (-0.041, -0.0940)]
outline += smooth_path([(-0.0385, -0.0750), (-0.0290, -0.0350), (-0.0170, -0.0040), (-0.0100, 0.0100)], 3) + [(-0.0300, 0.0120), (-0.052, 0.0000), (-0.082, 0.0020)]
body = prism(outline, 0.0220)
hole = smooth_path([(-0.0885, -0.0350), (-0.0870, -0.0030), (-0.1020, 0.0120), (-0.1300, 0.0180), (-0.1750, 0.0150), (-0.2200, 0.0000), (-0.2350, -0.0200),
                    (-0.2100, -0.0310), (-0.1650, -0.0300), (-0.1300, -0.0400), (-0.1050, -0.0640), (-0.0920, -0.0600), (-0.0885, -0.0350)], 3)[:-1]
cut(body, prism(hole, 0.05), rod((0, -0.20, BORE), (0, -0.075, BORE), ACTION_R - 0.002, n=24),
    *[bevel(prism([(-0.245, 0.030), (-0.318, 0.030), (-0.318, -0.056), (-0.262, -0.044), (-0.245, -0.008)], 0.0045, s * 0.0230), 0.0040, 2) for s in (-1, 1)])
g.add("body", "polymer_green", bevel(body, 0.0064, 3, 40))
swell = loft([oval((0, y, z), w, d, n=28, power=2.6, tilt=-22) for y, z, w, d in ((-0.036, -0.014, 0.0215, 0.010), (-0.049, -0.034, 0.0242, 0.013), (-0.061, -0.064, 0.0246, 0.013), (-0.070, -0.086, 0.0230, 0.010))])
g.add("body", "polymer_green_stipple", bevel(swell, 0.0008, 1, 45))
# Cheek piece, clamped on top of the comb.
cheek = stock_of([(-0.300, 0.0180, 0.0760, 0.0560), (-0.290, 0.0232, 0.0820, 0.0540), (-0.210, 0.0232, 0.0820, 0.0540), (-0.185, 0.0215, 0.0780, 0.0540), (-0.168, 0.0150, 0.0650, 0.0500)], 3.0)
g.add("body", "polymer_green", bevel(cheek, 0.0014, 2, 40))
# Butt spacers and the rubber pad.
for i, y in enumerate((BUTT + 0.0285, BUTT + 0.0225, BUTT + 0.0165)):
    g.add("body", "polymer_green", bevel(loft([section(y + d, 0.0226, 0.0668, -0.0898, 4.2) for d in (0.0, 0.0055)]), 0.0009, 2))
rubber = loft([section(y, w, t, b, 4.0) for y, w, t, b in ((BUTT + 0.0165, 0.0232, 0.0675, -0.0905), (BUTT + 0.0050, 0.0232, 0.0675, -0.0905), (BUTT, 0.0200, 0.0640, -0.0870))])
g.add("body", "rubber_ribs", bevel(rubber, 0.0013, 2))
# The bolts that hold the two halves together, and the seam between them on top.
for y, z, half in ((-0.330, 0.040, 0.0220), (-0.330, -0.064, 0.0220), (-0.212, -0.047, 0.0220), (-0.190, 0.038, 0.0220), (-0.068, 0.020, 0.0240), (0.014, 0.016, 0.0268),
                   (0.140, 0.014, 0.0272), (0.176, 0.030, 0.0294), (0.358, 0.022, 0.0250), (-0.062, -0.048, 0.0220)):
    for s in (-1, 1):
        g.add("body", "dark", rod((s * (half - 0.0012), y, z), (s * (half + 0.0003), y, z), 0.0062, n=14))
        g.add("body", "steel_grey", screw((s * (half - 0.0006), y, z), (s, 0, 0), 0.0046, 0.0010, "hex"))
g.add("body", "dark", box((0, -0.248, 0.0651), (0.00055, 0.150, 0.0006)))
g.add("body", "white_paint", text("L96  0283", (-0.02205, -0.225, 0.0490), 0.0056, (-1, 0, 0), (0, -1, 0), 0.00005))
# Sling studs, and the swivels in them.
for y, z in ((0.318, -0.0095), (-0.300, -0.0870)):
    g.add("body", "steel_grey", rod((0, y, z + 0.003), (0, y, z - 0.008), 0.0054, n=14))
    g.add("body", "steel_grey", sling_loop((0, y, z - 0.007), 0.022, 0.014, 0.0017))

# ---------------------------------------------------------------- action: a round steel tube with its port
action = turned(0, BORE, BACK, [(BACK, 0.0165), (BACK + 0.004, ACTION_R), (FRONT - 0.020, ACTION_R), (FRONT - 0.016, ACTION_R + 0.0016), (FRONT, ACTION_R + 0.0016), (FRONT + 0.004, ACTION_R)], 32)
port = bevel(box((0.0170, 0.038, BORE + 0.0080), (0.024, 0.086, 0.0200)), 0.0070, 2)
cut(action, port, rod((0, BACK - 0.01, BORE), (0, FRONT - 0.030, BORE), 0.0112, n=24), box((0.012, BACK + 0.012, BORE - 0.004), (0.020, 0.040, 0.0070)))
g.add("body", "steel", bevel(action, 0.0007, 2, 40))
g.add("body", "dark", rod((-0.004, -0.008, BORE), (-0.004, 0.100, BORE), 0.0104, n=20))
g.add("body", "steel", bevel(box((0, 0.020, BORE + ACTION_R - 0.0004), (0.0150, 0.190, 0.0045)), 0.0012, 2))
for y in (-0.064, -0.020, 0.040, 0.112):
    g.add("body", "steel_grey", screw((0, y, BORE + ACTION_R + 0.0016), (0, 0, 1), 0.0028, 0.0010, "hex"))
# Safety catch at the rear right.
g.add("body", "steel_grey", bevel(prism([(-0.098, 0.052), (-0.080, 0.050), (-0.074, 0.056), (-0.082, 0.063), (-0.098, 0.062)], 0.0022, 0.0196), 0.0011, 2))
g.add("body", "red_paint", rod((0.0184, -0.068, 0.052), (0.0189, -0.068, 0.052), 0.0024, n=10))

# ---------------------------------------------------------------- the bolt: body, shroud, handle and ball knob
g.add("bolt", "bright", bevel(rod((0, -0.086, BORE), (0, 0.090, BORE), 0.0106, n=24), 0.0010, 2))
for y in (-0.004, 0.030, 0.064):
    g.add("bolt", "dark", box((0.0103, y, BORE + 0.0026), (0.0006, 0.022, 0.0016)))
g.add("bolt", "steel_grey", bevel(box((0.0104, 0.070, BORE - 0.002), (0.0022, 0.024, 0.0050)), 0.0006, 2))
shroud = turned(0, BORE, -0.125, [(-0.125, 0.0090), (-0.120, 0.0128), (-0.100, 0.0140), (-0.098, 0.0160), (-0.090, 0.0160)], 24)
g.add("bolt", "steel", bevel(shroud, 0.0007, 2))
g.add("bolt", "steel_grey", knob((0, -0.135, BORE), (0, -0.124, BORE), 0.0072, 12))
g.add("bolt", "steel", bevel(rod((0, -0.094, BORE), (0, -0.074, BORE), 0.0130, n=24), 0.0008, 2))
KNOB = (0.0545, -0.082, 0.0245)
stem = smooth_path([(0.0090, -0.0810, BORE - 0.001), (0.0230, -0.0815, 0.0520), (0.0360, -0.0820, 0.0420), (0.0500, -0.0820, 0.0285)], 5)
g.add("bolt", "bright", sweep(stem, round_section(0.0052, 12), up=(0, 1, 0)))
ball = turned(KNOB[0], KNOB[2], KNOB[1] - 0.0128, [(KNOB[1] - 0.0128, 0.0010), (KNOB[1] - 0.0110, 0.0072), (KNOB[1] - 0.0060, 0.0118), (KNOB[1], 0.0130),
                                                   (KNOB[1] + 0.0060, 0.0118), (KNOB[1] + 0.0110, 0.0072), (KNOB[1] + 0.0128, 0.0010)], 24)
g.add("bolt", "polymer_stipple", ball)

# ---------------------------------------------------------------- trigger, guard, magazine catch
bow = sweep([(0, y, z) for y, z in smooth_path([(-0.0220, 0.0060), (-0.0230, -0.0120), (-0.0130, -0.0290), (0.0060, -0.0325), (0.0250, -0.0300), (0.0340, -0.0180), (0.0350, -0.0040)], 4)],
            flat_section(0.0120, 0.0028))
g.add("body", "steel", bevel(bow, 0.0007, 2))
g.add("body", "steel_grey", bevel(prism([(0.028, -0.004), (0.035, -0.004), (0.033, -0.022), (0.026, -0.026), (0.023, -0.022), (0.028, -0.016)], 0.0050), 0.0010, 2))
g.add("body", "steel", bevel(box((0, 0.008, -0.0030), (0.0160, 0.064, 0.0075)), 0.0016, 2))
g.add("trigger", "steel_grey", trigger(top=0.006, bottom=-0.0220, half=0.0034))

# ---------------------------------------------------------------- the heavy barrel
barrel = turned(0, BORE, FRONT - 0.004, [(FRONT - 0.004, 0.0170), (0.200, 0.0170), (0.230, 0.0150), (MUZZLE - 0.020, 0.0118), (MUZZLE - 0.018, 0.0128),
                                        (MUZZLE - 0.002, 0.0128), (MUZZLE, 0.0114), (MUZZLE, 0.0058), (MUZZLE - 0.006, 0.0040), (MUZZLE - 0.03, 0.0040)], 32)
g.add("body", "steel", bevel(barrel, 0.0006, 1, 40))
g.add("body", "dark", rod((0, MUZZLE - 0.024, BORE), (0, MUZZLE - 0.020, BORE), 0.0042, n=16))
# Ramp for the folding front sight.
g.add("body", "steel", bevel(prism([(0.758, BORE + 0.010), (0.790, BORE + 0.010), (0.786, BORE + 0.021), (0.772, BORE + 0.021)], 0.0050), 0.0012, 2))
g.add("body", "steel", rod((0, 0.756, BORE), (0, 0.792, BORE), 0.0138, n=24))

# ---------------------------------------------------------------- bipod, folded forward under the barrel
g.add("body", "paint_black", bevel(box((0, 0.368, 0.0100), (0.030, 0.030, 0.026)), 0.0050, 2))
g.add("body", "steel_grey", rod((-0.027, 0.374, 0.0140), (0.027, 0.374, 0.0140), 0.0050, n=14))
for s in (-1, 1):
    x = s * 0.0215
    g.add("body", "paint_black", bevel(box((x, 0.378, 0.0140), (0.0110, 0.028, 0.0170)), 0.0026, 2))
    g.add("body", "paint_black", rod((x, 0.385, 0.0140), (x, 0.530, 0.0180), 0.0072, n=16))
    g.add("body", "steel", rod((x, 0.528, 0.0180), (x, 0.605, 0.0200), 0.0048, n=14))
    g.add("body", "steel_grey", knob((x, 0.522, 0.0178), (x, 0.536, 0.0182), 0.0086, 12))
    g.add("body", "rubber_ribs", rod((x, 0.603, 0.0200), (x, 0.628, 0.0206), 0.0078, n=14))
    g.add("body", "steel_grey", screw((s * 0.0268, 0.374, 0.0140), (s, 0, 0), 0.0044, 0.0012, "slot"))
g.add("body", "steel_grey", spring((-0.016, 0.394, 0.006), (0.016, 0.394, 0.006), 0.0032, 0.0008, 6))

# ---------------------------------------------------------------- 6x42 telescope on two rings
body = turned(0, SCOPE_Z, EYE, [(EYE, 0.0190), (EYE + 0.001, 0.0212), (EYE + 0.060, 0.0212), (EYE + 0.074, 0.0188), (EYE + 0.096, 0.0150), (0.088 + 0.040, 0.0150),
              (0.152, 0.0228), (0.158, 0.0244), (OBJECTIVE - 0.001, 0.0250), (OBJECTIVE, 0.0240)], 32)
open_ends(body, SCOPE_Z, EYE, OBJECTIVE, 0.0175, 0.0218, deep=0.034)
g.add("body", "paint_black", bevel(body, 0.0006, 1, 40))
lenses(g, SCOPE_Z, EYE, OBJECTIVE, 0.0175, 0.0218, deep=0.026)
g.add("body", "rubber", bevel(pipe((0, EYE + 0.006, SCOPE_Z), (0, EYE - 0.010, SCOPE_Z), 0.0224, 0.0182, depth=0.014), 0.0012, 2))
g.add("body", "rubber_ribs", turned(0, SCOPE_Z, EYE + 0.030, [(EYE + 0.030, 0.0212), (EYE + 0.032, 0.0234), (EYE + 0.050, 0.0234), (EYE + 0.052, 0.0212)], 28))
g.add("body", "paint_black", bevel(box((0, 0.020, SCOPE_Z), (0.0322, 0.040, 0.0322)), 0.0070, 3))
turret(g, (0, 0.020, SCOPE_Z), (0, 0, 1), 0.0148, 0.0140, 0.0160, "1246", 18)
turret(g, (0, 0.020, SCOPE_Z), (1, 0, 0), 0.0148, 0.0122, 0.0130, "024", 14)
turret(g, (0, 0.020, SCOPE_Z), (-1, 0, 0), 0.0148, 0.0112, 0.0085, "", 12)
for y in RINGS:
    ring_mount(g, y, SCOPE_Z, BORE + ACTION_R + 0.001, 0.0150, wide=0.020)

# ---------------------------------------------------------------- 5-round magazine
body, base = magazine(MAG_Y, MAG_TOP, MAG_LONG, depth=MAG_DEPTH - 0.0012, half=0.0142, ribs=((-0.60, -0.16), (0.16, 0.60)), base=0.0090, flare=0.0020)
g.add("magazine", "steel", body)
g.add("magazine", "paint_black", base)
for s in (-1, 1):
    g.add("magazine", "steel_grey", bevel(box((s * 0.0110, MAG_Y - 0.004, MAG_TOP + 0.003), (0.0046, 0.052, 0.0062), (0, s * -24, 0)), 0.0008, 2))
cartridge(g, "magazine", (0.0016, MAG_Y - 0.036, MAG_TOP + 0.0040), "7.62x51")
cartridge(g, "round", (0.0, 0.0, 0.0), "7.62x51")

load = magazine_end(MAG_Y, MAG_TOP, MAG_LONG, t=0.070)
for name, at in {"sight_rear": (0, EYE, SCOPE_Z), "sight_front": (0, OBJECTIVE, SCOPE_Z), "muzzle": (0, MUZZLE, BORE), "port": (0.020, 0.040, BORE + 0.008),
                 "handle": KNOB, "grip": (0, -0.055, -0.040), "guard": (0, 0.262, -0.010), "load_point": (0, load[0], load[1]), "trigger_pivot": (0, 0.002, 0.008),
                 "hinge_bolt": (0, KNOB[1], BORE)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="BOLT", handle_pull=(0, -0.092, 0), bolt_travel=0.092, bolt_lift=62,
         locks_open=False, eye_relief=0.09, grip_lean=23, guard_half=0.0295)
