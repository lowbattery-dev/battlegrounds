"""CheyTac M200 Intervention: round steel action on an alloy chassis, shrouded and fluted free barrel with a big brake,
carry handle, long glass on a rail, two-rod retractable stock with a monopod, 5-round box, bipod, bolt action."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _fifties import *

# Real measure: 1.35 m with the stock out, 737 mm fluted barrel, .408 (115 mm round), 34 mm-tube glass about 0.40 m long.
BUTT, MUZZLE = -0.420, 0.930
BORE = 0.060
BACK, FRONT, ACTION_R = -0.088, 0.238, 0.0270          # the action
SHROUD_END, SHROUD_R = 0.505, 0.0330
RAIL = BORE + ACTION_R - 0.0004                        # the rail's seat; its teeth end 6 mm higher
SCOPE_Z, EYE, GLASS = 0.143, -0.112, 0.400
RINGS = (-0.024, 0.142)
MAG_Y, MAG_TOP, MAG_LONG, MAG_DEPTH, MAG_HALF = 0.113, 0.030, 0.112, 0.058, 0.0150
ROD_X, ROD_Z = 0.0215, 0.020                           # the stock's two tubes

g = Gun("intervention")

# ---------------------------------------------------------------- the chassis under the action: trigger housing and magazine well
chassis = prism([(-0.104, 0.002), (-0.070, -0.008), (0.040, -0.008), (0.048, -0.022), (0.178, -0.022), (0.188, -0.004), (FRONT, 0.012),
                 (FRONT, 0.052), (-0.104, 0.052)], 0.0232)
cut(chassis, box((0, MAG_Y, -0.006), (MAG_HALF * 2 + 0.002, MAG_DEPTH * 2 + 0.004, 0.088)),
    rod((0, BACK - 0.03, BORE), (0, FRONT + 0.02, BORE), 0.0180, n=20),
    *[bevel(prism([(-0.062, 0.012), (0.026, 0.012), (0.032, 0.022), (0.026, 0.032), (-0.062, 0.032), (-0.070, 0.022)], 0.0040, s * 0.0262), 0.0030, 2) for s in (-1, 1)])
g.add("body", "paint_black", bevel(chassis, 0.0016, 1))
g.add("body", "dark", box((0, MAG_Y, MAG_TOP + 0.012), (MAG_HALF * 2 + 0.001, MAG_DEPTH * 2 + 0.002, 0.004)))
# Raised lip round the well, the seam between action and chassis, and the pins.
for s in (-1, 1):
    g.add("body", "steel", bevel(prism([(0.044, -0.018), (0.182, -0.018), (0.190, -0.002), (0.190, 0.008), (0.044, 0.008)], 0.0016, s * 0.0236), 0.0010, 1))
    g.add("body", "dark", box((s * 0.0233, 0.075, 0.0455), (0.0006, 0.300, 0.0009)))
    for y, z in ((-0.086, 0.014), (-0.014, 0.004), (0.026, 0.040), (0.058, -0.008), (0.168, -0.008), (0.214, 0.032)):
        g.add("body", "steel_grey", screw((s * 0.0250 if 0.044 < y < 0.19 else s * 0.0230, y, z), (s, 0, 0), 0.0042, 0.0010, "plain"))
g.add("body", "white_paint", text("M200", (-0.02535, 0.115, 0.0010), 0.0075, (-1, 0, 0), (0, -1, 0), 0.00005))
g.add("body", "white_paint", text("0417", (-0.02325, 0.213, 0.0200), 0.0065, (-1, 0, 0), (0, -1, 0), 0.00005))

# ---------------------------------------------------------------- the action: a heavy round receiver with its port
action = turned(0, BORE, BACK, [(BACK, 0.0235), (BACK + 0.005, ACTION_R), (0.196, ACTION_R), (0.200, ACTION_R + 0.0028), (FRONT, ACTION_R + 0.0028)], 28)
cut(action, bevel(box((0.0260, 0.105, BORE + 0.0090), (0.034, 0.124, 0.0250)), 0.0085, 2),
    rod((0, BACK - 0.01, BORE), (0, FRONT - 0.050, BORE), 0.0162, n=24))
g.add("body", "steel", bevel(action, 0.0008, 1, 40))
g.add("body", "dark", rod((-0.006, 0.030, BORE), (-0.006, 0.180, BORE), 0.0150, n=20))
for s in (-1, 1):
    # Milled flat along each side of the action.
    g.add("body", "steel", bevel(box((s * (ACTION_R - 0.0012), -0.022, BORE - 0.006), (0.0030, 0.118, 0.0130)), 0.0012, 1))
g.add("body", "steel", toothed_rail(-0.062, 0.206, RAIL, half=0.0106))
# Safety lever and bolt release on the left.
g.add("body", "steel_grey", rod((-0.0225, -0.062, 0.030), (-0.0268, -0.062, 0.030), 0.0076, n=16))
g.add("body", "steel_grey", bevel(prism([(-0.066, 0.026), (-0.030, 0.030), (-0.028, 0.037), (-0.064, 0.036)], 0.0020, -0.0270), 0.0012, 1))
g.add("body", "red_paint", rod((-0.0228, -0.040, 0.022), (-0.0237, -0.040, 0.022), 0.0026, n=10))
g.add("body", "white_paint", rod((-0.0228, -0.078, 0.038), (-0.0237, -0.078, 0.038), 0.0026, n=10))

# ---------------------------------------------------------------- the bolt: fluted body, shroud, long handle and knob
bolt = turned(0, BORE, -0.090, [(-0.090, 0.0154), (0.170, 0.0154), (0.172, 0.0135)], 18)
fluted(bolt, BORE, 0.0154, -0.050, 0.160, 4, 0.0032, 0.0018, 0.25)
g.add("bolt", "bright", bevel(bolt, 0.0006, 1, 40))
g.add("bolt", "steel_grey", bevel(box((0.0146, 0.140, BORE - 0.002), (0.0026, 0.036, 0.0064)), 0.0007, 1))
shroud = turned(0, BORE, -0.136, [(-0.136, 0.0100), (-0.130, 0.0152), (-0.112, 0.0170), (-0.108, 0.0215), (-0.092, 0.0215), (-0.089, 0.0180)], 28)
g.add("bolt", "steel", bevel(shroud, 0.0008, 1))
g.add("bolt", "steel_grey", knob((0, -0.148, BORE), (0, -0.135, BORE), 0.0082, 12))
g.add("bolt", "red_paint", rod((0, -0.1484, BORE), (0, -0.1470, BORE), 0.0030, n=10))
KNOB = (0.0660, -0.074, 0.0260)
stem = smooth_path([(0.0130, -0.0720, BORE - 0.002), (0.0300, -0.0725, 0.0535), (0.0450, -0.0735, 0.0420), (0.0610, -0.0740, 0.0295)], 5)
g.add("bolt", "bright", sweep(stem, round_section(0.0062, 10), up=(0, 1, 0)))
ball = turned(KNOB[0], KNOB[2], KNOB[1] - 0.0190, [(KNOB[1] - 0.0190, 0.0040), (KNOB[1] - 0.0165, 0.0112), (KNOB[1] - 0.0080, 0.0132),
                                                   (KNOB[1] + 0.0100, 0.0132), (KNOB[1] + 0.0170, 0.0100), (KNOB[1] + 0.0190, 0.0030)], 24)
g.add("bolt", "steel_checker", ball)

# ---------------------------------------------------------------- grip, guard, trigger, magazine catch
g.add("body", "polymer_stipple", grip((-0.050, 0.004), lean=19, length=0.108, width=0.0160, depth=0.0235, fingers=3))
g.add("body", "polymer", bevel(prism([(-0.082, -0.004), (-0.020, -0.004), (-0.024, -0.018), (-0.074, -0.022), (-0.096, -0.004)], 0.0150), 0.0030, 1))
g.add("body", "steel_grey", screw((0, -0.085, -0.104), (0, 0, -1), 0.0060, 0.0014, "hex"))
g.add("body", "paint_black", trigger_guard(-0.028, 0.046, -0.006, drop=0.036, width=0.0130, thick=0.0030))
g.add("trigger", "steel_grey", trigger(top=0.000, bottom=-0.0280, half=0.0036))
g.add("body", "steel_grey", bevel(prism([(0.038, -0.012), (0.046, -0.012), (0.044, -0.034), (0.036, -0.038), (0.033, -0.033), (0.038, -0.028)], 0.0060), 0.0012, 1))

# ---------------------------------------------------------------- the barrel shroud: a slotted tube ahead of the action
tube = turned(0, BORE, FRONT, [(FRONT, SHROUD_R - 0.0040), (FRONT + 0.004, SHROUD_R), (SHROUD_END - 0.004, SHROUD_R), (SHROUD_END, SHROUD_R - 0.0040)], 28)
cut(tube, rod((0, FRONT + 0.006, BORE), (0, SHROUD_END + 0.01, BORE), SHROUD_R - 0.0046, n=24))
vents = []
for angle in (0, 180, 225):
    for y in (0.285, 0.365, 0.445):
        c = bevel(box((SHROUD_R, y, BORE), (0.022, 0.058, 0.0130)), 0.0060, 3, 60)
        vents.append(turn(c, angle, "Y", (0, 0, BORE)))
cut(tube, *vents)
g.add("body", "paint_black", bevel(tube, 0.0007, 1, 40))
for y, long in ((FRONT + 0.012, 0.018), (SHROUD_END - 0.016, 0.022)):
    g.add("body", "steel_grey", pipe((0, y - long / 2, BORE), (0, y + long / 2, BORE), SHROUD_R + 0.0018, SHROUD_R - 0.001, n=24, depth=long))
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * (SHROUD_R + 0.0012), y, BORE + 0.010), (s, 0, 0.30), 0.0042, 0.0014, "hex"))
# Short rail along the top of the shroud.
g.add("body", "steel", toothed_rail(FRONT + 0.024, 0.300, BORE + SHROUD_R - 0.0010, half=0.0095))

# ---------------------------------------------------------------- carry handle over the shroud
TOP = BORE + SHROUD_R
for y in (0.322, 0.452):
    g.add("body", "paint_black", bevel(box((0, y, TOP + 0.002), (0.028, 0.022, 0.012)), 0.0030, 1))
    g.add("body", "steel_grey", screw((-0.0138, y, TOP + 0.002), (-1, 0, 0), 0.0046, 0.0012, "slot"))
path = smooth_path([(0, 0.322, TOP + 0.004), (0, 0.330, TOP + 0.028), (0, 0.346, TOP + 0.036), (0, 0.430, TOP + 0.036), (0, 0.446, TOP + 0.028), (0, 0.452, TOP + 0.004)], 5)
g.add("body", "steel", sweep(path, round_section(0.0058, 10), up=(1, 0, 0)))
g.add("body", "rubber_ribs", bevel(rod((0, 0.350, TOP + 0.036), (0, 0.426, TOP + 0.036), 0.0098, n=16), 0.0024, 1))

# ---------------------------------------------------------------- barrel: heavy at the breech, fluted, with the big brake
barrel = turned(0, BORE, 0.200, [(0.200, 0.0205), (0.500, 0.0200), (0.520, 0.0182), (0.838, 0.0165), (0.842, 0.0165)], 24)
fluted(barrel, BORE, 0.0184, 0.530, 0.800, 6, 0.0046, 0.0030, 0.5)
g.add("body", "steel", bevel(barrel, 0.0006, 1, 40))
g.add("body", "steel_grey", knob((0, 0.822, BORE), (0, 0.842, BORE), 0.0196, 12))
brake = turned(0, BORE, 0.840, [(0.840, 0.0200), (0.845, 0.0258), (MUZZLE - 0.006, 0.0258), (MUZZLE, 0.0225), (MUZZLE, 0.0075), (MUZZLE - 0.012, 0.0062), (MUZZLE - 0.03, 0.0062)], 24)
ports = [bevel(box((0, y, BORE), (0.070, 0.0130, 0.0270)), 0.0050, 2, 60) for y in (0.862, 0.885, 0.908)]
cut(brake, *ports)
g.add("body", "steel", bevel(brake, 0.0010, 1, 40))
g.add("body", "dark", rod((0, 0.852, BORE), (0, 0.918, BORE), 0.0105, n=16))
for y in (0.862, 0.885, 0.908):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((0, y + 0.0115, BORE + s * 0.0255), (0, 0, s), 0.0030, 0.0008, "hex"))

# ---------------------------------------------------------------- bipod under the shroud, folded forward
folded_bipod(g, 0.470, 0.000, BORE - SHROUD_R + 0.002, half=0.033, length=0.285)

# ---------------------------------------------------------------- the stock: two tubes out of the chassis, skeleton butt
g.add("body", "paint_black", bevel(box((0, -0.106, 0.022), (0.064, 0.030, 0.040)), 0.0060, 2))
for s in (-1, 1):
    g.add("body", "steel_grey", rod((s * ROD_X, -0.122, ROD_Z), (s * ROD_X, -0.385, ROD_Z), 0.0076, n=18))
    g.add("body", "steel", knob((s * ROD_X, -0.136, ROD_Z), (s * ROD_X, -0.118, ROD_Z), 0.0102, 14))
    for y in (-0.170, -0.190, -0.210):
        g.add("body", "dark", box((s * (ROD_X + 0.0072), y, ROD_Z), (0.0014, 0.0050, 0.0050)))
    g.add("body", "steel_grey", screw((s * 0.0318, -0.106, 0.022), (s, 0, 0), 0.0055, 0.0014, "hex"))
g.add("body", "steel_grey", bevel(box((-0.036, -0.106, 0.022), (0.010, 0.014, 0.024)), 0.0026, 1))
plate = prism([(-0.402, 0.094), (-0.372, 0.094), (-0.360, 0.070), (-0.360, 0.000), (-0.330, -0.012), (-0.306, -0.016), (-0.306, -0.030), (-0.352, -0.044),
               (-0.376, -0.084), (-0.402, -0.084)], 0.0270)
cut(plate, bevel(prism([(-0.396, 0.066), (-0.372, 0.066), (-0.372, 0.040), (-0.396, 0.040)], 0.05), 0.008, 3, 60),
    bevel(prism([(-0.394, -0.008), (-0.372, -0.008), (-0.368, -0.030), (-0.380, -0.060), (-0.394, -0.060)], 0.05), 0.008, 3, 60))
g.add("body", "paint_black", bevel(plate, 0.0030, 1, 40))
pad = loft([section(y, w, t, b, 4.0) for y, w, t, b in ((-0.400, 0.0290, 0.098, -0.090), (BUTT + 0.008, 0.0290, 0.098, -0.090), (BUTT, 0.0250, 0.093, -0.085))])
g.add("body", "rubber_ribs", bevel(pad, 0.0012, 1))
for z in (0.052, -0.020, -0.072):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * 0.0268, -0.386, z), (s, 0, 0), 0.0050, 0.0012, "hex"))
# Cheek rest on two posts, adjusted by its wheel.
cheek = stock_of([(-0.300, 0.0175, 0.098, 0.080), (-0.286, 0.0235, 0.103, 0.078), (-0.190, 0.0235, 0.103, 0.078), (-0.170, 0.0180, 0.096, 0.080)], 3.2)
g.add("body", "polymer_stipple", bevel(cheek, 0.0016, 1, 40))
g.add("body", "paint_black", bevel(box((0, -0.237, 0.0780), (0.040, 0.112, 0.0060)), 0.0018, 1))
for y in (-0.275, -0.200):
    g.add("body", "steel", rod((0, y, ROD_Z), (0, y, 0.078), 0.0064, n=14))
    g.add("body", "paint_black", bevel(box((0, y, ROD_Z), (ROD_X * 2 + 0.022, 0.024, 0.022)), 0.0050, 2))
g.add("body", "steel_grey", knob((0.0180, -0.237, 0.066), (0.0300, -0.237, 0.066), 0.0110, 16))
g.add("body", "steel", rod((0, -0.237, 0.066), (0.018, -0.237, 0.066), 0.0050, n=10))
monopod(g, -0.322, -0.012, -0.108)
# Sling loops on the left.
for y, z, x in ((-0.368, 0.052, -0.027), (0.250, 0.040, -0.031)):
    g.add("body", "steel_grey", rod((x + 0.002, y, z), (x - 0.006, y, z), 0.0064, n=12))
    g.add("body", "steel_grey", sling_loop((x - 0.004, y, z), 0.026, 0.012, 0.0018, side=True))

# ---------------------------------------------------------------- the glass
big_scope(g, SCOPE_Z, EYE, GLASS, RINGS, RAIL + 0.0058)

# ---------------------------------------------------------------- 5-round magazine, straight
body, base = magazine(MAG_Y, MAG_TOP, MAG_LONG, depth=MAG_DEPTH, half=MAG_HALF - 0.0006, ribs=((-0.70, -0.42), (-0.14, 0.14), (0.42, 0.70)), base=0.0100, flare=0.0024)
g.add("magazine", "steel", body)
g.add("magazine", "paint_black", base)
for s in (-1, 1):
    g.add("magazine", "steel_grey", bevel(box((s * 0.0118, MAG_Y - 0.006, MAG_TOP + 0.003), (0.0048, 0.084, 0.0066), (0, s * -24, 0)), 0.0008, 1))
cartridge(g, "magazine", (0.0018, MAG_Y - 0.052, MAG_TOP + 0.0048), ".408")
cartridge(g, "round", (0.0, 0.0, 0.0), ".408")

load = magazine_end(MAG_Y, MAG_TOP, MAG_LONG, t=0.082)
for name, at in {"sight_rear": (0, EYE, SCOPE_Z), "sight_front": (0, EYE + GLASS, SCOPE_Z), "muzzle": (0, MUZZLE, BORE), "port": (0.028, 0.095, BORE + 0.010),
                 "handle": KNOB, "grip": (0, -0.062, -0.042), "guard": (0, 0.305, BORE - SHROUD_R), "load_point": (0, load[0], load[1]),
                 "trigger_pivot": (0, 0.001, 0.004), "hinge_bolt": (0, KNOB[1], BORE)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="BOLT", handle_pull=(0, -0.122, 0), bolt_travel=0.122, bolt_lift=62,
         locks_open=False, eye_relief=0.09, grip_lean=19, guard_half=0.033, flash=1.4)
