"""MP5K: the MP5 cut down to a fist and a half. Upright front grip, hand stop, curved 30-round magazine, no stock."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from _hk import *

# Real measure: 325 mm overall, 115 mm barrel, sight radius 0.26 m, 9x19.
BACK, FRONT, MUZZLE = -0.075, 0.122, 0.240
TUBE_END = 0.204
FRONT_SIGHT, REAR_SIGHT = 0.189, -0.047
MAG_Y, MAG_TOP, MAG_DEPTH, MAG_LONG, MAG_CURVE = 0.0675, 0.040, 0.0178, 0.215, 0.43
GRIP_Y, GRIP_HALF = 0.138, 0.0168

g = Gun("mp5k")

# ---------------------------------------------------------------- receiver, sights, lever, grip frame
receiver(g, BACK, FRONT, port=(0.032, 0.092), mark="MP5K")
end_cap(g, BACK)
# The plain cap where a stock would be: a raised rim, a flush centre and the catch pin under it.
rim = loft([section(BACK - 0.0128, -0.0030), section(BACK - 0.0098, -0.0012)])
cut(rim, loft([section(BACK - 0.0150, -0.0062), section(BACK - 0.0112, -0.0062)]))
g.add("body", "steel", bevel(rim, 0.0009, 2))
g.add("body", "steel_grey", screw((0, BACK - 0.0112, BORE), (0, -1, 0), 0.0050, 0.0012, "slot"), screw((0, BACK - 0.0112, BORE - 0.0170), (0, -1, 0), 0.0032, 0.0010, "plain"))
# Stiffening pressings along the flat flanks.
for s in (-1, 1):
    for z, a, b in ((0.0395, -0.050, 0.104), (0.0705, -0.062, -0.020)):
        rib = prism([(a, z - 0.0022), (b, z - 0.0022), (b + 0.004, z), (b, z + 0.0022), (a, z + 0.0022), (a - 0.004, z)], 0.0010, s * (HALF + 0.0001))
        g.add("body", "steel", bevel(rib, 0.0007, 2))
cocking_tube(g, FRONT - 0.002, TUBE_END, (0.130, 0.198))
handle_at = cocking_lever(g, 0.1915)
drum_sight(g, REAR_SIGHT)
hooded_sight(g, FRONT_SIGHT)
grip_frame(g, -0.0735, 0.048)
magazine_well(g, MAG_Y, MAG_DEPTH, half=0.0142)

# ---------------------------------------------------------------- barrel with its three lugs
g.add("body", "steel", lathe((0, FRONT - 0.004, BORE), (0, FRONT + 0.014, BORE), [(0, 0.0170), (0.012, 0.0170), (0.018, 0.0120)], 32))
g.add("body", "steel", lathe((0, FRONT, BORE), (0, MUZZLE, BORE), [(0, 0.0092), (0.096, 0.0092), (0.098, 0.0078), (0.104, 0.0078), (0.105, 0.0086), (0.117, 0.0086), (0.118, 0.0074), (0.118, 0.0047), (0.100, 0.0047)], 32))
for a in (90, 210, 330):
    lug = box((0, MUZZLE - 0.0165, BORE + 0.0092), (0.0050, 0.0065, 0.0032))
    g.add("body", "steel", turn(bevel(lug, 0.0007, 2), a - 90, "Y", (0, 0, BORE)))
g.add("body", "dark", rod((0, MUZZLE - 0.019, BORE), (0, MUZZLE - 0.016, BORE), 0.0048, n=20))


# ---------------------------------------------------------------- fore-end: housing, upright grip, hand stop
def fore(y, w, top, bottom, power=3.4):
    return oval((0, y, (top + bottom) / 2), w, (top - bottom) / 2, n=36, power=power)


TOP = 0.0780
house = loft([fore(FRONT - 0.001, 0.0196, TOP - 0.002, 0.0330), fore(FRONT + 0.006, 0.0222, TOP, 0.0300), fore(0.168, 0.0216, TOP, 0.0310),
              fore(0.182, 0.0196, TOP - 0.002, 0.0360), fore(0.187, 0.0170, TOP - 0.008, 0.0420)])
cut(house, rod((0, 0.08, TUBE_Z), (0, 0.24, TUBE_Z), TUBE_R + 0.0008, n=32), rod((0, 0.08, BORE), (0, 0.24, BORE), 0.0100, n=24),
    box((-0.020, 0.158, TUBE_Z + 0.002), (0.028, 0.072, 0.0115)),
    *[bevel(box((s * 0.0232, 0.152, z), (0.0055, 0.046, 0.0046)), 0.0020, 2) for s in (-1, 1) for z in (0.0450, 0.0585)])
g.add("body", "polymer", bevel(house, 0.0010, 2, 40))


def ring(z, w, d, y=GRIP_Y, power=2.5):
    return [(w * math.copysign(abs(math.cos(a)) ** (2 / power), math.cos(a)), y + d * math.copysign(abs(math.sin(a)) ** (2 / power), math.sin(a)), z)
            for a in (math.tau * i / 32 for i in range(32))]


handle = loft([ring(0.0330, 0.0188, 0.0220), ring(0.0230, 0.0172, 0.0192), ring(0.0120, 0.0156, 0.0172), ring(0.0020, 0.0168, 0.0188), ring(-0.0080, 0.0157, 0.0174), ring(-0.0180, 0.0168, 0.0188), ring(-0.0280, 0.0157, 0.0174),
               ring(-0.0385, 0.0167, 0.0187), ring(-0.0480, 0.0158, 0.0176), ring(-0.0570, 0.0168, 0.0188), ring(-0.0620, 0.0196, 0.0222), ring(-0.0690, 0.0194, 0.0220), ring(-0.0715, 0.0164, 0.0190)])
g.add("body", "polymer_ribs", bevel(handle, 0.0011, 2, 40))
# The hand stop: the lip that keeps the fingers off the muzzle.
stop = prism([(0.1630, 0.0330), (0.1850, 0.0385), (0.1885, 0.0300), (0.1860, 0.0060), (0.1815, 0.0030), (0.1770, 0.0075), (0.1755, 0.0250), (0.1640, 0.0290)], 0.0118)
g.add("body", "polymer", bevel(stop, 0.0022, 2))
for s in (-1, 1):
    g.add("body", "steel_grey", screw((s * 0.0214, 0.131, 0.0380), (s, 0, 0), 0.0050, 0.0016, "hex"))

# ---------------------------------------------------------------- curved 30-round magazine
body, plate = magazine(MAG_Y, MAG_TOP, MAG_LONG, depth=MAG_DEPTH - 0.0008, half=0.0118, curve=MAG_CURVE, ribs=((-0.52, -0.12), (0.20, 0.60)))
g.add("magazine", "steel", body)
g.add("magazine", "steel_grey", plate)
for s in (-1, 1):
    g.add("magazine", "steel_grey", bevel(box((s * 0.0092, MAG_Y - 0.002, MAG_TOP + 0.003), (0.0036, 0.022, 0.0062), (0, s * -24, 0)), 0.0008, 2))
cartridge(g, "magazine", (0.0012, MAG_Y - 0.0140, MAG_TOP + 0.0035), "9mm")
cartridge(g, "round", (0.0, 0.0, 0.0), "9mm")

load = magazine_end(MAG_Y, MAG_TOP, MAG_LONG, curve=MAG_CURVE, t=0.130)
for name, at in {"sight_rear": (0, REAR_SIGHT, SIGHT), "sight_front": (0, FRONT_SIGHT, SIGHT), "muzzle": (0, MUZZLE, BORE), "port": (0.020, 0.058, 0.068),
                 "handle": handle_at, "grip": (0, -0.052, -0.028), "guard": (0, GRIP_Y, -0.018), "load_point": (0, load[0], load[1]), "trigger_pivot": (0, 0.002, 0.016)}.items():
    g.point(name, at)
g.finish(1024, hold="FOREGRIP", feed="BOX", chamber="HANDLE_LEFT", handle_pull=(0, -0.062, 0), load_rock=16,
    bolt_travel=0.048, locks_open=False, eye_relief=0.280, peep=0.0049, grip_lean=18, guard_half=GRIP_HALF, flash=0.8, brass=1)
