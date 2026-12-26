"""Shapes shared by the MPL, Spectre and Kiparis scripts."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from parts import *


def section(y, half, low, high, power=5.0, n=32, x=0.0):
    """A rounded-box cross-cut at y, for loft."""
    return oval((x, y, (low + high) / 2), half, (high - low) / 2, n=n, power=power)


def tube(path, r, n=12, steps=5):
    """A bent steel tube or wire through (x, y, z) points."""
    return sweep(smooth_path(path, steps), round_section(r, n), up=(1, 0, 0.001))


def disc(x, y, z, r, thick, way=1, n=24):
    """A shallow round boss standing out from a side wall (way -1 is the left)."""
    return bevel(lathe((x, y, z), (x + way * thick, y, z), [(0, r), (thick, r)], n), min(thick * 0.45, 0.0007), 2)


def marks(words, x, y, z, height=0.0042):
    """Painted or stamped letters on a side wall; x < 0 is the left side."""
    way = -1 if x < 0 else 1
    return text(words, (x, y, z), height, (way, 0, 0), (0, way, 0), 0.00006)
