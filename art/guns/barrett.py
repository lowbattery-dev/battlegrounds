"""Barrett M82A1: long two-piece box receiver, fluted recoiling barrel with the two-chamber arrow brake, ten .50 rounds
in a huge box, carry handle, long glass on a rail, folded bipod and a rear monopod."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _fifties import *

# Real measure: 1.448 m overall, 737 mm barrel, receiver about 63 mm wide, .50 BMG (138 mm round), 10-round box.
BUTT, MUZZLE = -0.400, 1.050
BORE = 0.068
HALF, UNDER, TOP = 0.0315, 0.035, 0.112                # the upper receiver
REAR, FRONT = -0.345, 0.575
BARREL_R = 0.0205
RAIL = TOP - 0.0004
SCOPE_Z, EYE, GLASS = 0.171, -0.112, 0.405
RINGS = (-0.030, 0.150)
MAG_Y, MAG_TOP, MAG_LONG, MAG_DEPTH, MAG_HALF = 0.122, 0.028, 0.182, 0.072, 0.0215

g = Gun("barrett")


def across(y, w=HALF, under=UNDER, top=TOP, roof=0.018, narrow=0.55):
    """One cross-cut of the upper receiver: flat sides under a chamfered roof."""
    return [(-w + 0.003, y, under), (w - 0.003, y, under), (w, y, under + 0.004), (w, y, top - roof), (w * narrow, y, top), (-w * narrow, y, top),
            (-w, y, top - roof), (-w, y, under + 0.004)]


# ---------------------------------------------------------------- upper receiver: hollow in front, round the moving barrel
upper = loft([across(REAR), across(FRONT - 0.008), across(FRONT, HALF - 0.003, UNDER + 0.004, TOP - 0.004)])
slot = lambda y, long, z, high: bevel(box((0, y, z), (0.12, long, high)), high * 0.45, 2, 60)
cut(upper,
    rod((0, 0.245, BORE), (0, FRONT + 0.02, BORE), 0.0270, n=20),
    *[slot(y, 0.040, BORE + 0.002, 0.022) for y in (0.292, 0.346, 0.400, 0.454, 0.508)],
    box((HALF, 0.094, BORE + 0.008), (0.028, 0.112, 0.030)),                 # ejection port, right
    box((HALF, 0.180, BORE - 0.004), (0.022, 0.130, 0.011)),                 # slot for the cocking handle
    box((0, MAG_Y, UNDER), (MAG_HALF * 2 + 0.002, MAG_DEPTH * 2 + 0.004, 0.030)))
g.add("body", "steel_grey", bevel(upper, 0.0012, 1, 40))
g.add("body", "dark", box((0.010, 0.140, BORE - 0.002), (0.022, 0.206, 0.034)))
# Pressed ribs along the sides, the rivet rows, and the seam to the lower.
for s in (-1, 1):
    for y0, y1, z in ((-0.335, 0.020 if s > 0 else 0.232, 0.0485), (-0.335, 0.020 if s > 0 else 0.232, 0.0880), (0.262, 0.540, 0.0432)):
        g.add("body", "steel", bevel(prism([(y0, z - 0.0042), (y1, z - 0.0042), (y1 + 0.006, z), (y1, z + 0.0042), (y0, z + 0.0042), (y0 - 0.006, z)], 0.0016, s * HALF), 0.0010, 1))
    for y, z in ((-0.300, 0.068), (-0.215, 0.068), (-0.130, 0.068), (0.250, 0.078), (0.250, 0.052), (0.555, 0.090), (0.555, 0.048)):
        g.add("body", "steel_grey", screw((s * HALF, y, z), (s, 0, 0), 0.0050, 0.0014, "plain"))
    g.add("body", "dark", box((s * (HALF + 0.0001), -0.050, UNDER + 0.0012), (0.0008, 0.580, 0.0012)))
# Front collar that carries the barrel.
g.add("body", "steel_grey", pipe((0, FRONT - 0.018, BORE), (0, FRONT + 0.010, BORE), 0.0310, 0.0222, n=28, depth=0.028))
g.add("body", "white_paint", text("82A1  .50", (-HALF - 0.0002, -0.090, 0.0690), 0.0105, (-1, 0, 0), (0, -1, 0), 0.0003))

# ---------------------------------------------------------------- lower receiver: trigger housing, magazine well, rear end
lower = prism([(REAR, -0.028), (-0.262, -0.028), (-0.215, -0.006), (0.040, -0.006), (0.044, -0.020), (0.200, -0.020), (0.212, -0.004), (0.245, 0.010),
               (0.245, UNDER + 0.001), (REAR, UNDER + 0.001)], 0.0298)
cut(lower, box((0, MAG_Y, 0.004), (MAG_HALF * 2 + 0.002, MAG_DEPTH * 2 + 0.004, 0.090)),
    *[bevel(prism([(y0, 0.004), (y1, 0.004), (y1, 0.022), (y0, 0.022)], 0.0045, s * 0.0322), 0.0040, 1) for s in (-1, 1) for y0, y1 in ((-0.325, -0.235), (-0.180, -0.100))])
g.add("body", "paint_black", bevel(lower, 0.0018, 1))
g.add("body", "dark", box((0, MAG_Y, MAG_TOP + 0.014), (MAG_HALF * 2 + 0.001, MAG_DEPTH * 2 + 0.002, 0.004)))
for s in (-1, 1):
    g.add("body", "steel", bevel(prism([(0.040, -0.016), (0.204, -0.016), (0.212, 0.000), (0.212, 0.012), (0.040, 0.012)], 0.0016, s * 0.0302), 0.0010, 1))
    # The two big takedown pins and the small ones of the trigger group.
    for y, z, r in ((-0.232, 0.016, 0.0092), (0.226, 0.022, 0.0092), (-0.004, 0.020, 0.0046), (-0.036, 0.006, 0.0046)):
        g.add("body", "steel_grey", screw((s * 0.0298, y, z), (s, 0, 0), r, 0.0022, "plain"))
# Selector with its marks, magazine release.
g.add("body", "steel_grey", rod((-0.0295, -0.052, 0.018), (-0.0345, -0.052, 0.018), 0.0085, n=16))
g.add("body", "steel_grey", bevel(prism([(-0.056, 0.013), (-0.018, 0.018), (-0.017, 0.025), (-0.054, 0.024)], 0.0022, -0.0350), 0.0012, 1))
g.add("body", "white_paint", rod((-0.0295, -0.078, 0.022), (-0.0304, -0.078, 0.022), 0.0028, n=10))
g.add("body", "red_paint", rod((-0.0295, -0.028, 0.004), (-0.0304, -0.028, 0.004), 0.0028, n=10))
g.add("body", "steel_grey", bevel(prism([(0.040, -0.014), (0.048, -0.014), (0.046, -0.040), (0.038, -0.044), (0.034, -0.039), (0.040, -0.034)], 0.0070), 0.0012, 1))

# ---------------------------------------------------------------- grip, guard, trigger
g.add("body", "polymer_stipple", grip((-0.050, 0.000), lean=18, length=0.112, width=0.0165, depth=0.0240))
g.add("body", "polymer", bevel(prism([(-0.084, -0.002), (-0.022, -0.002), (-0.026, -0.018), (-0.076, -0.022), (-0.098, -0.004)], 0.0156), 0.0030, 1))
g.add("body", "steel_grey", screw((0, -0.086, -0.108), (0, 0, -1), 0.0062, 0.0014, "plain"))
g.add("body", "paint_black", trigger_guard(-0.028, 0.046, -0.004, drop=0.040, width=0.0140, thick=0.0034))
g.add("trigger", "steel_grey", trigger(top=0.002, bottom=-0.0300, half=0.0038))

# ---------------------------------------------------------------- bolt and carrier, the cocking handle riding in them
g.add("bolt", "bright", bevel(rod((0.0090, 0.040, BORE + 0.006), (0.0090, 0.215, BORE + 0.006), 0.0170, n=18), 0.0010, 1))
for y in (0.066, 0.090, 0.114):
    g.add("bolt", "dark", box((0.0262, y, BORE + 0.012), (0.0010, 0.014, 0.0040)))
g.add("bolt", "steel_grey", bevel(box((0.0252, 0.140, BORE + 0.004), (0.0026, 0.034, 0.0080)), 0.0008, 1))
KNOB = (0.0600, 0.228, BORE - 0.004)
g.add("bolt", "steel_grey", bevel(box((0.0330, KNOB[1], KNOB[2]), (0.030, 0.016, 0.0085)), 0.0022, 1))
g.add("bolt", "steel", bevel(rod((0.046, KNOB[1], KNOB[2]), (0.072, KNOB[1], KNOB[2]), 0.0095, n=16), 0.0026, 1))
g.add("bolt", "steel_grey", knob((0.056, KNOB[1], KNOB[2]), (0.069, KNOB[1], KNOB[2]), 0.0108, 10))

# ---------------------------------------------------------------- the barrel: heavy, deeply fluted
barrel = turned(0, BORE, 0.215, [(0.215, 0.0215), (0.600, 0.0215), (0.615, BARREL_R), (0.905, BARREL_R - 0.0010), (0.925, BARREL_R - 0.0010)], 28)
fluted(barrel, BORE, BARREL_R, 0.250, 0.875, 8, 0.0046, 0.0032)
g.add("body", "steel", bevel(barrel, 0.0006, 1, 40))
g.add("body", "steel_grey", knob((0, 0.898, BORE), (0, 0.920, BORE), 0.0238, 12))

# ---------------------------------------------------------------- the arrow brake: two swept chambers
brake = loft([oval((0, y, BORE), w, h, n=24, power=5.0) for y, w, h in (
    (0.915, 0.0240, 0.0230), (0.932, 0.0250, 0.0255), (0.934, 0.0560, 0.0255), (0.950, 0.0545, 0.0255), (0.983, 0.0330, 0.0250), (0.986, 0.0270, 0.0235),
    (0.993, 0.0270, 0.0235), (0.996, 0.0500, 0.0250), (1.010, 0.0480, 0.0250), (MUZZLE - 0.004, 0.0240, 0.0230), (MUZZLE, 0.0190, 0.0200))])
ports = [bevel(box((s * 0.046, y, BORE), (0.062, 0.0170, 0.0300), (0, 0, -s * 27)), 0.0055, 1, 60) for y in (0.950, 1.006) for s in (-1, 1)]
cut(brake, rod((0, 0.905, BORE), (0, MUZZLE + 0.02, BORE), 0.0088, n=18), *ports)
g.add("body", "steel_grey", bevel(brake, 0.0014, 1, 40))
g.add("body", "dark", rod((0, 0.922, BORE), (0, 0.928, BORE), 0.0095, n=16))
for y in (0.944, 1.003):
    g.add("body", "steel", screw((0, y, BORE + 0.0250), (0, 0, 1), 0.0052, 0.0012, "hex"))

# ---------------------------------------------------------------- rail, folded iron sights, carry handle
g.add("body", "paint_black", toothed_rail(-0.075, 0.262, RAIL, half=0.0110))
g.add("body", "paint_black", bevel(box((0, -0.150, TOP + 0.005), (0.028, 0.040, 0.012)), 0.0030, 1))
g.add("body", "steel", bevel(box((0, -0.136, TOP + 0.014), (0.022, 0.050, 0.008)), 0.0026, 1))
g.add("body", "paint_black", bevel(box((0, 0.540, TOP + 0.002), (0.026, 0.040, 0.012)), 0.0030, 1))
g.add("body", "steel", bevel(box((0, 0.520, TOP + 0.011), (0.010, 0.052, 0.007)), 0.0022, 1))
for y in (-0.150, 0.540):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * 0.0140, y, TOP + 0.004), (s, 0, 0), 0.0042, 0.0012, "plain"))
for y in (0.355, 0.480):
    g.add("body", "paint_black", bevel(box((0, y, TOP + 0.003), (0.034, 0.024, 0.012)), 0.0030, 1))
    g.add("body", "steel_grey", screw((-0.0168, y, TOP + 0.004), (-1, 0, 0), 0.0054, 0.0014, "slot"))
path = smooth_path([(0, 0.355, TOP + 0.006), (0, 0.362, TOP + 0.036), (0, 0.378, TOP + 0.046), (0, 0.457, TOP + 0.046), (0, 0.473, TOP + 0.036), (0, 0.480, TOP + 0.006)], 3)
g.add("body", "steel", sweep(path, round_section(0.0068, 8), up=(1, 0, 0)))
g.add("body", "rubber_ribs", bevel(rod((0, 0.380, TOP + 0.046), (0, 0.455, TOP + 0.046), 0.0112, n=14), 0.0028, 1))
# Cheek pad on the back of the receiver.
g.add("body", "polymer_stipple", bevel(stock_of([(-0.338, 0.0200, 0.128, 0.104), (-0.322, 0.0245, 0.134, 0.102), (-0.205, 0.0245, 0.134, 0.102), (-0.182, 0.0180, 0.120, 0.104)], 3.2, 24), 0.0016, 1, 40))

# ---------------------------------------------------------------- butt plate, thick recoil pad, monopod
plate = prism([(REAR - 0.006, 0.118), (REAR + 0.012, 0.118), (REAR + 0.012, -0.040), (REAR - 0.006, -0.040)], 0.0335)
g.add("body", "steel", bevel(plate, 0.0040, 1))
pad = loft([section(y, w, t, b, 4.5, 28) for y, w, t, b in ((REAR - 0.006, 0.0330, 0.118, -0.048), (BUTT + 0.010, 0.0340, 0.120, -0.052), (BUTT, 0.0290, 0.113, -0.045))])
g.add("body", "rubber_ribs", bevel(pad, 0.0014, 1))
for z in (0.092, -0.014):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * 0.0332, REAR + 0.002, z), (s, 0, 0), 0.0058, 0.0016, "hex"))
monopod(g, -0.318, -0.024, -0.112)
# Sling loops on the left.
for y, z, x in ((-0.285, 0.040, -0.0315), (0.232, 0.096, -0.0315)):
    g.add("body", "steel_grey", rod((x + 0.002, y, z), (x - 0.006, y, z), 0.0070, n=10))
    g.add("body", "steel_grey", sling_loop((x - 0.004, y, z), 0.030, 0.014, 0.0022, side=True))

# ---------------------------------------------------------------- bipod, folded forward
folded_bipod(g, 0.535, 0.004, UNDER + 0.002, half=0.042, length=0.320)

# ---------------------------------------------------------------- the glass
big_scope(g, SCOPE_Z, EYE, GLASS, RINGS, RAIL + 0.0058)

# ---------------------------------------------------------------- the 10-round magazine
body, base = magazine(MAG_Y, MAG_TOP, MAG_LONG, depth=MAG_DEPTH, half=MAG_HALF - 0.0006, ribs=((-0.72, -0.48), (-0.20, 0.06), (0.36, 0.64)), base=0.0120, flare=0.0028)
g.add("magazine", "steel_grey", body)
g.add("magazine", "paint_black", base)
# Pressed stiffeners across the lower half, and the feed lips.
for s in (-1, 1):
    g.add("magazine", "steel", bevel(box((s * (MAG_HALF - 0.0006), MAG_Y, MAG_TOP - 0.150), (0.0030, MAG_DEPTH * 1.8, 0.012)), 0.0012, 1))
    g.add("magazine", "steel_grey", bevel(box((s * 0.0172, MAG_Y - 0.006, MAG_TOP + 0.003), (0.0064, 0.104, 0.0080), (0, s * -24, 0)), 0.0010, 1))
cartridge(g, "magazine", (0.0028, MAG_Y - 0.066, MAG_TOP + 0.0060), ".50")
cartridge(g, "round", (0.0, 0.0, 0.0), ".50")

load = magazine_end(MAG_Y, MAG_TOP, MAG_LONG, t=0.125)
for name, at in {"sight_rear": (0, EYE, SCOPE_Z), "sight_front": (0, EYE + GLASS, SCOPE_Z), "muzzle": (0, MUZZLE, BORE), "port": (0.034, 0.095, BORE + 0.010),
                 "handle": KNOB, "grip": (0, -0.062, -0.046), "guard": (0, 0.325, UNDER), "load_point": (0, load[0], load[1]),
                 "trigger_pivot": (0, 0.001, 0.006)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_RIGHT", handle_pull=(0, -0.105, 0), load_rock=10, bolt_travel=0.105,
         locks_open=True, eye_relief=0.09, grip_lean=18, guard_half=HALF, flash=1.8, hip_offset=(-0.004, 0.055, -0.030))
