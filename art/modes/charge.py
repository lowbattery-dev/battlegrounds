"""The bomb of Bomb mode: a canvas satchel with blocks of explosive, a firing box with display and keys,
batteries and wires. Made with the gun kit; 0.36 x 0.26 m, origin on the floor in the middle.

  GAME=<game folder> blender -b --factory-startup -t 2 -P art/modes/charge.py -- --size 1024 --view none
  godot --headless --path <game folder> --script res://match/modes/import_charge.gd -- <work folder>
Set WORK_AT to put the in-between files somewhere else than build/modes. The lamp and the figures on the
display are added in the game (match/modes/bomb_charge.gd).
"""
import os, sys, math
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.environ.get("REPO", os.path.abspath(os.path.join(HERE, "..", "..")))
sys.path.insert(0, os.path.join(ROOT, "art", "guns"))
import kit
kit.WORK = os.environ.get("WORK_AT", os.path.join(HERE, "..", "..", "build", "modes"))
kit.OUT = os.path.join(kit.GAME, "match", "modes")
# A working copy of the project has no downloads of its own: use the main folder's.
if not os.path.isdir(kit.SOURCES):
    kit.SOURCES = os.path.abspath(os.path.join(ROOT, "..", "..", "..", "downloads"))
from _pistol import *

S = SURFACES
S["canvas"] = dict(S["cloth"], base=(0.085, 0.092, 0.05), rough=(0.75, 0.95), wear=0.35, bump=0.8)
S["web"] = dict(S["cloth"], base=(0.16, 0.15, 0.09), rough=(0.7, 0.9), wear=0.4, bump=1.0)
S["tape"] = dict(S["cloth"], base=(0.035, 0.038, 0.035), rough=(0.45, 0.6), wear=0.2)
S["putty"] = dict(S["polymer_tan"], base=(0.27, 0.21, 0.12), rough=(0.55, 0.8), wear=0.25)
S["case"] = dict(S["paint_olive"], base=(0.07, 0.08, 0.045), rough=(0.4, 0.62), wear=0.8)
S["key"] = dict(S["polymer"], base=(0.16, 0.16, 0.15), rough=(0.45, 0.6), wear=0.7)
S["glass"] = dict(S["polymer"], base=(0.008, 0.014, 0.01), rough=(0.12, 0.2), wear=0.05, bump=0.0)
S["red"] = dict(S["red_paint"], base=(0.42, 0.02, 0.012))
S["yellow"] = dict(S["white_paint"], base=(0.75, 0.5, 0.03), wear=0.3)


def slab(centre, size, edge=0.004, steps=2):
    return bevel(box(centre, size), edge, steps)


def wire(surface, points, r=0.0028):
    g.add("body", surface, sweep(smooth_path(points, 6), round_section(r, 6), up=(1, 0, 0)))


def printed(words, at, height):
    """Stencilled letters lying flat on top, read from behind the case."""
    return text(words, at, height, (0, 0, 1), (1, 0, 0), 0.0005)


g = Gun("charge")
# ---------------------------------------------------------------- the satchel
g.add("body", "canvas", slab((0, 0, 0.046), (0.36, 0.26, 0.092), 0.022, 3))
g.add("body", "canvas", slab((0, 0, 0.088), (0.338, 0.238, 0.012), 0.005, 2))
# Stitched rim of the flap.
for y in (-0.122, 0.122):
    g.add("body", "web", slab((0, y, 0.082), (0.33, 0.012, 0.012), 0.004, 1))
# Two webbing straps over and round, with their buckles at the back.
for x in (-0.152, 0.152):
    g.add("body", "web", slab((x, 0, 0.0955), (0.03, 0.264, 0.006), 0.002, 1))
    for y in (-0.1325, 0.1325):
        g.add("body", "web", slab((x, y, 0.048), (0.03, 0.005, 0.098), 0.002, 1))
    g.add("body", "steel_grey", slab((x, -0.137, 0.062), (0.036, 0.008, 0.028), 0.002, 1))
    g.add("body", "steel", slab((x, -0.142, 0.062), (0.022, 0.004, 0.006), 0.001, 1))
# The carrying handle along the far edge.
g.add("body", "web", sweep(smooth_path([(-0.06, 0.128, 0.075), (-0.045, 0.165, 0.082), (0.045, 0.165, 0.082), (0.06, 0.128, 0.075)], 6), flat_section(0.022, 0.006), up=(0, 0, 1)))

