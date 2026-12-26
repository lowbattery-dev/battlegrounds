"""FAMAS F1: French bullpup, long carry handle over the whole top, folded bipod, straight magazine. 0.757 m long."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _bullpup import *

# Real gun: 757 mm long, 488 mm barrel, sight radius 330 mm. The trigger face is 370 mm ahead of the butt.
BUTT, MUZZLE = -0.370, 0.387
BORE, SIGHT = 0.060, 0.142
REAR, FRONT = -0.150, 0.180

g = Gun("famas")

# ---------------------------------------------------------------- the polymer body: butt, magazine well, grip root
body = hull([(-0.362, 0.0200, 0.090, -0.054), (-0.354, 0.0240, 0.096, -0.062), (-0.330, 0.0250, 0.098, -0.058), (-0.285, 0.0250, 0.099, -0.032),
             (-0.240, 0.0248, 0.099, -0.006), (-0.200, 0.0245, 0.097, 0.008), (-0.150, 0.0243, 0.093, 0.012), (-0.060, 0.0235, 0.090, 0.012),
             (0.000, 0.0222, 0.089, 0.013), (0.036, 0.0215, 0.088, 0.018)])
port = box((0.022, -0.110, 0.064), (0.022, 0.066, 0.023))
bevel(port, 0.004, 3)
grooves = []
for s in (-1, 1):
    grooves += [line([(-0.345, 0.055), (-0.215, 0.055), (-0.197, 0.042), (-0.060, 0.042), (-0.045, 0.052), (0.040, 0.052)], s * 0.0246, 0.0014, 0.0016),
                line([(-0.305, 0.098), (-0.305, -0.050)], s * 0.0250, 0.0010, 0.0012),
                line([(-0.200, 0.096), (-0.208, 0.008)], s * 0.0246, 0.0010, 0.0012)]
recess = [box((s * 0.0252, -0.255, 0.028), (0.004, 0.070, 0.030)) for s in (-1, 1)]
for r in recess:
    bevel(r, 0.0018, 3)
cut(body, port, box((0, -0.143, 0.020), (0.0245, 0.064, 0.050)), *grooves, *recess)
g.add("body", "polymer", bevel(body, 0.0014, 1, 34))
g.add("body", "dark", box((0, -0.112, 0.063), (0.024, 0.085, 0.022)))
# Deflector behind the port, the blank cover on the left side and the rim round the port.
g.add("body", "polymer", bevel(prism([(-0.150, 0.051), (-0.143, 0.051), (-0.143, 0.077), (-0.152, 0.077), (-0.156, 0.064)], 0.0026, 0.0262), 0.0009, 2))
cover = box((-0.0245, -0.110, 0.064), (0.0022, 0.070, 0.027))
g.add("body", "polymer", bevel(cover, 0.0009, 2))
for y in (-0.139, -0.081):
    g.add("body", "steel_grey", screw((-0.0256, y, 0.064), (-1, 0, 0), 0.0024, 0.0009, "hex"))
# Magazine well collar and the magazine catch behind it.
collar = prism([(-0.188, 0.016), (-0.098, 0.016), (-0.102, -0.004), (-0.184, -0.004)], 0.0182)
cut(collar, box((0, -0.141, 0.005), (0.0248, 0.066, 0.05)))
g.add("body", "polymer", bevel(collar, 0.0012, 2))
catch = prism([(-0.205, 0.012), (-0.190, 0.012), (-0.188, -0.014), (-0.196, -0.018), (-0.204, -0.012)], 0.0085)
g.add("body", "steel", bevel(catch, 0.0012, 2))
for z in (-0.013, -0.008, -0.003):
    g.add("body", "steel_grey", bevel(box((0, -0.2035, z), (0.016, 0.0022, 0.0020)), 0.0005, 1))
# Butt pad with its grooves.
pad = hull([(BUTT, 0.0205, 0.089, -0.055), (BUTT + 0.003, 0.0235, 0.094, -0.061), (-0.3615, 0.0232, 0.093, -0.060)])
cut(pad, *[box((0, BUTT, z), (0.06, 0.003, 0.0035)) for z in (-0.040, -0.026, -0.012, 0.002, 0.016, 0.030, 0.044, 0.058, 0.072)])
g.add("body", "rubber", bevel(pad, 0.0007, 2))
# The cheek rest: a separate saddle on top of the butt.
cheek = hull([(-0.338, 0.0150, 0.100, 0.090), (-0.328, 0.0200, 0.104, 0.088), (-0.300, 0.0215, 0.107, 0.086), (-0.255, 0.0215, 0.106, 0.086), (-0.240, 0.0190, 0.103, 0.088), (-0.230, 0.0140, 0.098, 0.090)])
g.add("body", "polymer", bevel(cheek, 0.0012, 2))
for s in (-1, 1):
    g.add("body", "steel_grey", screw((s * 0.0214, -0.275, 0.095), (s, 0, 0), 0.0036, 0.0011, "slot"))
# Big take-down and assembly pins.
for y, z, r in ((-0.318, 0.030, 0.0050), (-0.212, 0.068, 0.0058), (-0.055, 0.066, 0.0056), (0.022, 0.033, 0.0040), (-0.168, 0.030, 0.0032)):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * (0.0245 if y < -0.1 else 0.0228), y, z), (s, 0, 0), r, 0.0012, "plain"))
# Markings on the left side: our own serial, and the burst control under the butt.
g.add("body", "white_paint", text("BG F1 40263", (-0.0253, -0.262, 0.074), 0.0058, (-1, 0, 0), (0, -1, 0), 0.00006))
g.add("body", "steel", bevel(box((0, -0.228, -0.015), (0.017, 0.030, 0.008), (-30, 0, 0)), 0.0022, 3))
g.add("body", "steel_grey", rod((-0.0095, -0.228, -0.016), (0.0095, -0.228, -0.016), 0.0028, n=14))
g.add("body", "steel_grey", loop((-0.0235, -0.318, -0.010), -1, 0.028, 0.013))

# ---------------------------------------------------------------- receiver deck under the handle
deck = hull([(-0.205, 0.0130, 0.101, 0.082), (-0.200, 0.0165, 0.103, 0.082), (0.200, 0.0165, 0.103, 0.070), (0.212, 0.0140, 0.100, 0.070)])
cut(deck, box((0, 0.010, 0.104), (0.0075, 0.180, 0.012)))
g.add("body", "paint_black", bevel(deck, 0.0010, 2))
for y in [-0.090 + 0.012 * i for i in range(5)] + [0.115 + 0.012 * i for i in range(4)]:
    for s in (-1, 1):
        g.add("body", "paint_black", box((s * 0.0167, y, 0.096), (0.0016, 0.0050, 0.008)))

# ---------------------------------------------------------------- the carry handle: two walls, a top and two sights between them
outer = [(-0.200, 0.098), (-0.186, 0.130), (-0.168, 0.162), (-0.146, 0.177), (-0.110, 0.184), (0.030, 0.189), (0.140, 0.183), (0.176, 0.174),
         (0.196, 0.160), (0.206, 0.135), (0.212, 0.100)]
for s in (-1, 1):
    wall = prism(outer, 0.0031, s * 0.0141)
    window = prism([(-0.126, 0.103), (-0.133, 0.140), (-0.118, 0.163), (-0.080, 0.170), (0.110, 0.170), (0.146, 0.160), (0.160, 0.135), (0.163, 0.103)], 0.01, s * 0.014)
    bevel(window, 0.003, 2)
    # A round view hole through each leg, as the sights are seen from the side.
    eye = rod((s * 0.02, REAR, 0.142), (s * 0.002, REAR, 0.142), 0.0075, n=20)
    eye2 = rod((s * 0.02, FRONT, 0.140), (s * 0.002, FRONT, 0.140), 0.0085, n=20)
    cut(wall, window, eye, eye2)
    lip = sweep([(s * 0.0172, y, z) for y, z in smooth_path([(y, z - 0.0035) for y, z in outer[1:-1]], 2)], flat_section(0.0034, 0.0045), up=(1, 0, 0))
    g.add("body", "paint_black", lip)
    g.add("body", "paint_black", bevel(wall, 0.0011, 2))
    # Screws that hold the handle down.
    for y in (-0.176, 0.194):
        g.add("body", "steel_grey", screw((s * 0.0172, y, 0.108), (s, 0, 0), 0.0036, 0.0011, "hex"))
ridge = [(-0.152, 0.1735), (-0.110, 0.1825), (0.030, 0.1875), (0.140, 0.1815), (0.178, 0.1715)]
g.add("body", "paint_black", bevel(sweep([(0, y, z) for y, z in smooth_path(ridge, 5)], flat_section(0.0340, 0.0075)), 0.0016, 2))
for y in (-0.085, -0.055, -0.025, 0.005, 0.035, 0.065, 0.095):
    z = 0.1905 - (0.0025 if y < -0.05 or y > 0.08 else 0.0008)
    g.add("body", "paint_black", bevel(prism([(y - 0.009, z - 0.002), (y + 0.009, z - 0.002), (y + 0.004, z + 0.0035), (y - 0.006, z + 0.0035)], 0.0100), 0.0008, 1))
for s in (-1, 1):
    g.add("body", "paint_black", bevel(box((s * 0.0135, REAR, 0.111), (0.006, 0.034, 0.018)), 0.001, 2))

# Rear sight: an aperture on an adjustable slide. Front sight: a post on its own block.
g.add("body", "steel", *peep(REAR, SIGHT, 0.0036, 0.0078, 0.004))
g.add("body", "steel", bevel(box((0, REAR, 0.1185), (0.0130, 0.012, 0.0330)), 0.0012, 2))
g.add("body", "steel_grey", screw((0, REAR - 0.006, 0.124), (0, -1, 0), 0.0036, 0.001, "slot"), screw((0, REAR - 0.006, 0.108), (0, -1, 0), 0.0026, 0.0008, "plain"))
for s in (-1, 1):
    g.add("body", "steel_grey", knob((s * 0.0172, REAR, 0.124), (s * 0.0215, REAR, 0.124), 0.0062, 14))
g.add("body", "steel", bevel(box((0, FRONT, 0.111), (0.0190, 0.022, 0.022)), 0.0016, 2))
g.add("body", "steel", bevel(prism([(FRONT - 0.006, 0.120), (FRONT + 0.008, 0.120), (FRONT + 0.002, 0.129), (FRONT - 0.003, 0.129)], 0.0030), 0.0006, 1))
g.add("body", "steel_grey", rod((0, FRONT, 0.126), (0, FRONT, SIGHT), 0.0017, 0.0013, n=14))
# Luminous dot on the post and the folded grenade sight on the left.
g.add("body", "white_paint", rod((0, FRONT - 0.0015, SIGHT - 0.0028), (0, FRONT - 0.0019, SIGHT - 0.0028), 0.0008, n=10))
leaf = box((-0.0190, 0.188, 0.142), (0.0030, 0.014, 0.052), (-8, 0, 0))
cut(leaf, *[box((-0.0190, 0.188 - (z - 0.142) * 0.14, z), (0.01, 0.0075, 0.0055)) for z in (0.130, 0.142, 0.154)])
g.add("body", "steel", bevel(leaf, 0.0006, 1))
g.add("body", "steel_grey", screw((-0.0206, 0.1915, 0.119), (-1, 0, 0), 0.0045, 0.0014, "slot"))

# ---------------------------------------------------------------- cocking lever on top of the receiver, under the handle
g.add("handle", "steel", bevel(box((0, 0.030, 0.1035), (0.0068, 0.085, 0.007)), 0.0012, 2))
g.add("handle", "steel_grey", bevel(prism([(0.004, 0.103), (0.034, 0.103), (0.030, 0.112), (0.026, 0.123), (0.016, 0.125), (0.008, 0.120), (0.010, 0.112)], 0.0052), 0.0020, 3))
for s in (-1, 1):
    for y in (0.013, 0.019, 0.025):
        g.add("handle", "steel", bevel(box((s * 0.0052, y, 0.116), (0.0012, 0.0024, 0.012)), 0.0004, 1))

# ---------------------------------------------------------------- bipod legs folded back along both sides
for s in (-1, 1):
    x = s * 0.0262
    g.add("body", "steel", rod((x, 0.190, 0.099), (x, -0.052, 0.092), 0.0050, 0.0046, n=14))
    g.add("body", "steel", rod((x, 0.150, 0.0978), (x, 0.010, 0.0938), 0.0058, n=14))
    g.add("body", "steel_grey", bevel(box((x, -0.062, 0.0915), (0.0085, 0.026, 0.0105)), 0.003, 3))
    g.add("body", "steel_grey", bevel(box((s * 0.0222, 0.196, 0.099), (0.0125, 0.020, 0.018)), 0.0030, 3))
    g.add("body", "steel_grey", screw((s * 0.0286, 0.197, 0.099), (s, 0, 0), 0.0050, 0.0014, "slot"))
    g.add("body", "steel", bevel(box((s * 0.0208, -0.020, 0.0915), (0.0100, 0.011, 0.012)), 0.0016, 2))

# ---------------------------------------------------------------- handguard, barrel, grenade rings, flash hider
fore = hull([(0.036, 0.0232, 0.090, 0.022), (0.046, 0.0240, 0.090, 0.024), (0.120, 0.0238, 0.090, 0.028), (0.185, 0.0222, 0.090, 0.032), (0.214, 0.0200, 0.087, 0.036)])
ribs = [line([(0.052, z), (0.200, z + 0.004)], s * 0.0240, 0.0032, 0.0020) for z in (0.040, 0.050, 0.060, 0.070) for s in (-1, 1)]
cut(fore, *ribs)
g.add("body", "polymer", bevel(fore, 0.0011, 2, 34))
g.add("body", "polymer", bevel(hull([(0.0345, 0.0228, 0.087, 0.022), (0.0375, 0.0228, 0.087, 0.022)]), 0.0004, 1))
g.add("body", "steel", bevel(hull([(0.213, 0.0185, 0.086, 0.037), (0.224, 0.0175, 0.082, 0.040)]), 0.0014, 2))
g.add("body", "steel_grey", screw((-0.0178, 0.219, 0.062), (-1, 0, 0), 0.0032, 0.001, "hex"), screw((0.0178, 0.219, 0.062), (1, 0, 0), 0.0032, 0.001, "hex"))
g.add("body", "steel", lathe((0, 0.200, BORE), (0, 0.358, BORE), [(0, 0.0122), (0.028, 0.0122), (0.030, 0.0096), (0.158, 0.0092)], 20))
# Rings that seat a rifle grenade, painted as range marks.
for y0, y1, r in ((0.246, 0.252, 0.0122), (0.272, 0.278, 0.0122), (0.300, 0.314, 0.0112), (0.342, 0.353, 0.0125)):
    g.add("body", "steel", bevel(lathe((0, y0, BORE), (0, y1, BORE), [(0, 0.0095), (0, r), (y1 - y0, r), (y1 - y0, 0.0095)], 20), 0.0008, 1))
for y in (0.258, 0.290):
    g.add("body", "white_paint", lathe((0, y, BORE), (0, y + 0.0035, BORE), [(0, 0.00935), (0.0035, 0.00935)], 20))
g.add("body", "steel", flash_hider(0.352, MUZZLE, BORE, 0.0112, 0.0038, 6))
g.add("body", "dark", rod((0, 0.362, BORE), (0, 0.376, BORE), 0.0058))
g.add("body", "steel_grey", loop((-0.0200, 0.182, 0.046), -1, 0.024, 0.012))

# ---------------------------------------------------------------- grip, the guard round the whole hand, selector, trigger
g.add("body", "polymer", grip((-0.031, 0.022), 16, 0.112, 0.0148, 0.0232, 1.05, 2.8))
for s in (-1, 1):
    g.add("body", "polymer_stipple", bevel(prism([(-0.045, -0.008), (-0.022, -0.008), (-0.040, -0.074), (-0.063, -0.074)], 0.0010, s * 0.01525), 0.0006, 1))
guard = smooth_path([(0.060, 0.026), (0.064, -0.010), (0.062, -0.055), (0.052, -0.084), (0.030, -0.092), (-0.020, -0.092), (-0.052, -0.089)], 6)
g.add("body", "polymer", bevel(sweep([(0, y, z) for y, z in guard], flat_section(0.0165, 0.0052)), 0.0018, 2))
g.add("body", "polymer", bevel(box((0, -0.055, -0.087), (0.0290, 0.034, 0.010), (-12, 0, 0)), 0.003, 3))
# Fire selector inside the guard, just ahead of the trigger: safe, single, automatic.
g.add("body", "steel_grey", rod((-0.0105, 0.034, 0.010), (0.0105, 0.034, 0.010), 0.0065, n=18))
g.add("body", "steel", bevel(prism([(0.028, 0.011), (0.040, 0.012), (0.037, -0.008), (0.033, -0.010)], 0.0042), 0.0012, 2))
for s in (-1, 1):
    g.add("body", "white_paint", text("A  S  1", (s * 0.0219, 0.022, 0.0262), 0.0050, (s, 0, 0), (0, s, 0), 0.0005))
g.add("trigger", "steel_grey", trigger(0.0, 0.020, -0.020))

# ---------------------------------------------------------------- bolt behind the port
g.add("bolt", "bright", bevel(box((0.0138, -0.104, 0.064), (0.0075, 0.072, 0.0180)), 0.0022, 3))
g.add("bolt", "steel_grey", bevel(box((0.0172, -0.090, 0.067), (0.0022, 0.030, 0.0042)), 0.0007, 2))
g.add("bolt", "steel_grey", rod((0.0160, -0.122, 0.0615), (0.0185, -0.122, 0.0615), 0.0028, n=12))

# ---------------------------------------------------------------- magazine
MAG = dict(y=-0.143, z_top=0.042, length=0.188, curve=0.0, lean=4.0)
shell, plate = magazine(depth=0.0305, half=0.0114, ribs=((-0.70, -0.42), (-0.20, 0.10), (0.34, 0.62)), base=0.008, flare=0.0018, **MAG)
# Witness holes down both sides.
y_at = lambda z: MAG["y"] + (MAG["z_top"] - z) * math.tan(math.radians(MAG["lean"]))
cut(shell, *[rod((-0.02, y_at(z), z), (0.02, y_at(z), z), 0.0024, n=12) for z in (-0.052, -0.076, -0.100)])
g.add("magazine", "steel", shell)
g.add("magazine", "dark", rod((-0.0088, y_at(-0.076), -0.045), (-0.0088, y_at(-0.108), -0.108), 0.0016, n=8), rod((0.0088, y_at(-0.076), -0.045), (0.0088, y_at(-0.108), -0.108), 0.0016, n=8))
g.add("magazine", "steel_grey", plate)
g.add("magazine", "steel_grey", bevel(box((0, -0.1735, -0.004), (0.010, 0.0045, 0.010)), 0.001, 2))
cartridge(g, "magazine", (0.0012, -0.170, 0.045), "5.56")
cartridge(g, "round", (0, 0, 0), "5.56")

load = magazine_end(MAG["y"], MAG["z_top"], MAG["length"], lean=MAG["lean"], t=0.135)
for name, at in {"sight_rear": (0, REAR, SIGHT), "sight_front": (0, FRONT, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.027, -0.105, 0.064),
                 "handle": (0, 0.020, 0.116), "grip": (0, -0.047, -0.032), "guard": (0, 0.130, 0.028), "load_point": (0, load[0], load[1]),
                 "trigger_pivot": (0, 0.002, 0.020)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_TOP", handle_pull=(0, -0.070, 0), load_rock=0,
    bolt_travel=0.055, locks_open=False, eye_relief=0.18, grip_lean=16, guard_half=0.0238, **HIP)
