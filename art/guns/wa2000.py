"""Walther WA2000: a bullpup marksman's rifle, walnut on a black frame, fluted barrel between two rails, big telescope."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _snipers import *

# Real measure: 905 mm overall, 650 mm fluted barrel, .300 Win Mag, 6-round box behind the grip, 56 mm telescope.
BUTT, MUZZLE = -0.440, 0.465
BORE = 0.056
HALF = 0.0215                        # half width of the receiver
BACK, FRONT = -0.285, 0.065          # the receiver block
RAIL_Z, RAIL_END = 0.094, 0.392      # underside of the top bridge and its front end
SCOPE_Z, EYE, OBJECTIVE, SIDE = 0.156, -0.232, 0.130, 0.0
MAG_Y, MAG_TOP, MAG_LONG, MAG_DEPTH = -0.122, 0.022, 0.088, 0.0465

g = Gun("wa2000")

# ---------------------------------------------------------------- receiver block with its pockets and screws
shell = prism([(BACK, 0.020), (-0.060, 0.016), (FRONT - 0.012, 0.016), (FRONT, 0.028), (FRONT, 0.088), (FRONT - 0.014, 0.096), (BACK + 0.020, 0.096), (BACK, 0.084)], HALF)
port = box((HALF, -0.135, 0.064), (0.016, 0.098, 0.026))
pockets = []
for s in (-1, 1):
    pockets.append(bevel(box((s * HALF, -0.010, 0.044), (0.0050, 0.098, 0.027)), 0.0030, 2))
    pockets.append(bevel(box((s * HALF, -0.232, 0.052), (0.0050, 0.060, 0.034)), 0.0030, 2))
cut(shell, box((0, MAG_Y, 0.012), (0.030, MAG_DEPTH * 2 + 0.006, 0.040)), port, *pockets)
g.add("body", "paint_black", bevel(shell, 0.0014, 2))
g.add("body", "dark", box((0, -0.140, 0.062), (0.032, 0.125, 0.028)))
for y, z in ((0.052, 0.034), (0.052, 0.078), (-0.072, 0.028), (-0.072, 0.082), (-0.188, 0.028), (-0.188, 0.084), (-0.272, 0.032), (-0.272, 0.072)):
    for s in (-1, 1):
        g.add("body", "steel_grey", screw((s * (HALF - 0.0002), y, z), (s, 0, 0), 0.0040, 0.0012, "hex"))
for s in (-1, 1):
    g.add("body", "steel", bevel(box((s * (HALF + 0.0003), -0.012, 0.066), (0.0016, 0.104, 0.0050)), 0.0006, 2))
g.add("body", "white_paint", text("WA 0417", (-HALF + 0.0024, -0.012, 0.045), 0.0062, (-1, 0, 0), (0, -1, 0), 0.00005))
g.add("body", "white_paint", text(".300 WIN", (HALF - 0.0024, -0.008, 0.045), 0.0058, (1, 0, 0), (0, 1, 0), 0.00005))
g.add("body", "red_paint", rod((-HALF - 0.0002, -0.070, 0.056), (-HALF - 0.0006, -0.070, 0.056), 0.0022, n=10))

# The bolt seen through the port, and the brass deflector.
g.add("bolt", "bright", bevel(rod((0.0110, -0.185, 0.064), (0.0110, -0.090, 0.064), 0.0100, n=24), 0.0010, 2))
g.add("bolt", "steel_grey", bevel(box((0.0196, -0.118, 0.066), (0.0030, 0.030, 0.0058)), 0.0007, 2))
g.add("body", "steel", bevel(prism([(-0.204, 0.050), (-0.186, 0.050), (-0.186, 0.078), (-0.194, 0.078)], 0.0030, HALF + 0.0016), 0.0012, 2))

# The cocking handle on the left, in its slot.
g.add("body", "dark", box((-HALF - 0.0001, -0.005, 0.079), (0.0008, 0.098, 0.0070)))
g.add("handle", "steel_grey", bevel(box((-HALF - 0.0035, 0.030, 0.079), (0.0070, 0.018, 0.0095)), 0.0015, 2))
g.add("handle", "steel_grey", rod((-HALF - 0.004, 0.030, 0.079), (-HALF - 0.020, 0.030, 0.079), 0.0045, n=16))
g.add("handle", "polymer", knob((-HALF - 0.018, 0.030, 0.079), (-HALF - 0.032, 0.030, 0.079), 0.0085, 16))
# Selector and magazine catch.
g.add("body", "steel", bevel(prism([(-0.048, 0.024), (-0.018, 0.021), (-0.012, 0.026), (-0.018, 0.031), (-0.048, 0.030)], 0.0015, -HALF - 0.0015), 0.0008, 2))
g.add("body", "steel_grey", screw((-HALF - 0.0002, -0.044, 0.027), (-1, 0, 0), 0.0052, 0.0034, "slot"))
g.add("body", "steel_grey", bevel(prism([(-0.070, 0.014), (-0.060, 0.014), (-0.062, -0.020), (-0.068, -0.022)], 0.0055), 0.0012, 2))

# ---------------------------------------------------------------- the fluted barrel and its brake
barrel = turned(0, BORE, FRONT - 0.004, [(FRONT - 0.004, 0.0185), (0.095, 0.0185), (0.105, 0.0158), (0.392, 0.0145), (0.398, 0.0118), (0.412, 0.0118)], 32)
flutes = []
for i in range(8):
    a = math.tau * (i + 0.5) / 8
    off = Vector((math.cos(a), 0, math.sin(a))) * 0.0172
    flutes.append(rod((off.x, 0.125, BORE + off.z), (off.x, 0.355, BORE + off.z), 0.0038, n=10))
cut(barrel, *flutes)
g.add("body", "steel", bevel(barrel, 0.0006, 1, 40))
brake = turned(0, BORE, 0.402, [(0.402, 0.0128), (0.406, 0.0156), (MUZZLE - 0.004, 0.0156), (MUZZLE, 0.0142), (MUZZLE, 0.0062), (MUZZLE - 0.03, 0.0062)], 28)
cut(brake, *[bevel(box((0, y, BORE + 0.006), (0.040, 0.0075, 0.0120)), 0.0024, 2) for y in (0.424, 0.440)])
g.add("body", "steel", bevel(brake, 0.0006, 1, 40))
g.add("body", "dark", rod((0, 0.418, BORE), (0, 0.447, BORE), 0.0070, n=20))
g.add("body", "steel_grey", knob((0, 0.092, BORE), (0, 0.106, BORE), 0.0198, 18, 0.0008))

# ---------------------------------------------------------------- top bridge: carries the sight and the folded bipod
bridge = prism([(BACK + 0.040, RAIL_Z), (RAIL_END, RAIL_Z), (RAIL_END, RAIL_Z + 0.008), (RAIL_END - 0.008, RAIL_Z + 0.012), (BACK + 0.048, RAIL_Z + 0.012), (BACK + 0.040, RAIL_Z + 0.006)], 0.0132)
cut(bridge, *[bevel(box((0, y, RAIL_Z + 0.006), (0.05, 0.036, 0.0054)), 0.0026, 2) for y in (0.170, 0.222, 0.274, 0.326)])
g.add("body", "paint_black", bevel(bridge, 0.0012, 2))
g.add("body", "steel", *rail(-0.200, 0.150, RAIL_Z + 0.011, scale=0.95))
# The front bearing: a clamp that ties the bridge to the barrel.
clamp = prism([(0.358, BORE), (0.386, BORE), (0.386, RAIL_Z + 0.002), (0.358, RAIL_Z + 0.002)], 0.0120)
g.add("body", "paint_black", bevel(clamp, 0.0028, 2))
g.add("body", "paint_black", bevel(pipe((0, 0.357, BORE), (0, 0.387, BORE), 0.0196, 0.0142, depth=0.029), 0.0010, 2))
for s in (-1, 1):
    g.add("body", "steel_grey", screw((s * 0.0118, 0.372, 0.083), (s, 0, 0), 0.0036, 0.0012, "hex"))
# Bipod: folded back along both sides of the bridge, with ribbed feet.
g.add("body", "steel", rod((-0.026, 0.372, RAIL_Z + 0.005), (0.026, 0.372, RAIL_Z + 0.005), 0.0062, n=16))
for s in (-1, 1):
    x = s * 0.0225
    g.add("body", "steel", bevel(box((x, 0.372, RAIL_Z + 0.004), (0.0090, 0.022, 0.0140)), 0.0022, 2))
    g.add("body", "paint_black", rod((x, 0.368, RAIL_Z + 0.002), (x, 0.200, RAIL_Z + 0.002), 0.0056, n=16))
    g.add("body", "steel_grey", rod((x, 0.202, RAIL_Z + 0.002), (x, 0.150, RAIL_Z + 0.002), 0.0038, n=14))
    g.add("body", "rubber_ribs", rod((x, 0.152, RAIL_Z + 0.002), (x, 0.128, RAIL_Z + 0.002), 0.0062, n=14))
    g.add("body", "steel_grey", knob((x, 0.224, RAIL_Z + 0.002), (x, 0.214, RAIL_Z + 0.002), 0.0068, 12))
    g.add("body", "steel_grey", screw((s * 0.0268, 0.372, RAIL_Z + 0.005), (s, 0, 0), 0.0040, 0.0012, "slot"))
g.add("body", "steel_grey", spring((-0.018, 0.362, RAIL_Z - 0.001), (0.018, 0.362, RAIL_Z - 0.001), 0.0030, 0.0008, 9))

# ---------------------------------------------------------------- lower frame and the walnut fore-end
spar = prism([(FRONT - 0.010, 0.017), (0.300, 0.021), (0.300, 0.032), (0.080, 0.036), (FRONT - 0.004, 0.044)], 0.0140)
cut(spar, *[bevel(box((0, y, 0.0275), (0.05, 0.040, 0.0048)), 0.0023, 2) for y in (0.130, 0.188, 0.246)])
g.add("body", "paint_black", bevel(spar, 0.0011, 2))
g.add("body", "paint_black", bevel(pipe((0, 0.276, BORE), (0, 0.300, BORE), 0.0188, 0.0140, depth=0.023), 0.0009, 2))
g.add("body", "paint_black", bevel(box((0, 0.288, 0.037), (0.022, 0.024, 0.012)), 0.0025, 2))
fore = stock_of([(FRONT - 0.014, 0.0222, 0.0200, -0.0220), (FRONT, 0.0246, 0.0200, -0.0275), (0.150, 0.0258, 0.0212, -0.0280),
                 (0.245, 0.0240, 0.0222, -0.0190), (0.268, 0.0212, 0.0225, -0.0085), (0.274, 0.0160, 0.0215, -0.0020)], 3.4, 32)
g.add("body", "wood", bevel(fore, 0.0010, 2, 40))
for s in (-1, 1):
    pad = prism([(0.082, -0.018), (0.228, -0.017), (0.238, -0.006), (0.228, 0.008), (0.082, 0.008), (0.074, -0.005)], 0.0016, s * 0.0250)
    g.add("body", "wood_dark_ribs", bevel(pad, 0.0012, 2))
    for y in (0.072, 0.250):
        g.add("body", "steel_grey", screw((s * 0.0248, y, 0.000), (s, 0, 0), 0.0038, 0.0010, "slot"))
g.add("body", "steel_grey", rod((0, 0.215, -0.026), (0, 0.215, -0.036), 0.0050, n=14))
g.add("body", "steel_grey", sling_loop((0, 0.215, -0.035), 0.022, 0.014, 0.0017))

# ---------------------------------------------------------------- pistol grip, guard and trigger
g.add("body", "wood", bevel(stock_of([(-0.066, 0.0200, 0.018, 0.002), (-0.050, 0.0230, 0.018, -0.008), (-0.020, 0.0215, 0.018, 0.002)], 3.4, 28), 0.0012, 2, 40))
hold = grip((-0.040, 0.012), lean=17, length=0.108, width=0.0175, depth=0.0250, swell=1.12, fingers=3)
g.add("body", "wood_grip", hold)
for s in (-1, 1):
    patch = loft([oval((s * x, y, z), 0.0012, d, n=24, tilt=-17) for x, y, z, d in ((0.0180, -0.047, -0.020, 0.012), (0.0186, -0.055, -0.046, 0.015), (0.0182, -0.063, -0.072, 0.014))])
    g.add("body", "wood_grip_checker", bevel(patch, 0.0006, 1, 45))
shelf = loft([section(y, w, t, b, 3.0) for y, w, t, b in ((-0.098, 0.0180, -0.090, -0.099), (-0.080, 0.0252, -0.090, -0.101), (-0.056, 0.0240, -0.090, -0.100), (-0.042, 0.0170, -0.091, -0.098))])
g.add("body", "wood_dark", bevel(shelf, 0.0018, 2, 40))
g.add("body", "steel_grey", screw((0, -0.072, -0.101), (0, 0, -1), 0.0056, 0.0012, "hex"))
g.add("body", "steel", bevel(sweep([(0, y, z) for y, z in smooth_path([(-0.020, 0.014), (-0.022, -0.006), (-0.012, -0.022), (0.010, -0.0255), (0.038, -0.0235), (0.050, -0.010), (0.054, 0.018)], 4)],
                                  flat_section(0.0120, 0.0024)), 0.0006, 2))
g.add("trigger", "steel_grey", trigger(top=0.017, bottom=-0.0175, half=0.0036))

# ---------------------------------------------------------------- the stock behind: frame, walnut sides, cheek rest, pad
rear = prism([(BUTT + 0.022, -0.078), (-0.372, -0.074), (-0.300, -0.030), (-0.230, -0.004), (-0.180, 0.020), (BACK + 0.001, 0.022), (BACK + 0.001, 0.090), (-0.330, 0.090), (BUTT + 0.022, 0.082)], 0.0190)
cut(rear, prism(smooth_path([(-0.392, -0.040), (-0.360, -0.046), (-0.312, -0.012), (-0.318, 0.010), (-0.380, 0.012), (-0.396, -0.002), (-0.392, -0.040)], 3)[:-1], 0.04))
g.add("body", "wood", bevel(rear, 0.0040, 2, 40))
for s in (-1, 1):
    side = prism([(-0.412, 0.030), (-0.300, 0.028), (-0.292, 0.052), (-0.300, 0.078), (-0.412, 0.072)], 0.0022, s * 0.0196)
    g.add("body", "wood_dark_ribs", bevel(side, 0.0014, 2))
    flank = prism([(-0.282, 0.026), (-0.196, 0.022), (-0.226, 0.000), (-0.282, -0.014)], 0.0012, s * 0.0194)
    g.add("body", "wood_dark", bevel(flank, 0.0008, 2))
    for y, z in ((-0.410, -0.062), (-0.300, -0.018), (-0.415, 0.014)):
        g.add("body", "steel_grey", screw((s * 0.0188, y, z), (s, 0, 0), 0.0042, 0.0010, "hex"))
cheek = stock_of([(-0.392, 0.0150, 0.1040, 0.0900), (-0.384, 0.0210, 0.1140, 0.0900), (-0.320, 0.0222, 0.1150, 0.0910), (-0.270, 0.0214, 0.1100, 0.0920), (-0.258, 0.0160, 0.1020, 0.0920)], 2.8)
g.add("body", "wood", bevel(cheek, 0.0012, 2, 40))
for y in (-0.364, -0.290):
    g.add("body", "steel_grey", rod((0, y, 0.082), (0, y, 0.096), 0.0056, n=14))
g.add("body", "steel_grey", knob((-0.0185, -0.327, 0.082), (-0.0270, -0.327, 0.082), 0.0085, 14))
g.add("body", "paint_black", bevel(loft([section(y, 0.0222, 0.096, -0.082, 4.0) for y in (BUTT + 0.016, BUTT + 0.026)]), 0.0014, 2))
for z in (0.052, -0.040):
    g.add("body", "steel_grey", rod((0, BUTT + 0.010, z), (0, BUTT + 0.018, z), 0.0070, n=14))
pad = loft([section(y, w, t, b, 3.6) for y, w, t, b in ((BUTT + 0.0125, 0.0224, 0.097, -0.083), (BUTT + 0.0040, 0.0224, 0.097, -0.083), (BUTT, 0.0196, 0.093, -0.079))])
g.add("body", "rubber_ribs", bevel(pad, 0.0012, 2))
wire_loop(g, [(-0.019, -0.368, -0.054), (-0.027, -0.368, -0.058), (-0.029, -0.368, -0.070), (-0.027, -0.368, -0.078), (-0.019, -0.368, -0.074)], 0.0016)

# ---------------------------------------------------------------- 2.5-10x56 telescope on two rings
body = turned(SIDE, SCOPE_Z, EYE, [(EYE, 0.0196), (EYE + 0.001, 0.0218), (EYE + 0.062, 0.0218), (EYE + 0.076, 0.0196), (EYE + 0.100, 0.0150), (0.028, 0.0150),
              (0.060, 0.0200), (0.082, 0.0296), (0.086, 0.0312), (OBJECTIVE - 0.001, 0.0316), (OBJECTIVE, 0.0304)], 40)
open_ends(body, SCOPE_Z, EYE, OBJECTIVE, 0.0180, 0.0282, SIDE, deep=0.030)
g.add("body", "paint_black", bevel(body, 0.0006, 1, 40))
lenses(g, SCOPE_Z, EYE, OBJECTIVE, 0.0180, 0.0282, SIDE, deep=0.022)
g.add("body", "rubber", bevel(pipe((0, EYE + 0.006, SCOPE_Z), (0, EYE - 0.008, SCOPE_Z), 0.0228, 0.0186, depth=0.012), 0.0012, 2))
g.add("body", "rubber_ribs", turned(SIDE, SCOPE_Z, EYE + 0.032, [(EYE + 0.032, 0.0218), (EYE + 0.034, 0.0238), (EYE + 0.052, 0.0238), (EYE + 0.054, 0.0218)], 40))
g.add("body", "steel", turned(SIDE, SCOPE_Z, 0.100, [(0.100, 0.0314), (0.101, 0.0324), (0.105, 0.0324), (0.106, 0.0314)], 32))
g.add("body", "paint_black", bevel(box((0, -0.048, SCOPE_Z), (0.0325, 0.038, 0.0325)), 0.0070, 3))
turret(g, (0, -0.048, SCOPE_Z), (0, 0, 1), 0.0148, 0.0138, 0.0150, "3579", 22)
turret(g, (0, -0.048, SCOPE_Z), (1, 0, 0), 0.0148, 0.0122, 0.0130, "024", 18)
turret(g, (0, -0.048, SCOPE_Z), (-1, 0, 0), 0.0148, 0.0110, 0.0080, "", 18)
for y in (-0.100, 0.010):
    ring_mount(g, y, SCOPE_Z, RAIL_Z + 0.017, 0.0150, wide=0.018)

# ---------------------------------------------------------------- 6-round magazine behind the grip
body, base = magazine(MAG_Y, MAG_TOP, MAG_LONG, depth=MAG_DEPTH - 0.0010, half=0.0140, ribs=((-0.62, -0.20), (0.04, 0.34), (0.56, 0.78)), base=0.0100, flare=0.0022)
g.add("magazine", "steel", body)
g.add("magazine", "paint_black", base)
for s in (-1, 1):
    g.add("magazine", "steel_grey", bevel(box((s * 0.0108, MAG_Y - 0.006, MAG_TOP + 0.004), (0.0046, 0.062, 0.0066), (0, s * -24, 0)), 0.0008, 2))
cartridge(g, "magazine", (0.0016, MAG_Y - 0.044, MAG_TOP + 0.0045), ".30-06")
cartridge(g, "round", (0.0, 0.0, 0.0), ".30-06")

load = magazine_end(MAG_Y, MAG_TOP, MAG_LONG, t=0.070)
for name, at in {"sight_rear": (0, EYE, SCOPE_Z), "sight_front": (0, OBJECTIVE, SCOPE_Z), "muzzle": (0, MUZZLE, BORE), "port": (0.024, -0.135, 0.066),
                 "handle": (-HALF - 0.026, 0.030, 0.079), "grip": (0, -0.052, -0.035), "guard": (0, 0.165, -0.028), "load_point": (0, load[0], load[1]), "trigger_pivot": (0, 0.002, 0.017)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_LEFT", handle_pull=(0, -0.068, 0), bolt_travel=0.085,
         locks_open=True, eye_relief=0.09, grip_lean=17, guard_half=0.026)
