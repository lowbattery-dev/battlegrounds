"""HK21: the G3 grown into a machine gun. Heavy barrel, vented wooden handguard, bipod, carry handle, 30 rounds."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _hk import *

# Real measure: 1.021 m overall, heavy 450 mm barrel, iron sights 68 mm over the bore, sight radius 0.54 m.
BUTT, MUZZLE = -0.376, 0.645
BACK, FRONT = -0.118, 0.172           # ends of the receiver
GUARD_END = 0.405
TUBE_END = 0.482
FRONT_SIGHT, REAR_SIGHT = 0.466, -0.074
MAG_Y, MAG_TOP, MAG_DEPTH, MAG_LONG, MAG_CURVE = 0.105, 0.040, 0.0362, 0.228, 0.85

# The pale oiled beech of this one's furniture: the kit's wood, lifted.
import kit
HONEY = "wood_honey"
kit.SURFACES[HONEY] = dict(kit.SURFACES["wood"], base=(1.25, 1.0, 0.66), worn=(0.66, 0.48, 0.28))

g = Gun("hk21")

# ---------------------------------------------------------------- receiver, sights, lever, grip
receiver(g, BACK, FRONT, mark="4417")
end_cap(g, BACK)
cocking_tube(g, FRONT - 0.002, TUBE_END, (0.232, 0.345))
handle_at = cocking_lever(g, 0.338)
drum_sight(g, REAR_SIGHT)
hooded_sight(g, FRONT_SIGHT)
grip_frame(g, -0.082, 0.054)
magazine_well(g, MAG_Y, MAG_DEPTH)
# Trunnion: the thick collar the barrel is pressed into.
g.add("body", "steel", bevel(lathe((0, FRONT - 0.004, BORE), (0, FRONT + 0.016, BORE), [(0, 0.019), (0.016, 0.019), (0.020, 0.015)], 32), 0.0008, 2))

# ---------------------------------------------------------------- heavy barrel and flash hider
g.add("body", "steel", lathe((0, FRONT, BORE), (0, MUZZLE - 0.052, BORE), [(0, 0.0135), (0.090, 0.0135), (0.098, 0.0122), (0.270, 0.0118), (0.276, 0.0104), (0.421, 0.0102)], 24))
g.add("body", "steel", flash_hider(MUZZLE - 0.058, MUZZLE, BORE, r=0.0122, bore=0.0044, slits=4))
g.add("body", "steel_grey", knob((0, MUZZLE - 0.064, BORE), (0, MUZZLE - 0.054, BORE), 0.0128, 14))
g.add("body", "dark", rod((0, MUZZLE - 0.030, BORE), (0, MUZZLE - 0.012, BORE), 0.0050))
# Bands that tie the cocking tube to the barrel: under the front sight and at the handguard's end.
for y, deep in ((GUARD_END + 0.010, 0.015), (FRONT_SIGHT - 0.003, 0.024)):
    band = loft([[(x, yy, z) for x, z in ((-0.0105, BORE - 0.006), (-0.014, BORE + 0.006), (-0.0085, BORE + 0.018), (-0.0110, TUBE_Z - 0.006), (0.0110, TUBE_Z - 0.006), (0.0085, BORE + 0.018), (0.014, BORE + 0.006), (0.0105, BORE - 0.006))] for yy in (y - deep / 2, y + deep / 2)])
    g.add("body", "steel", bevel(band, 0.0014, 2))
    g.add("body", "steel", lathe((0, y - deep / 2, BORE), (0, y + deep / 2, BORE), [(0, 0.0150), (deep, 0.0150)], 28))
    g.add("body", "steel", rod((0, y - deep / 2, TUBE_Z), (0, y + deep / 2, TUBE_Z), TUBE_R + 0.0016, n=28))


# ---------------------------------------------------------------- wooden handguard, vented
def fore(y, w, top, bottom, power=3.0):
    return oval((0, y, (top + bottom) / 2), w, (top - bottom) / 2, n=40, power=power)


TOP, LOW = 0.0815, 0.0230
wood = loft([fore(FRONT + 0.012, 0.0218, TOP - 0.003, LOW + 0.005), fore(FRONT + 0.020, 0.0238, TOP, LOW + 0.001),
             fore(0.245, 0.0252, TOP, LOW - 0.001), fore(0.330, 0.0238, TOP, LOW + 0.002),
             fore(GUARD_END - 0.010, 0.0226, TOP - 0.001, LOW + 0.006), fore(GUARD_END - 0.003, 0.0206, TOP - 0.004, LOW + 0.010)])
# Hollow for the barrel, a trough for the cocking tube, and two rows of cooling holes.
cut(wood, rod((0, FRONT - 0.02, BORE), (0, GUARD_END + 0.02, BORE), 0.0162, n=32),
    rod((0, FRONT - 0.02, TUBE_Z), (0, GUARD_END + 0.02, TUBE_Z), TUBE_R + 0.0008, n=32),
    box((-0.020, 0.29, TUBE_Z + 0.002), (0.028, 0.125, 0.0115)))
for i in range(6):
    y = 0.215 + i * 0.031
    for s in (-1, 1):
        cut(wood, bevel(box((s * 0.022, y, 0.0610), (0.016, 0.0190, 0.0100)), 0.0046, 2))
for i in range(5):
    y = 0.231 + i * 0.031
    for s in (-1, 1):
        cut(wood, rod((s * 0.011, y, 0.0420), (s * 0.034, y, 0.0420), 0.0046, n=10))
g.add("body", HONEY, bevel(wood, 0.0011, 2, 40))
g.add("body", "dark", rod((0, FRONT + 0.018, BORE), (0, GUARD_END - 0.012, BORE), 0.0142, n=24))
# Steel cap on the front of the wood, and the pin through its back end.
cap = loft([fore(GUARD_END - 0.0045, 0.0232, TOP - 0.001, LOW + 0.007), fore(GUARD_END + 0.004, 0.0225, TOP - 0.002, LOW + 0.008)])
cut(cap, rod((0, GUARD_END - 0.03, TUBE_Z), (0, GUARD_END + 0.03, TUBE_Z), TUBE_R + 0.0006, n=32))
g.add("body", "steel", bevel(cap, 0.0009, 2))
for s in (-1, 1):
    g.add("body", "steel_grey", screw((s * 0.0232, FRONT + 0.026, 0.0510), (s, 0, 0), 0.0050, 0.0012, "slot"))

# ---------------------------------------------------------------- carry handle, folded out to the right
COLLAR = GUARD_END + 0.022
g.add("body", "steel", bevel(rod((0, COLLAR - 0.007, BORE), (0, COLLAR + 0.007, BORE), 0.0172, n=32), 0.0009, 2))
g.add("body", "steel_grey", screw((0, COLLAR, BORE - 0.017), (0, 0, -1), 0.0045, 0.002, "hex"))
for s in (-1, 1):
    g.add("body", "steel", bevel(box((0.0185, COLLAR + s * 0.0065, BORE - 0.002), (0.012, 0.0035, 0.012)), 0.001, 2))
g.add("body", "steel_grey", rod((0.0205, COLLAR - 0.010, BORE - 0.002), (0.0205, COLLAR + 0.010, BORE - 0.002), 0.0030, n=12))
arm = smooth_path([(0.021, COLLAR, BORE - 0.002), (0.040, COLLAR - 0.003, BORE - 0.006), (0.0510, COLLAR - 0.014, BORE - 0.012), (0.0525, COLLAR - 0.030, BORE - 0.014)], 6)
g.add("body", "steel_grey", sweep(arm, round_section(0.0038, 8), up=(0, 0, 1)))
g.add("body", "rubber_ribs", bevel(lathe((0.0525, COLLAR - 0.026, BORE - 0.014), (0.0525, COLLAR - 0.114, BORE - 0.014), [(0, 0.0070), (0.004, 0.0108), (0.040, 0.0100), (0.080, 0.0110), (0.087, 0.0085), (0.088, 0.004)], 28), 0.0006, 1, 40))
g.add("body", "steel_grey", screw((0.0525, COLLAR - 0.114, BORE - 0.014), (0, -1, 0), 0.0048, 0.0014, "slot"))

# ---------------------------------------------------------------- bipod, folded forward under the barrel
HINGE = FRONT_SIGHT - 0.004
g.add("body", "steel", bevel(box((0, HINGE, BORE - 0.0165), (0.034, 0.022, 0.012)), 0.0022, 2))
for s in (-1, 1):
    g.add("body", "steel_grey", screw((s * 0.0170, HINGE, BORE - 0.0165), (s, 0, 0), 0.0042, 0.0014, "hex"))
    leg = [(s * 0.0150, HINGE + 0.004, BORE - 0.0180), (s * 0.0135, HINGE + 0.150, BORE - 0.0180)]
    g.add("body", "steel", bevel(sweep(leg, flat_section(0.0090, 0.0075), up=(1, 0, 0)), 0.0022, 2))
    g.add("body", "dark", bevel(box((s * 0.0181, HINGE + 0.080, BORE - 0.0180), (0.0006, 0.095, 0.0028)), 0.0002, 1))
    g.add("body", "steel_grey", rod((s * 0.0135, HINGE + 0.148, BORE - 0.0180), (s * 0.0135, HINGE + 0.176, BORE - 0.0185), 0.0040, 0.0032, n=16))
    foot = prism([(HINGE + 0.168, BORE - 0.0145), (HINGE + 0.182, BORE - 0.0155), (HINGE + 0.186, BORE - 0.0285), (HINGE + 0.171, BORE - 0.0255)], 0.0052, s * 0.0135)
    g.add("body", "steel", bevel(foot, 0.0014, 2))
g.add("body", "steel_grey", spring((-0.012, HINGE + 0.035, BORE - 0.0185), (0.012, HINGE + 0.035, BORE - 0.0185), 0.0026, 0.0007, 4))


# ---------------------------------------------------------------- wooden buttstock
def butt(y, w, top, bottom, power=2.8):
    return oval((0, y, (top + bottom) / 2), w, (top - bottom) / 2, n=40, power=power)


NECK = BACK - 0.009
stock = loft([butt(NECK, 0.0168, 0.0930, 0.0310, 3.6), butt(NECK - 0.020, 0.0185, 0.0885, 0.0220, 3.2), butt(NECK - 0.058, 0.0192, 0.0830, 0.0030),
              butt(-0.245, 0.0198, 0.0790, -0.0180), butt(-0.310, 0.0204, 0.0765, -0.0345), butt(-0.362, 0.0208, 0.0750, -0.0470)])
g.add("body", HONEY, bevel(stock, 0.0010, 2, 45))
pad = loft([butt(-0.3616, 0.0214, 0.0756, -0.0478), butt(-0.3730, 0.0214, 0.0756, -0.0478), butt(BUTT, 0.0194, 0.0730, -0.0452)])
g.add("body", "rubber_ribs", bevel(pad, 0.0010, 2))
g.add("body", "steel", bevel(loft([butt(NECK + 0.0004, 0.0180, 0.0948, 0.0298, 3.6), butt(NECK - 0.012, 0.0188, 0.0925, 0.0260, 3.4)]), 0.0008, 2))
for s in (-1, 1):
    g.add("body", "steel_grey", screw((s * 0.0196, -0.305, 0.016), (s, 0, 0), 0.0070, 0.0010, "slot"))
g.add("body", "steel_grey", sling_loop((0, -0.310, -0.0355), 0.022, 0.015, 0.0017))

# ---------------------------------------------------------------- 30-round magazine
body, plate = magazine(MAG_Y, MAG_TOP, MAG_LONG, depth=MAG_DEPTH - 0.0012, half=0.0134, curve=MAG_CURVE, ribs=((-0.58, -0.18), (0.18, 0.58)))
g.add("magazine", "steel", body)
g.add("magazine", "steel_grey", plate)
for s in (-1, 1):
    g.add("magazine", "steel_grey", bevel(box((s * 0.0105, MAG_Y - 0.004, MAG_TOP + 0.003), (0.0042, 0.046, 0.0062), (0, s * -24, 0)), 0.0008, 2))
cartridge(g, "magazine", (0.0016, MAG_Y - 0.0345, MAG_TOP + 0.0040), "7.62x51")
cartridge(g, "round", (0.0, 0.0, 0.0), "7.62x51")

load = magazine_end(MAG_Y, MAG_TOP, MAG_LONG, curve=MAG_CURVE, t=0.135)
for name, at in {"sight_rear": (0, REAR_SIGHT, SIGHT), "sight_front": (0, FRONT_SIGHT, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.020, 0.062, 0.068),
                 "handle": handle_at, "grip": (0, -0.052, -0.028), "guard": (0, 0.275, LOW), "load_point": (0, load[0], load[1]), "trigger_pivot": (0, 0.002, 0.016)}.items():
    g.point(name, at)
g.finish(2048, hold="GUARD", feed="BOX", chamber="HANDLE_LEFT", handle_pull=(0, -0.090, 0), load_rock=12,
    bolt_travel=0.060, locks_open=False, eye_relief=0.215, peep=0.0049, grip_lean=18, guard_half=0.0250)
