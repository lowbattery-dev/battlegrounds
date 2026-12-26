"""High Standard HS-10: black bullpup shotgun with a flashlight and sights on its carry handle. 0.69 m."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _heavy import *

# Real sizes (m): overall 0.69 (27 in), barrel 0.46 (18 in), shell about 52 mm wide. The action sits
# behind the pistol grip, inside a plastic body that ends in a round butt plate which turns.
g = Gun("hs10")
BORE, TUBE = 0.0520, 0.0180
MUZZLE = 0.372
BUTT = -0.312
SIGHT = 0.1780
LAMP = 0.1340
HALF = 0.0260
TOP = 0.0840

# ---------------------------------------------------------------- the moulded body
outline = [(BUTT + 0.012, -0.030), (-0.262, -0.034), (-0.180, -0.020), (-0.110, -0.006), (-0.040, -0.002), (0.070, -0.002), (0.112, 0.012),
           (0.176, 0.026), (0.182, 0.066), (0.160, TOP), (-0.262, TOP), (BUTT + 0.012, 0.076)]
body = prism(outline, HALF)
port = box((HALF, -0.140, 0.0560), (0.022, 0.086, 0.028))
load = bevel(box((0, -0.140, -0.012), (0.026, 0.092, 0.030)), 0.006, 3)
hollows = [box((s * (HALF + 0.0030), -0.205, 0.016), (0.009, 0.100, 0.030)) for s in (-1, 1)]
hollows += [box((s * (HALF + 0.0030), 0.078, 0.052), (0.008, 0.090, 0.024)) for s in (-1, 1)]
for h in hollows:
    bevel(h, 0.011, 3)
cut(body, port, load, *hollows)
keep(body, slices([(y, HALF + 0.0004, TOP + 0.0004, -0.070, 3.6) for y in (BUTT - 0.02, 0.20)], 32))
g.add("body", "polymer", bevel(body, 0.0042, 3))
g.add("body", "dark", box((0.008, -0.140, 0.0560), (0.028, 0.088, 0.027)), box((0, -0.140, 0.0070), (0.025, 0.090, 0.012)))
g.add("body", "steel_grey", bevel(box((0, -0.146, -0.0010), (0.0180, 0.070, 0.0028), (3, 0, 0)), 0.0008, 2))
g.add("bolt", "bright", bevel(box((0.0185, -0.136, 0.0565), (0.0080, 0.080, 0.0230)), 0.0024, 3))
g.add("bolt", "steel_grey", bevel(box((0.0228, -0.118, 0.0565), (0.0018, 0.030, 0.0060)), 0.0006, 1))
g.add("body", "steel", sweep([(HALF + 0.0002, y, z) for y, z in ((-0.186, 0.040), (-0.094, 0.040), (-0.094, 0.072), (-0.186, 0.072), (-0.186, 0.040))], round_section(0.0014, 8)))
# The case deflector behind the port.
g.add("body", "polymer", bevel(prism([(-0.208, 0.040), (-0.190, 0.042), (-0.190, 0.070), (-0.206, 0.064)], 0.0050, HALF + 0.0030), 0.0022, 2))
for s in (-1, 1):
    x = s * HALF
    # The mould seam round the shell, the screws holding the halves together and the two action pins.
    g.add("body", "dark", line([(BUTT + 0.016, 0.0445), (-0.214, 0.0445)], x, 0.0005), line([(-0.080, 0.0445), (0.026, 0.0445)], x, 0.0005), line([(0.130, 0.0445), (0.178, 0.0445)], x, 0.0005))
    for y, z in ((-0.282, 0.062), (-0.282, -0.012), (-0.082, 0.070), (0.008, 0.070), (0.150, 0.062), (0.150, 0.030)):
        g.add("body", "steel_grey", screw((x, y, z), (s, 0, 0), 0.0046, 0.0008, "hex"))
    for y, z in ((-0.062, 0.020), (0.052, 0.018)):
        g.add("body", "steel", screw((x, y, z), (s, 0, 0), 0.0036, 0.0012, "plain"))
    g.add("body", "polymer_ribs", bevel(box((s * (HALF - 0.0014), -0.205, 0.016), (0.0040, 0.076, 0.020)), 0.0016, 2))
g.add("body", "white_paint", text("HS 10-B  12 GA", (-HALF + 0.0016, 0.078, 0.052), 0.0072, (-1, 0, 0), (0, -1, 0), 0.0001))
g.add("body", "white_paint", text("A 002617", (-HALF - 0.0001, -0.140, 0.026), 0.0055, (-1, 0, 0), (0, -1, 0), 0.0001))
    # Stiffening ribs moulded along the belly and over the action.
    for pts in ([(-0.100, 0.018), (-0.075, 0.008), (0.090, 0.008), (0.120, 0.022)], [(-0.250, 0.0785), (0.150, 0.0785)], [(-0.262, -0.022), (-0.190, -0.008), (-0.120, 0.004)]):
        g.add("body", "polymer", line(pts, x, 0.0022, 8))
# Bolt release on the left.
g.add("body", "steel_grey", bevel(box((-HALF - 0.0022, -0.072, 0.050), (0.0058, 0.024, 0.012)), 0.0020, 2))
g.add("body", "steel_grey", bevel(box((-HALF - 0.0050, -0.072, 0.050), (0.0018, 0.015, 0.0080)), 0.0006, 1))

# ---------------------------------------------------------------- the butt plate, which turns
g.add("body", "polymer", bevel(lathe((0, BUTT + 0.016, 0.022), (0, BUTT, 0.022), [(0, 0.030), (0.004, 0.034), (0.016, 0.034)], 32), 0.0012, 2, 40))
plate = lathe((0, BUTT + 0.001, 0.022), (0, BUTT - 0.024, 0.022), [(0, 0.046), (0.002, 0.058), (0.012, 0.059), (0.016, 0.054)], 44)
g.add("body", "rubber_ribs", bevel(plate, 0.0018, 2, 40))
g.add("body", "steel_grey", screw((0, BUTT - 0.023, 0.022), (0, -1, 0), 0.0085, 0.0018, "hex"))
g.add("body", "steel", round_band(BUTT + 0.0005, BUTT + 0.006, 0.022, 0.0360))

# ---------------------------------------------------------------- barrel, tube and fore-end
barrel = lathe((0, 0.170, BORE), (0, MUZZLE, BORE), [(0, 0.0148), (0.040, 0.0140), (0.044, 0.0126), (MUZZLE - 0.170, 0.0122), (MUZZLE - 0.170, 0.0094), (0.110, 0.0094)], 32)
g.add("body", "steel", bevel(barrel, 0.0005, 1, 40))
g.add("body", "dark", rod((0, 0.310, BORE), (0, 0.312, BORE), 0.0096, n=24))
g.add("body", "steel", rod((0, 0.170, TUBE), (0, 0.318, TUBE), 0.0128, n=28))
g.add("body", "steel_grey", knob((0, 0.312, TUBE), (0, 0.336, TUBE), 0.0148, 22, 0.0008))
g.add("body", "steel", bevel(prism([(0.296, TUBE), (0.312, TUBE), (0.312, BORE), (0.296, BORE)], 0.0095), 0.0016, 2))
g.add("body", "steel", round_band(0.296, 0.312, BORE, 0.0148), round_band(0.296, 0.312, TUBE, 0.0148))
rows = [(0.172, 0.0255, 0.0420, -0.0040, 3.4), (0.184, 0.0280, 0.0440, -0.0100, 3.0), (0.270, 0.0266, 0.0430, -0.0090, 2.8), (0.287, 0.0250, 0.0425, -0.0140, 2.8), (0.294, 0.0205, 0.0400, -0.0090, 2.6)]
fore = slices(rows, 36)
grooves = [sweep([(s * 0.0292, y, z) for y in (0.192, 0.266)], round_section(0.0040, 10)) for s in (-1, 1) for z in (0.006, 0.018, 0.030)]
cut(fore, *grooves)
cut(fore, rod((0, 0.15, BORE), (0, 0.32, BORE), 0.0142, n=24))
g.add("body", "polymer", bevel(fore, 0.0009, 1, 45))
g.add("body", "steel_grey", sling_loop((0, 0.304, TUBE - 0.013), 0.022, 0.014, 0.0016))
g.add("body", "steel_grey", sling_loop((0, -0.250, -0.033), 0.024, 0.014, 0.0016))

# ---------------------------------------------------------------- pistol grip, guard and trigger
g.add("body", "polymer", grip((-0.050, 0.004), lean=16, length=0.108, width=0.0170, depth=0.0250, fingers=3))
panel = keep(grip((-0.050, 0.004), lean=16, length=0.108, width=0.0175, depth=0.0250, fingers=3),
             side([(-0.064, -0.018), (-0.038, -0.024), (-0.054, -0.082), (-0.090, -0.086)]))
g.add("body", "polymer_checker", panel)
g.add("body", "polymer", guard_bow([(-0.030, 0.000), (-0.030, -0.022), (-0.016, -0.038), (0.014, -0.040), (0.042, -0.035), (0.056, -0.018), (0.062, 0.002)], 0.0140, 0.0052))
g.add("body", "red_paint", bevel(rod((0.0150, 0.028, 0.0075), (0.0285, 0.028, 0.0075), 0.0045, n=14), 0.0010, 1))
g.add("trigger", "steel", trigger(0.0, 0.008, -0.023, 0.0036))

# ---------------------------------------------------------------- carry handle
for y0, y1 in ((-0.046, -0.014), (0.118, 0.150)):
    leg = prism([(y0 - 0.010, TOP - 0.002), (y1 + 0.010, TOP - 0.002), (y1, LAMP - 0.020), (y0, LAMP - 0.020)], 0.0090)
    g.add("body", "polymer", bevel(leg, 0.0026, 2))
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * 0.0090, (y0 + y1) / 2, TOP + 0.010), (s, 0, 0), 0.0038, 0.0008, "hex"))
bar = prism([(-0.052, 0.1040), (0.152, 0.1040), (0.160, 0.1120), (-0.060, 0.1120)], 0.0120)
g.add("body", "polymer", bevel(bar, 0.0032, 3))
g.add("body", "rubber_ribs", bevel(box((0, 0.052, 0.1038), (0.0250, 0.090, 0.0050)), 0.0022, 2))

# ---------------------------------------------------------------- the flashlight
lamp = lathe((0, -0.050, LAMP), (0, 0.176, LAMP), [(0, 0.0170), (0.004, 0.0215), (0.028, 0.0215), (0.031, 0.0240), (0.150, 0.0240),
    (0.175, 0.0325), (0.222, 0.0325), (0.226, 0.0310), (0.226, 0.0270), (0.204, 0.0250)], 40)
g.add("body", "paint_black", bevel(lamp, 0.0007, 2, 40))
g.add("body", "steel_grey", lathe((0, 0.158, LAMP), (0, 0.160, LAMP), [(0, 0.0), (0.0005, 0.012), (0.0018, 0.0250)], 32))
g.add("body", "glass", lathe((0, 0.172, LAMP), (0, 0.1735, LAMP), [(0, 0.0262), (0.0015, 0.0262)], 32))
g.add("body", "paint_black", knob((0, -0.050, LAMP), (0, -0.028, LAMP), 0.0228, 26, 0.0009))
g.add("body", "rubber", lathe((0, -0.049, LAMP), (0, -0.060, LAMP), [(0, 0.0130), (0.006, 0.0120), (0.010, 0.0080), (0.011, 0.0)], 24))
for y in (-0.020, 0.134):
    g.add("body", "steel", round_band(y - 0.008, y + 0.008, LAMP, 0.0262))
    g.add("body", "steel", bevel(box((0, y, LAMP - 0.0255), (0.0220, 0.016, 0.0060)), 0.0015, 2))
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * 0.0262, y, LAMP), (s, 0, 0), 0.0038, 0.0012, "hex"))

# ---------------------------------------------------------------- sights on the lamp
TOPSIDE = LAMP + 0.0240
g.add("body", "steel", bevel(prism([(-0.008, TOPSIDE - 0.003), (0.034, TOPSIDE - 0.003), (0.028, TOPSIDE + 0.008), (-0.004, TOPSIDE + 0.008)], 0.0095), 0.0010, 2))
g.add("body", "steel", notch(0.006, SIGHT, 0.0095, 0.0064, 0.0064, SIGHT - TOPSIDE - 0.006, 0.0042))
ramp = prism([(0.130, TOPSIDE - 0.002), (0.172, TOPSIDE - 0.002), (0.166, TOPSIDE + 0.0095), (0.150, TOPSIDE + 0.0095)], 0.0060)
g.add("body", "steel", bevel(ramp, 0.0010, 2))
g.add("body", "steel_grey", rod((0, 0.158, TOPSIDE + 0.008), (0, 0.158, SIGHT), 0.0020, 0.0017, n=14))
for s in (-1, 1):
    g.add("body", "steel", bevel(prism([(0.150, TOPSIDE + 0.006), (0.168, TOPSIDE + 0.006), (0.163, SIGHT + 0.002), (0.154, SIGHT + 0.002)], 0.0011, s * 0.0072), 0.0006, 1))

shell(g, "round", (0, 0, 0), "red_paint", 0.0680)

for name, at in {"sight_rear": (0, 0.006, SIGHT), "sight_front": (0, 0.158, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.028, -0.140, 0.056), "handle": (-0.033, -0.072, 0.050),
                 "grip": (0, -0.066, -0.040), "guard": (0, 0.232, -0.0090), "load_point": (0, -0.140, -0.012), "trigger_pivot": (0, 0.002, 0.010)}.items():
    g.point(name, at)
finish(g, 2048, hold="GUARD", feed="SHELLS", chamber="CATCH", bolt_travel=0.050, locks_open=True, brass=2, flash=1.4,
    eye_relief=0.26, grip_lean=16, guard_half=0.0270)
