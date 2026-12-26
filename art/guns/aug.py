"""Steyr AUG: olive bullpup stock, waffled smoky magazine, folding front grip, raised sight rail. 0.79 m long."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _bullpup import *

# Real gun (A1, rifle barrel): 790 mm long, 508 mm barrel. The trigger face is 385 mm ahead of the butt.
BUTT, MUZZLE = -0.385, 0.405
BORE, SIGHT = 0.060, 0.152
REAR, FRONT = -0.085, 0.118
HALF = 0.0245                      # half the width of the stock

# The smoky see-through plastic of the magazine, and the cartridges that show through it.
SURFACES["mag_smoke"] = dict(SURFACES["polymer"], base=(0.085, 0.078, 0.052), rough=(0.16, 0.32), worn=(0.19, 0.17, 0.11), wear=0.5, bump=0.1)
SURFACES["mag_rounds"] = dict(SURFACES["polymer"], base=(0.23, 0.15, 0.05), rough=(0.14, 0.3), worn=(0.3, 0.2, 0.07), wear=0.3, bump=0.0)

SURFACES["aug_grip"] = dict(SURFACES["polymer_green_checker"], wear=0.15)

g = Gun("aug")

# ---------------------------------------------------------------- stock: one olive moulding from butt to fore-end
side = [(-0.372, 0.082), (-0.355, 0.089), (-0.280, 0.087), (-0.235, 0.078), (-0.060, 0.078), (0.040, 0.080), (0.105, 0.072),
        (0.110, 0.040), (0.102, 0.020), (0.088, -0.020)] + smooth_path([(0.082, -0.060), (0.072, -0.082), (0.050, -0.092), (-0.040, -0.094),
        (-0.072, -0.091), (-0.086, -0.070)], 4) + [(-0.098, -0.020), (-0.108, -0.006), (-0.190, -0.012), (-0.215, -0.030),
        (-0.290, -0.062), (-0.350, -0.086), (-0.372, -0.086)]
stock = prism(side, HALF)
# The big opening for the whole hand, ahead of the grip.
opening = prism(smooth_path([(0.062, 0.006), (0.071, -0.030), (0.064, -0.064), (0.046, -0.078), (0.000, -0.079), (-0.028, -0.072),
                             (-0.020, -0.040), (-0.007, -0.006), (-0.004, 0.012), (0.030, 0.014), (0.055, 0.014)], 4), 0.06)
bevel(opening, 0.003, 2)
well = box((0, -0.150, 0.000), (0.026, 0.074, 0.055))
port = box((0.024, -0.170, 0.056), (0.020, 0.068, 0.022))
bevel(port, 0.005, 3)
cut(stock, opening, well, port)
# Softened sides: a shallow flat panel on the butt, the seam and the moulding lines.
panels = [prism(smooth_path([(-0.330, 0.050), (-0.262, 0.052), (-0.225, 0.028), (-0.232, -0.008), (-0.290, -0.040), (-0.336, -0.056), (-0.346, -0.040), (-0.346, 0.038), (-0.330, 0.050)], 3), 0.004, s * (HALF + 0.0022)) for s in (-1, 1)]
for p in panels:
    bevel(p, 0.0016, 2)
seams = []
for s in (-1, 1):
    seams.append(line([(-0.372, 0.064), (-0.245, 0.062), (-0.200, 0.040), (-0.105, 0.040), (-0.070, 0.056), (0.105, 0.056)], s * HALF, 0.0013, 0.0015))
    seams.append(line([(-0.360, 0.087), (-0.360, -0.084)], s * HALF, 0.0009, 0.0011))
cut(stock, *panels, *seams)
g.add("body", "polymer_green", bevel(stock, 0.0062, 2, 40))
g.add("body", "dark", box((0, -0.168, 0.057), (0.026, 0.092, 0.020)), box((0, -0.150, 0.026), (0.025, 0.070, 0.006)))
# Grip sides, stippled, standing just proud of the stock.
for s in (-1, 1):
    pad = prism(smooth_path([(-0.038, 0.012), (-0.014, 0.008), (-0.028, -0.034), (-0.042, -0.068), (-0.068, -0.076), (-0.076, -0.055), (-0.062, -0.022), (-0.050, 0.006), (-0.038, 0.012)], 3), 0.0012, s * (HALF + 0.0002))
    g.add("body", "aug_grip", bevel(pad, 0.0008, 1))
# Butt plate, ribbed rubber, and its release button.
plate = prism([(BUTT, -0.082), (BUTT, 0.078), (BUTT + 0.006, 0.086), (-0.3705, 0.083), (-0.3705, -0.086), (BUTT + 0.006, -0.089)], HALF + 0.0004)
cut(plate, *[box((0, BUTT, -0.068 + 0.012 * i), (0.07, 0.004, 0.0040)) for i in range(12)])
g.add("body", "rubber", bevel(plate, 0.0030, 2))
g.add("body", "polymer", screw((HALF - 0.0005, -0.353, 0.040), (1, 0, 0), 0.0075, 0.0022, "plain"), screw((-HALF + 0.0005, -0.353, 0.040), (-1, 0, 0), 0.0075, 0.0022, "plain"))
# The two big locking pins of the receiver group, and the pin at the guard's foot.
for y, z, r in ((-0.075, 0.046, 0.0085), (0.072, 0.040, 0.0060), (-0.082, -0.075, 0.0042)):
    for s in (-1, 1):
        g.add("body", "polymer" if r > 0.008 else "steel_grey", screw((s * HALF, y, z), (s, 0, 0), r, 0.0020, "plain"))
        g.add("body", "steel_grey", screw((s * (HALF + 0.002), y, z), (s, 0, 0), r * 0.48, 0.0008, "slot"))
# Safety: a cross bolt above the trigger, red showing when it is off.
g.add("body", "steel_grey", rod((-HALF - 0.0035, -0.004, 0.034), (HALF + 0.0015, -0.004, 0.034), 0.0062, n=18))
g.add("body", "red_paint", rod((HALF + 0.0012, -0.004, 0.034), (HALF + 0.0030, -0.004, 0.034), 0.0058, n=18))
g.add("body", "white_paint", text("S   F", (-HALF - 0.0001, -0.004, 0.047), 0.0058, (-1, 0, 0), (0, -1, 0), 0.00006))
g.add("body", "white_paint", text("BG 77 1032", (-HALF - 0.0001, -0.125, 0.026), 0.0060, (-1, 0, 0), (0, -1, 0), 0.00006))
# Blank cover over the left ejection port, deflector behind the right one, and the magazine catch.
g.add("body", "polymer_green", bevel(box((-HALF - 0.0004, -0.170, 0.056), (0.0024, 0.074, 0.028)), 0.0011, 2))
g.add("body", "polymer_green", bevel(prism([(-0.216, 0.043), (-0.207, 0.043), (-0.207, 0.069), (-0.214, 0.069), (-0.222, 0.056)], 0.0028, HALF + 0.0016), 0.0010, 2))
g.add("body", "polymer", bevel(prism([(-0.214, -0.022), (-0.198, -0.012), (-0.193, -0.040), (-0.200, -0.046), (-0.210, -0.040)], 0.0105), 0.0022, 2))
for z in (-0.038, -0.031, -0.024):
    g.add("body", "polymer", bevel(box((0, -0.2105, z), (0.019, 0.0035, 0.0028)), 0.0008, 1))
g.add("body", "steel_grey", loop((-HALF + 0.001, -0.322, -0.028), -1, 0.030, 0.014))

# ---------------------------------------------------------------- receiver on top of the stock
tube = hull([(-0.205, 0.0180, 0.090, 0.070), (-0.196, 0.0208, 0.095, 0.070), (0.110, 0.0208, 0.095, 0.070), (0.136, 0.0185, 0.090, 0.045),
             (0.150, 0.0150, 0.084, 0.042)])
handle_slot = box((-0.020, 0.062, 0.0785), (0.012, 0.112, 0.0075))
cut(tube, handle_slot, *[line([(-0.19, 0.082), (0.130, 0.082)], s * 0.0208, 0.0012, 0.0012) for s in (1,)])
g.add("body", "steel", bevel(tube, 0.0010, 2))
g.add("body", "dark", box((-0.0140, 0.062, 0.0785), (0.004, 0.108, 0.0072)))
for y in (-0.170, -0.050, 0.100):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * 0.0208, y, 0.0885), (s, 0, 0), 0.0030, 0.001, "hex"))
g.add("body", "steel", bevel(hull([(-0.2075, 0.0135, 0.089, 0.073), (-0.2035, 0.0160, 0.091, 0.072)]), 0.0006, 1))

# The sight rail on two struts.
strut_back = prism([(-0.112, 0.093), (-0.064, 0.093), (-0.074, 0.129), (-0.102, 0.129)], 0.0075)
strut_front = prism([(0.072, 0.093), (0.124, 0.093), (0.128, 0.129), (0.096, 0.129)], 0.0075)
for st in (strut_back, strut_front):
    g.add("body", "steel", bevel(st, 0.0022, 2))
for y in (-0.088, 0.104):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * 0.0075, y, 0.103), (s, 0, 0), 0.0034, 0.0011, "hex"))
g.add("body", "steel", *rail(-0.106, 0.132, 0.1275, scale=0.92))

g.add("body", "steel", bevel(box((0, -0.1085, 0.110), (0.0050, 0.0050, 0.030), (-18, 0, 0)), 0.0012, 1))
g.add("body", "steel_grey", screw((0, -0.1110, 0.102), (0, -0.95, 0.31), 0.0040, 0.0012, "slot"), screw((0, -0.1055, 0.119), (0, -0.95, 0.31), 0.0030, 0.0010, "hex"))

# Rear sight: a small drum with an aperture between two wings. Front sight: a post between two ears.
g.add("body", "steel", bevel(box((0, REAR, 0.1385), (0.022, 0.026, 0.0070)), 0.0012, 2))
g.add("body", "steel", *peep(REAR, SIGHT, 0.0036, 0.0075, 0.0048, base=0.139))
for s in (-1, 1):
    wing = prism([(REAR - 0.012, 0.139), (REAR + 0.012, 0.139), (REAR + 0.007, 0.157), (REAR - 0.005, 0.160), (REAR - 0.010, 0.152)], 0.0015, s * 0.0112)
    g.add("body", "steel", bevel(wing, 0.0006, 1))
g.add("body", "steel_grey", knob((0.0126, REAR, 0.1405), (0.0185, REAR, 0.1405), 0.0058, 14))
g.add("body", "steel", bevel(box((0, FRONT, 0.1385), (0.020, 0.022, 0.0070)), 0.0012, 2))
g.add("body", "steel", *front_post(FRONT, SIGHT, 0.140, 0.0011, 0.0115, 0.010, "ears"))
g.add("body", "white_paint", rod((0, FRONT - 0.0012, SIGHT - 0.0024), (0, FRONT - 0.0016, SIGHT - 0.0024), 0.0008, n=10))

# ---------------------------------------------------------------- barrel group: collar, gas plug, short barrel, slotted muzzle
collar = hull([(0.140, 0.0170, 0.086, 0.040), (0.150, 0.0180, 0.082, 0.040), (0.186, 0.0180, 0.082, 0.040), (0.196, 0.0140, 0.076, 0.046)])
g.add("body", "steel", bevel(collar, 0.0014, 2))
g.add("body", "steel", lathe((0, 0.140, 0.0855), (0, 0.222, 0.0855), [(0, 0.0085), (0.060, 0.0085), (0.062, 0.0070), (0.074, 0.0070), (0.076, 0.0092), (0.082, 0.0092), (0.082, 0.005)], 20))
g.add("body", "steel_grey", knob((0, 0.222, 0.0855), (0, 0.233, 0.0855), 0.0090, 12, 0.001))
g.add("body", "steel", lathe((0, 0.190, BORE), (0, 0.372, BORE), [(0, 0.0118), (0.030, 0.0118), (0.032, 0.0096), (0.100, 0.0092), (0.102, 0.0086), (0.182, 0.0086)], 24))
g.add("body", "steel", knob((0, 0.262, BORE), (0, 0.286, BORE), 0.0122, 16, 0.0010))
g.add("body", "steel", flash_hider(0.352, MUZZLE, BORE, 0.0114, 0.0038, 6))
g.add("body", "dark", rod((0, 0.366, BORE), (0, 0.390, BORE), 0.0056, n=16))
g.add("body", "steel_grey", loop((-0.0170, 0.176, 0.052), -1, 0.022, 0.012))

# The folding front grip, unfolded: a hinge block under the collar and a grip raked a little forward.
g.add("body", "steel", bevel(box((0, 0.163, 0.034), (0.030, 0.036, 0.018)), 0.0040, 2))
g.add("body", "steel_grey", screw((-0.015, 0.163, 0.035), (-1, 0, 0), 0.0054, 0.0016, "slot"), screw((0.015, 0.163, 0.035), (1, 0, 0), 0.0054, 0.0016, "slot"))
rake = math.radians(9)
def post(t, half, deep):
    y, z = 0.163 + math.sin(rake) * t, 0.028 - math.cos(rake) * t
    return [(half * math.cos(math.tau * i / 24), y + deep * math.sin(math.tau * i / 24), z + deep * math.sin(math.tau * i / 24) * math.tan(rake)) for i in range(24)]
fore = loft([post(t, w, d) for t, w, d in ((0.000, 0.0120, 0.0150), (0.008, 0.0165, 0.0196), (0.014, 0.0140, 0.0168), (0.030, 0.0150, 0.0178),
             (0.062, 0.0155, 0.0184), (0.092, 0.0150, 0.0178), (0.100, 0.0170, 0.0200), (0.108, 0.0150, 0.0176))])
cut(fore, *[box((0, 0.163 + math.sin(rake) * t + s * 0.0185, 0.028 - math.cos(rake) * t), (0.040, 0.0045, 0.0055), (9, 0, 0)) for t in (0.034, 0.048, 0.062, 0.076) for s in (-1, 1)])
g.add("body", "polymer_green", bevel(fore, 0.0011, 2, 34))

# ---------------------------------------------------------------- cocking handle on the left, trigger, bolt
g.add("handle", "steel_grey", bevel(box((-0.0215, 0.105, 0.0785), (0.013, 0.013, 0.0064)), 0.0014, 2))
g.add("handle", "steel", bevel(rod((-0.026, 0.105, 0.0785), (-0.0420, 0.105, 0.0785), 0.0058, 0.0066, n=18), 0.0018, 2))
g.add("handle", "polymer_green", *[bevel(rod((x, 0.105, 0.0785), (x - 0.0028, 0.105, 0.0785), 0.0074, n=18), 0.0006, 1) for x in (-0.0315, -0.0370)])
g.add("trigger", "polymer", trigger(0.0, 0.018, -0.022, 0.0050))
g.add("bolt", "bright", bevel(box((0.0150, -0.158, 0.056), (0.0080, 0.070, 0.0180)), 0.0022, 3))
g.add("bolt", "steel_grey", bevel(box((0.0186, -0.146, 0.059), (0.0022, 0.030, 0.0046)), 0.0007, 2))
g.add("bolt", "steel_grey", rod((0.0180, -0.178, 0.054), (0.0202, -0.178, 0.054), 0.0030, n=12))

# ---------------------------------------------------------------- magazine: curved, waffled, with the rounds showing through
TOP_Y, TOP_Z, LENGTH, RADIUS = -0.150, 0.026, 0.180, 0.55
def bent(t, off=0.0):
    """A point t metres down the magazine, off metres ahead of its middle line, and the slope there."""
    a = t / RADIUS
    return TOP_Y + RADIUS * (1 - math.cos(a)) + off * math.cos(a), TOP_Z - RADIUS * math.sin(a) + off * math.sin(a), a
shell, foot = magazine(TOP_Y, TOP_Z, LENGTH, depth=0.0325, half=0.0118, curve=RADIUS, ribs=((-0.86, -0.80),), base=0.0085, flare=0.0022)
cells, shows = [], []
for row in range(7):
    t = 0.046 + row * 0.0188
    for col, off in enumerate((-0.0185, 0.0030, 0.0210)):
        y, z, a = bent(t, off)
        for s in (-1, 1):
            cells.append(box((s * 0.0122, y, z), (0.0030, 0.0150 if col < 2 else 0.0120, 0.0138), (math.degrees(a), 0, 0)))
            if col < 2:
                shows.append(box((s * 0.01045, y, z), (0.0006, 0.0128, 0.0068), (math.degrees(a), 0, 0)))
cut(shell, *cells)
g.add("magazine", "mag_smoke", shell)
g.add("magazine", "mag_rounds", *shows)
g.add("magazine", "mag_smoke", foot)
cartridge(g, "magazine", (0.0012, -0.178, 0.029), "5.56")
cartridge(g, "round", (0, 0, 0), "5.56")

load = bent(0.125)
for name, at in {"sight_rear": (0, REAR, SIGHT), "sight_front": (0, FRONT, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.027, -0.170, 0.056),
                 "handle": (-0.040, 0.105, 0.0785), "grip": (0, -0.043, -0.032), "guard": (0, 0.171, -0.022), "load_point": (0, load[0], load[1]),
                 "trigger_pivot": (0, 0.002, 0.020)}.items():
    g.point(name, at)
g.finish(2048, hold="FOREGRIP", feed="BOX", chamber="HANDLE_LEFT", handle_pull=(0, -0.085, 0), load_rock=8,
    bolt_travel=0.055, locks_open=True, eye_relief=0.19, grip_lean=18, guard_half=0.0158, **HIP)
