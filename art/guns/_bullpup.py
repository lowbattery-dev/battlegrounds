"""Helpers shared by the bullpup rifles (famas, aug, enfield, g11)."""
from parts import *


def station(y, half, top, bottom, power=4.0, n=24):
    """One cross-cut of a moulded body: a rounded box from bottom to top."""
    return oval((0, y, (top + bottom) / 2), half, (top - bottom) / 2, n=n, power=power)


def hull(stations):
    """A body skinned over (y, half width, top z, bottom z[, power]) stations."""
    return loft([station(*s) for s in stations])


def side_profile(obj, points, half=0.1):
    """Keep only what lies inside a side outline of (y, z) points."""
    keep = prism(points, half)
    m = obj.modifiers.new("keep", "BOOLEAN")
    m.operation, m.object, m.solver = "INTERSECT", keep, "EXACT"
    from kit import _worked, _swap, bpy
    mesh = _worked(obj, (keep,))
    _swap(obj, mesh)
    bpy.data.objects.remove(keep)
    return obj


def line(path, x, wide=0.0008, deep=0.0008):
    """A cutter for a panel line on the side wall at x, along a path of (y, z)."""
    return sweep([(x, y, z) for y, z in path], [(-deep, -wide / 2), (deep, -wide / 2), (deep, wide / 2), (-deep, wide / 2)])


def loop(at, facing, wide=0.022, tall=0.012, wire=0.0016):
    """A sling loop: a flattened ring of wire standing out from a side wall (facing -1 or 1)."""
    x, y, z = at
    path = [(x, y - wide / 2, z), (x + facing * tall * 0.8, y - wide / 2 + 0.002, z), (x + facing * tall, y, z), (x + facing * tall * 0.8, y + wide / 2 - 0.002, z), (x, y + wide / 2, z)]
    return sweep(smooth_path(path, 5), round_section(wire), up=(0, 0, 1))

# The magazine of a bullpup sits behind the grip, so the butt ends up close to the eye. Carried forward and turned
# in a little, the whole gun shows at the hip and the magazine can be seen going in during a reload.
HIP = dict(hip_offset=(0.012, 0.100, -0.022), hip_turn=(3, 0, 6))
