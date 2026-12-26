"""SVD Dragunov: long thin barrel, skeleton wooden stock with a cheek pad, slotted wooden handguard, PSO-1 4x24 sight."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _snipers import *

# Real measure: 1.225 m overall, 620 mm barrel, 7.62x54R, 10-round curved box, sight 375 mm long.
BUTT, MUZZLE = -0.362, 0.863
BACK, FRONT, HALF = -0.120, 0.176, 0.0166
GUARD_END, GAS_Y, SIGHT_Y, HIDER = 0.395, 0.418, 0.760, 0.792
BORE, TUBE_Z = 0.052, 0.0815
SCOPE_Z, EYE, OBJECTIVE, SIDE = 0.130, -0.112, 0.232, -0.004
MAG_Y, MAG_TOP, MAG_LONG, MAG_DEPTH, CURVE = 0.098, 0.028, 0.128, 0.0385, 0.46

g = Gun("dragunov")

# ---------------------------------------------------------------- milled-flat receiver
shell = prism([(BACK, 0.019), (BACK + 0.008, 0.013), (0.162, 0.013), (FRONT, 0.024), (FRONT, 0.061), (BACK, 0.061)], HALF)
port = box((0.0165, 0.056, 0.0635), (0.012, 0.102, 0.021))
reliefs = [bevel(box((s * HALF, 0.102, 0.0315), (0.0026, 0.092, 0.0175)), 0.0012, 2) for s in (-1, 1)]
flats = [bevel(box((s * HALF, -0.055, 0.0345), (0.0020, 0.080, 0.0150)), 0.0009, 2) for s in (-1, 1)]
cut(shell, box((0, MAG_Y, 0.012), (0.0272, MAG_DEPTH * 2 + 0.006, 0.030)), port, *reliefs, *flats)
g.add("body", "steel", bevel(shell, 0.0009, 2))
g.add("body", "dark", box((0, 0.054, 0.047), (0.027, 0.125, 0.019)))
for y, z, r in ((-0.104, 0.024, 0.0030), (-0.094, 0.048, 0.0028), (-0.004, 0.021, 0.0022), (0.030, 0.021, 0.0022), (0.158, 0.026, 0.0032), (0.166, 0.048, 0.0028), (0.056, 0.036, 0.0018)):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * (HALF - 0.0003), y, z), (s, 0, 0), r, 0.0009, "plain"))


# Top cover: a long pressed arch with ribs, open over the port.
def arch(y, w=0.0158, z0=0.0595, h=0.0278, grow=0.0):
    pts = []
    for i in range(17):
        a = math.pi * i / 16
        pts.append(((w + grow) * math.copysign(abs(math.cos(a)) ** 0.62, math.cos(a)), y, z0 + (h + grow) * abs(math.sin(a)) ** 0.72))
    return pts


opening = box((0.017, 0.056, 0.067), (0.012, 0.102, 0.0130))
cover = loft([arch(BACK + 0.001, 0.0138, h=0.0195), arch(BACK + 0.0045), arch(0.106), arch(0.109, 0.0150, h=0.0262)])
cut(cover, opening)
g.add("body", "steel", bevel(cover, 0.0005, 2))
for y in (-0.096, -0.068, -0.040, 0.066, 0.092):
    rib = loft([arch(y - 0.0036, grow=-0.0002), arch(y - 0.0017, grow=0.0007), arch(y + 0.0017, grow=0.0007), arch(y + 0.0036, grow=-0.0002)])
    if y > 0:
        cut(rib, box((0.017, 0.056, 0.067), (0.012, 0.102, 0.0130)))
    g.add("body", "steel", rib)
g.add("body", "steel_grey", bevel(box((0, BACK - 0.0022, 0.0680), (0.0080, 0.0056, 0.0090)), 0.0012, 2))
g.add("body", "white_paint", text("SV 6208", (-HALF - 0.00005, -0.030, 0.0500), 0.0050, (-1, 0, 0), (0, -1, 0), 0.00005))
g.add("body", "dark", text("1967", (-HALF - 0.00005, 0.140, 0.0500), 0.0060, (-1, 0, 0), (0, -1, 0), 0.00005))

# The long selector lever on the right, with its two marks.
lever = prism([(-0.070, 0.030), (-0.058, 0.029), (-0.042, 0.038), (0.022, 0.0495), (0.054, 0.0525), (0.059, 0.0560), (0.054, 0.0590), (0.012, 0.0575), (-0.050, 0.0488), (-0.068, 0.0420)], 0.0009, HALF + 0.0012)
g.add("body", "steel", bevel(lever, 0.0004, 2))
g.add("body", "steel_grey", screw((HALF - 0.0002, -0.059, 0.038), (1, 0, 0), 0.0064, 0.0030, "slot"))
g.add("body", "white_paint", text("C", (HALF + 0.00005, 0.064, 0.0485), 0.0048, (1, 0, 0), (0, 1, 0), 0.00005), text("F", (HALF + 0.00005, 0.064, 0.0405), 0.0048, (1, 0, 0), (0, 1, 0), 0.00005))
# Trigger guard, magazine catch, trigger.
bow = sweep([(0, y, z) for y, z in smooth_path([(-0.0170, 0.0145), (-0.0180, -0.0040), (-0.0130, -0.0215), (0.0060, -0.0250), (0.0300, -0.0245), (0.0395, -0.0200), (0.0420, -0.0060), (0.0425, 0.0145)], 3)],
            flat_section(0.0135, 0.0022))
g.add("body", "steel", bevel(bow, 0.0005, 2))
g.add("body", "steel_grey", bevel(prism([(0.0440, 0.015), (0.0525, 0.015), (0.0545, -0.004), (0.0520, -0.020), (0.0455, -0.0245), (0.0440, -0.0195), (0.0480, -0.006)], 0.0052), 0.0009, 2))
g.add("trigger", "steel_grey", trigger(top=0.015, bottom=-0.0170, half=0.0034))

# ---------------------------------------------------------------- bolt carrier and its handle
g.add("bolt", "bright", bevel(box((0.0118, 0.048, 0.0645), (0.0068, 0.090, 0.0130)), 0.0014, 2))
g.add("bolt", "steel_grey", bevel(box((0.0112, 0.092, 0.0645), (0.0076, 0.012, 0.0140)), 0.0012, 2))
g.add("bolt", "dark", box((0.01525, 0.040, 0.0645), (0.0006, 0.050, 0.0022)))
hook = smooth_path([(0.0120, 0.086, 0.0645), (0.0200, 0.086, 0.0648), (0.0265, 0.0840, 0.0662), (0.0325, 0.0795, 0.0690), (0.0352, 0.0742, 0.0716)], 6)
rings = []
for i, p in enumerate(hook):
    t = i / (len(hook) - 1)
    size = 0.0044 + 0.0007 * math.sin(t * math.pi) if t < 0.86 else 0.0046 * math.sqrt(max(1 - ((t - 0.86) / 0.142) ** 2, 0.0))
    along = (Vector(hook[min(i + 1, len(hook) - 1)]) - Vector(hook[max(i - 1, 0)])).normalized()
    side = Vector((0, 0, 1)).cross(along).normalized()
    high = along.cross(side)
    rings.append([tuple(Vector(p) + (side * math.cos(math.tau * k / 16) + high * math.sin(math.tau * k / 16) * 1.12) * size) for k in range(16)])
g.add("bolt", "bright", loft(rings))

# ---------------------------------------------------------------- rear sight on the barrel trunnion
block = prism([(0.110, 0.059), (FRONT + 0.008, 0.059), (FRONT + 0.009, 0.072), (0.180, 0.084), (0.150, 0.0900), (0.118, 0.0945), (0.110, 0.089)], 0.0116)
g.add("body", "steel", bevel(block, 0.0009, 2))
g.add("body", "steel_grey", bevel(prism([(0.118, 0.0945), (0.172, 0.0875), (0.176, 0.0893), (0.174, 0.0915), (0.124, 0.0990), (0.118, 0.0990)], 0.0058), 0.0004, 2))
blade = box((0, 0.121, 0.1005), (0.0160, 0.0038, 0.0064))
cut(blade, box((0, 0.121, 0.1040), (0.0040, 0.012, 0.0046)))
g.add("body", "steel", bevel(blade, 0.0004, 2))
g.add("body", "steel_grey", bevel(box((0, 0.148, 0.0945), (0.0170, 0.0085, 0.0062), (-8, 0, 0)), 0.0009, 2))
for y in (0.132, 0.140, 0.156, 0.164):
    g.add("body", "white_paint", box((-0.0020, y, 0.0948 - (y - 0.14) * 0.14), (0.0048, 0.0008, 0.0006)))

# ---------------------------------------------------------------- wooden handguard, in two halves with long slots
lower = stock_of([(FRONT + 0.006, 0.0198, 0.0590, 0.0230), (FRONT + 0.010, 0.0212, 0.0593, 0.0205), (0.240, 0.0222, 0.0595, 0.0208),
                  (0.330, 0.0196, 0.0592, 0.0262), (GUARD_END - 0.004, 0.0172, 0.0590, 0.0315), (GUARD_END, 0.0160, 0.0586, 0.0325)], 3.2, 28)
upper = stock_of([(FRONT + 0.006, 0.0182, 0.0965, 0.0612), (FRONT + 0.010, 0.0198, 0.0990, 0.0612), (0.240, 0.0206, 0.1000, 0.0612),
                  (0.330, 0.0182, 0.0965, 0.0612), (GUARD_END - 0.004, 0.0160, 0.0935, 0.0612), (GUARD_END, 0.0148, 0.0925, 0.0614)], 2.5, 28)
for half, rows in ((lower, ((0.0435, (0.214, 0.262, 0.310, 0.355)),)), (upper, ((0.0760, (0.214, 0.262, 0.310, 0.355)),))):
    cutters = [bevel(box((0, y, z), (0.060, 0.036, 0.0072)), 0.0034, 2, 60) for z, ys in rows for y in ys]
    cut(half, *cutters)
# Hollow inside, so the slots show the barrel and the gas tube.
cut(lower, rod((0, 0.19, BORE + 0.001), (0, GUARD_END - 0.012, BORE + 0.001), 0.0150, n=24))
cut(upper, rod((0, 0.19, TUBE_Z - 0.003), (0, GUARD_END - 0.012, TUBE_Z - 0.003), 0.0140, n=24))
g.add("body", "wood", bevel(lower, 0.0010, 2, 40), bevel(upper, 0.0010, 2, 40))
g.add("body", "dark", rod((0, 0.19, TUBE_Z - 0.002), (0, GUARD_END - 0.02, TUBE_Z - 0.002), 0.0112, n=16))
# Top vent slots of the upper half.
for y in (0.238, 0.286, 0.334):
    g.add("body", "dark", bevel(box((0, y, 0.0993 - max(y - 0.24, 0) * 0.039), (0.0056, 0.026, 0.0018)), 0.0009, 2))
# Steel ferrules: at the receiver end and the sprung cap at the front.
g.add("body", "steel", bevel(loft([section(y, 0.0214, 0.0602, 0.0200, 3.2) for y in (FRONT - 0.001, FRONT + 0.0075)]), 0.0007, 2))
g.add("body", "steel", bevel(loft([section(y, 0.0196, 0.1000, 0.0606, 2.5) for y in (FRONT - 0.001, FRONT + 0.0075)]), 0.0007, 2))
g.add("body", "steel", bevel(loft([section(GUARD_END - 0.001, 0.0176, 0.0590, 0.0300, 3.0), section(GUARD_END + 0.013, 0.0166, 0.0590, 0.0320, 3.0)]), 0.0009, 2))
g.add("body", "steel", bevel(loft([section(GUARD_END - 0.001, 0.0162, 0.0945, 0.0606, 2.5), section(GUARD_END + 0.010, 0.0150, 0.0930, 0.0606, 2.5)]), 0.0007, 2))
g.add("body", "steel_grey", screw((0.0170, GUARD_END + 0.006, 0.047), (1, 0, 0), 0.0034, 0.0016, "slot"))

# ---------------------------------------------------------------- barrel, gas block, front sight, flash hider
g.add("body", "steel", turned(0, BORE, FRONT - 0.004, [(FRONT - 0.004, 0.0136), (GUARD_END + 0.004, 0.0126), (GUARD_END + 0.010, 0.0092), (0.560, 0.0083), (SIGHT_Y, 0.0074), (HIDER + 0.002, 0.0074)], 28))
g.add("body", "steel", rod((0, GUARD_END, TUBE_Z), (0, GAS_Y - 0.010, TUBE_Z), 0.0092))
neck = prism([(GAS_Y - 0.014, 0.045), (GAS_Y + 0.022, 0.045), (GAS_Y + 0.024, 0.056), (GAS_Y + 0.006, 0.079), (GAS_Y + 0.005, 0.0905), (GAS_Y - 0.014, 0.0905)], 0.0096)
g.add("body", "steel", bevel(neck, 0.0022, 3))
g.add("body", "steel", rod((0, GAS_Y - 0.012, BORE), (0, GAS_Y + 0.024, BORE), 0.0126), rod((0, GAS_Y - 0.018, TUBE_Z), (0, GAS_Y + 0.004, TUBE_Z), 0.0112))
g.add("body", "steel_grey", knob((0, GAS_Y + 0.004, TUBE_Z), (0, GAS_Y + 0.012, TUBE_Z), 0.0082, 10, 0.0009))
# Bayonet lug under the barrel behind the sight.
g.add("body", "steel", bevel(prism([(SIGHT_Y - 0.052, BORE - 0.006), (SIGHT_Y - 0.028, BORE - 0.006), (SIGHT_Y - 0.030, BORE - 0.017), (SIGHT_Y - 0.048, BORE - 0.017)], 0.0044), 0.0012, 2))
g.add("body", "steel", rod((0, SIGHT_Y - 0.056, BORE), (0, SIGHT_Y - 0.026, BORE), 0.0100))
g.add("body", "steel", rod((0, SIGHT_Y - 0.020, BORE), (0, SIGHT_Y + 0.022, BORE), 0.0122))
tower = prism([(SIGHT_Y - 0.016, 0.060), (SIGHT_Y + 0.018, 0.060), (SIGHT_Y + 0.010, 0.0870), (SIGHT_Y - 0.008, 0.0870)], 0.0062)
g.add("body", "steel", bevel(tower, 0.0016, 2))
g.add("body", "steel", bevel(ears((0, SIGHT_Y + 0.001, 0.0975), 0.0122, 0.0024, 0.0150, 140, 400, 28), 0.0005, 2))
g.add("body", "steel_grey", rod((0, SIGHT_Y + 0.001, 0.085), (0, SIGHT_Y + 0.001, 0.102), 0.0019, 0.0013, n=12))
hider = turned(0, BORE, HIDER, [(HIDER, 0.0092), (HIDER + 0.006, 0.0118), (MUZZLE - 0.006, 0.0118), (MUZZLE - 0.004, 0.0106), (MUZZLE, 0.0106), (MUZZLE, 0.0055), (MUZZLE - 0.03, 0.0055)], 24)
slits = []
for i in range(5):
    slit = box((0, HIDER + 0.035, BORE + 0.0105), (0.0030, 0.042, 0.010))
    slits.append(turn(bevel(slit, 0.0014, 3), 36 + i * 72, "Y", (0, 0, BORE)))
cut(hider, *slits)
g.add("body", "steel", bevel(hider, 0.0004, 1))
g.add("body", "dark", rod((0, HIDER + 0.008, BORE), (0, HIDER + 0.060, BORE), 0.0060))
# Sling loops: on the gas block and under the butt.
wire_loop(g, [(-0.009, GAS_Y + 0.006, 0.048), (-0.018, GAS_Y + 0.006, 0.047), (-0.020, GAS_Y + 0.006, 0.033), (-0.014, GAS_Y + 0.006, 0.026), (-0.006, GAS_Y + 0.006, 0.040)])

# ---------------------------------------------------------------- the skeleton stock, grip and cheek pad
outline = [(BACK + 0.001, 0.0585), (-0.150, 0.0520)] + [(-0.215, 0.0495), (-0.300, 0.0445), (BUTT + 0.008, 0.0415), (BUTT + 0.008, -0.0865), (-0.335, -0.0850)]
outline += smooth_path([(-0.300, -0.0790), (-0.210, -0.0685), (-0.150, -0.0700), (-0.108, -0.0860), (-0.082, -0.0980)], 3)
outline += [(-0.052, -0.0975), (-0.044, -0.0900)] + smooth_path([(-0.0400, -0.0700), (-0.0290, -0.0330), (-0.0180, -0.0020), (-0.0110, 0.0120)], 3)
outline += [(-0.0200, 0.0150), (BACK + 0.001, 0.0150)]
wood = prism(outline, 0.0172)
hole = smooth_path([(-0.0880, -0.0300), (-0.0840, -0.0060), (-0.0980, 0.0030), (-0.1400, 0.0100), (-0.2200, 0.0090), (-0.3050, 0.0020), (-0.3280, -0.0180),
                    (-0.3200, -0.0480), (-0.2800, -0.0540), (-0.2000, -0.0445), (-0.1500, -0.0460), (-0.1100, -0.0680), (-0.0940, -0.0640), (-0.0880, -0.0300)], 3)[:-1]
cut(wood, prism(hole, 0.04))
g.add("body", "wood", bevel(wood, 0.0062, 3, 40))
# Palm swell on the grip.
swell = loft([oval((0, y, z), w, d, n=28, power=2.4, tilt=-25) for y, z, w, d in ((-0.040, -0.014, 0.0172, 0.010), (-0.050, -0.030, 0.0196, 0.012), (-0.062, -0.058, 0.0200, 0.012), (-0.072, -0.080, 0.0182, 0.010))])
g.add("body", "wood_grip_checker", bevel(swell, 0.0009, 2, 45))
g.add("body", "steel_grey", screw((0, -0.0660, -0.0972), (0, 0, -1), 0.0060, 0.0012, "slot"))
# Butt plate with its two screws.
plate = loft([section(y, w, t, b, 4.0) for y, w, t, b in ((BUTT + 0.0088, 0.0180, 0.0425, -0.0875), (BUTT + 0.002, 0.0180, 0.0425, -0.0875), (BUTT, 0.0162, 0.0405, -0.0850))])
g.add("body", "rubber_ribs", bevel(plate, 0.0010, 2))
for z in (0.026, -0.070):
    g.add("body", "steel_grey", screw((0, BUTT, z), (0, -1, 0), 0.0048, 0.0006, "slot"))
for s in (-1, 1):
    for y, z in ((-0.142, 0.033), (-0.326, -0.067)):
        g.add("body", "steel_grey", screw((s * 0.0170, y, z), (s, 0, 0), 0.0036, 0.0008, "slot"))
wire_loop(g, [(-0.012, -0.300, -0.078), (-0.016, -0.300, -0.092), (0.000, -0.300, -0.096), (0.016, -0.300, -0.092), (0.012, -0.300, -0.078)], 0.0017)
# Cheek pad: a padded saddle over the comb, held by two straps.
pad = stock_of([(-0.310, 0.0150, 0.0560, 0.0330), (-0.300, 0.0212, 0.0640, 0.0270), (-0.245, 0.0222, 0.0685, 0.0285), (-0.190, 0.0212, 0.0680, 0.0330), (-0.180, 0.0160, 0.0620, 0.0380)], 2.7)
g.add("body", "polymer_stipple", bevel(pad, 0.0012, 2, 40))
for y in (-0.214, -0.282):
    g.add("body", "rubber", bevel(loft([section(y + dy, 0.0230, 0.0692, 0.0090, 3.2) for dy in (-0.006, 0.006)]), 0.0008, 2))
    g.add("body", "steel_grey", bevel(box((-0.0238, y, 0.034), (0.0026, 0.0150, 0.0100)), 0.0008, 2), screw((-0.0250, y, 0.034), (-1, 0, 0), 0.0028, 0.0008, "plain"))

# ---------------------------------------------------------------- PSO-1 sight on its side bracket
body = turned(SIDE, SCOPE_Z, EYE + 0.040, [(EYE + 0.040, 0.0150), (EYE + 0.042, 0.0188), (EYE + 0.082, 0.0188), (EYE + 0.088, 0.0164), (-0.004, 0.0164),
              (0.000, 0.0150), (0.108, 0.0150), (0.128, 0.0205), (0.160, 0.0212), (0.162, 0.0200), (0.164, 0.0222), (OBJECTIVE - 0.0012, 0.0228), (OBJECTIVE, 0.0218)], 28)
open_ends(body, SCOPE_Z, EYE + 0.040, OBJECTIVE, 0.0130, 0.0192, SIDE, deep=0.034)
g.add("body", "paint_black", bevel(body, 0.0006, 1, 40))
# The long rubber eyecup, flaring to the eye.
cup = turned(SIDE, SCOPE_Z, EYE, [(EYE + 0.052, 0.0192), (EYE + 0.040, 0.0192), (EYE + 0.032, 0.0170), (EYE + 0.022, 0.0196), (EYE + 0.010, 0.0232), (EYE, 0.0238)], 36)
cut(cup, turned(SIDE, SCOPE_Z, EYE - 0.01, [(EYE - 0.01, 0.0208), (EYE + 0.022, 0.0140), (EYE + 0.06, 0.0140)], 32))
g.add("body", "rubber", bevel(cup, 0.0008, 1, 40))
lenses(g, SCOPE_Z, EYE + 0.036, OBJECTIVE, 0.0130, 0.0192, SIDE, deep=0.028)
g.add("body", "rubber_ribs", turned(SIDE, SCOPE_Z, EYE + 0.056, [(EYE + 0.056, 0.0185), (EYE + 0.058, 0.0200), (EYE + 0.072, 0.0200), (EYE + 0.074, 0.0185)], 36))
for y in (0.165, 0.182):
    g.add("body", "steel", turned(SIDE, SCOPE_Z, y, [(y, 0.0221), (y + 0.001, 0.0231), (y + 0.004, 0.0231), (y + 0.005, 0.0221)], 24))
# Turret saddle with elevation drum on top and windage drum on the left.
g.add("body", "paint_black", bevel(box((SIDE, 0.042, SCOPE_Z), (0.0330, 0.048, 0.0320)), 0.0070, 3))
turret(g, (SIDE, 0.042, SCOPE_Z), (0, 0, 1), 0.0150, 0.0152, 0.0165, "246810", 22)
turret(g, (SIDE, 0.042, SCOPE_Z), (-1, 0, 0), 0.0150, 0.0128, 0.0140, "024", 18)
# Battery housing and the reticle lamp switch.
g.add("body", "paint_black", bevel(rod((SIDE - 0.020, -0.010, SCOPE_Z - 0.016), (SIDE - 0.020, 0.028, SCOPE_Z - 0.016), 0.0090, n=20), 0.0012, 2))
g.add("body", "steel_grey", knob((SIDE - 0.020, -0.016, SCOPE_Z - 0.016), (SIDE - 0.020, -0.010, SCOPE_Z - 0.016), 0.0082, 14))
g.add("body", "red_paint", rod((SIDE - 0.0292, 0.010, SCOPE_Z - 0.016), (SIDE - 0.0298, 0.010, SCOPE_Z - 0.016), 0.0022, n=10))
# Saddle under the tube, down the left of the receiver to the rail, with the clamp lever.
g.add("body", "paint_black", bevel(box((SIDE - 0.002, 0.042, SCOPE_Z - 0.020), (0.022, 0.086, 0.011)), 0.0022, 2))
arm = prism([(-0.012, 0.034), (0.098, 0.034), (0.092, 0.058), (0.080, 0.112), (0.004, 0.112), (-0.008, 0.058)], 0.0032, -HALF - 0.0050)
cut(arm, bevel(prism([(0.016, 0.066), (0.066, 0.066), (0.060, 0.098), (0.022, 0.098)], 0.02, -HALF - 0.0050), 0.0040, 2))
g.add("body", "paint_black", bevel(arm, 0.0012, 2))
g.add("body", "paint_black", bevel(box((-0.0165, 0.042, 0.1085), (0.020, 0.078, 0.007)), 0.0014, 2))
g.add("body", "steel", bevel(box((-HALF - 0.0016, 0.042, 0.040), (0.0040, 0.130, 0.020)), 0.0010, 2))
g.add("body", "steel_grey", bevel(prism([(0.006, 0.040), (0.018, 0.047), (0.076, 0.040), (0.078, 0.034), (0.070, 0.032), (0.016, 0.036)], 0.0022, -HALF - 0.0105), 0.0011, 2))
for y in (0.006, 0.082):
    g.add("body", "steel_grey", screw((-HALF - 0.0080, y, 0.051), (-1, 0, 0), 0.0036, 0.0012, "hex"))

# ---------------------------------------------------------------- 10-round magazine, ribbed in a lattice
body, base = magazine(MAG_Y, MAG_TOP, MAG_LONG, depth=MAG_DEPTH, half=0.0128, curve=CURVE, ribs=((-0.66, -0.12), (0.14, 0.68)), base=0.0065, flare=0.0016)
g.add("magazine", "steel", body)
g.add("magazine", "steel_grey", base)
for t in (0.030, 0.062, 0.094):
    y, z = magazine_end(MAG_Y, MAG_TOP, MAG_LONG, curve=CURVE, t=t)
    a = math.degrees(t / CURVE)
    for s in (-1, 1):
        g.add("magazine", "steel", bevel(box((s * 0.0124, y, z), (0.0018, MAG_DEPTH * 1.5, 0.0040), (a, 0, 0)), 0.0008, 1))
for s in (-1, 1):
    g.add("magazine", "steel_grey", bevel(box((s * 0.0100, MAG_Y - 0.010, MAG_TOP + 0.0050), (0.0045, 0.046, 0.0066), (0, s * -24, 0)), 0.0008, 2))
cartridge(g, "magazine", (0.0015, MAG_Y - 0.036, MAG_TOP + 0.0055), "7.62x54")
cartridge(g, "round", (0.0, 0.0, 0.0), "7.62x54")

load = magazine_end(MAG_Y, MAG_TOP, MAG_LONG, curve=CURVE, t=0.082)
for name, at in {"sight_rear": (0, EYE + 0.02, SCOPE_Z), "sight_front": (0, OBJECTIVE, SCOPE_Z), "muzzle": (0, MUZZLE, BORE), "port": (0.018, 0.058, 0.066),
                 "handle": (0.037, 0.080, 0.067), "grip": (0, -0.055, -0.040), "guard": (0, 0.265, 0.021), "load_point": (0, load[0], load[1]), "trigger_pivot": (0, 0.002, 0.015)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_RIGHT", handle_pull=(0, -0.090, 0), load_rock=18, bolt_travel=0.090,
         locks_open=True, eye_relief=0.09, grip_lean=25, guard_half=0.022)