# ---------------------------------------------------------------- three blocks of explosive, taped together
for i in range(3):
    x = -0.118 + i * 0.047
    g.add("body", "putty", slab((x, 0.002, 0.114), (0.043, 0.19, 0.038), 0.006, 2))
    g.add("body", "steel", lathe((x, 0.097, 0.115), (x, 0.109, 0.115), [(0, 0.0065), (0.012, 0.0055)], 10))
for y in (-0.055, 0.06):
    g.add("body", "tape", slab((-0.071, y, 0.115), (0.142, 0.028, 0.044), 0.006, 2))
g.add("body", "yellow", printed("DANGER  EXPLOSIVE", (-0.071, 0.002, 0.1337), 0.0105))

# ---------------------------------------------------------------- the firing box
g.add("body", "case", slab((0.082, -0.006, 0.118), (0.134, 0.206, 0.046), 0.008, 3))
g.add("body", "steel_grey", slab((0.082, 0.05, 0.1425), (0.112, 0.058, 0.006), 0.002, 1))
g.add("body", "glass", slab((0.082, 0.05, 0.1452), (0.096, 0.043, 0.0025), 0.001, 1))
for row in range(4):
    for col in range(3):
        g.add("body", "key", slab((0.052 + col * 0.027, -0.006 - row * 0.022, 0.1438), (0.02, 0.0155, 0.007), 0.0022, 1))
# Arming switch under its red guard, and the lamp's collar beside it.
g.add("body", "steel", slab((0.05, -0.093, 0.1425), (0.028, 0.02, 0.005), 0.0015, 1))
g.add("body", "bright", rod((0.05, -0.093, 0.143), (0.05, -0.099, 0.161), 0.0028, n=10))
for x in (0.0375, 0.0625):
    g.add("body", "red", slab((x, -0.094, 0.153), (0.004, 0.024, 0.024), 0.0015, 1))
g.add("body", "steel_grey", lathe((0.118, -0.092, 0.14), (0.118, -0.092, 0.149), [(0, 0.0145), (0.006, 0.0135), (0.009, 0.0105)], 20))
for x, y in ((0.027, 0.085), (0.137, 0.085), (0.027, -0.098), (0.137, -0.035)):
    g.add("body", "steel_grey", screw((x, y, 0.1412), (0, 0, 1), 0.0042, 0.0012, "slot"))
g.add("body", "white_paint", printed("ARM", (0.078, -0.093, 0.1416), 0.009))

# ---------------------------------------------------------------- two cells on the near side, and the wires
for x in (-0.055, 0.025):
    g.add("body", "bright", rod((x, -0.147, 0.045), (x + 0.012, -0.147, 0.045), 0.019, n=20))
    g.add("body", "case", rod((x + 0.012, -0.147, 0.045), (x + 0.072, -0.147, 0.045), 0.0202, n=20))
    g.add("body", "steel", rod((x + 0.072, -0.147, 0.045), (x + 0.079, -0.147, 0.045), 0.007, n=12))
g.add("body", "tape", slab((0.012, -0.149, 0.045), (0.022, 0.045, 0.047), 0.008, 2))
wire("red", [(-0.118, 0.108, 0.115), (-0.108, 0.135, 0.135), (-0.03, 0.128, 0.15), (0.04, 0.11, 0.135), (0.05, 0.094, 0.125)])
wire("dark", [(-0.071, 0.108, 0.115), (-0.04, 0.122, 0.106), (0.04, 0.12, 0.105), (0.075, 0.096, 0.115)])
wire("yellow", [(-0.024, 0.108, 0.115), (0.0, 0.118, 0.138), (0.07, 0.125, 0.14), (0.1, 0.095, 0.126)])
wire("red", [(-0.043, -0.147, 0.066), (-0.03, -0.135, 0.104), (0.0, -0.11, 0.115), (0.017, -0.08, 0.118)])
wire("dark", [(0.108, -0.147, 0.047), (0.135, -0.14, 0.08), (0.13, -0.115, 0.12), (0.12, -0.108, 0.12)])

for name, at in {"sight_rear": (0, -0.01, 0.2), "sight_front": (0, 0.03, 0.2), "muzzle": (0, 0.14, 0.05), "grip": (0, 0, 0)}.items():
    g.point(name, at)
g.finish(1024, hold="NONE", chamber="NONE", flash=0.0, grip_lean=0)
