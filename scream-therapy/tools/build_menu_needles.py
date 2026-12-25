#!/usr/bin/env python3
"""What comes over the sill of the sixth window: art/menu_needles.glb and its textures. Usage: python3 tools/build_menu_needles.py
  needle   an old steel syringe, the light version of the one in episodes/eye_of_the_needle/. It lies along z with the point towards -z; the origin is the tip.
  dish     the kidney dish they lay in, standing on y = 0
How they fall is worked out once, by tools/fall_menu_needles.gd."""
import numpy as np
from hard import *
from build_motel_props import steel, plated
tau = 2 * np.pi

def bean(r, y, n=36): return [V((r * (1 + .10 * np.cos(2 * a)) * np.cos(a)) * 1.55, y, r * np.sin(a) * (1 - .22 * np.sin(a)) + .020 * np.cos(a) ** 2) for a in np.arange(n) / n * tau]
def needles():
    k = Kit(); k.pivot = {'needle': V(0, 0, 0), 'dish': V(1, 0, 0)}
    with k.node('needle'), k.fine(1.5):
        k.rod((0, 0, .004), (0, 0, .062), .00075, 'bright', 6, .0001); k.tube([V(0, 0, 0), V(0, .0002, .0015), V(0, 0, .004)], [.00005, .00045, .00075], 'bright', 6)
        with k.at(R('x', np.pi / 2)): k.lathe([(.0008, .058), (.0018, .060), (.0022, .070), (.0037, .073), (.0037, .083), (.0030, .085)][::-1], 'hub', 9, 40)
        for z in (.085, .1515): k.rod((0, 0, z), (0, 0, z + .0045), .0078, 'bright', 14, .0008)
        for s in (-1, 1): k.box((s * .0067, 0, .120), (.0020, .0052, .062), 'bright', 0, 2)
        k.rod((0, 0, .0890), (0, 0, .1520), .0060, 'milk', 10, 0); k.box((0, 0, .1560), (.052, .010, .0030), 'bright', .0010, 0)
        for s in (-1, 1): k.tube([V(s * .026 + .0095 * np.cos(a), .0, .1560 + .0095 * np.sin(a)) for a in np.arange(12) / 12 * tau], .0019, 'bright', 5, closed=True, up=(0, 1, 0))
        k.rod((0, 0, .1560), (0, 0, .2060), .0020, 'bright', 7); k.tube([V(.0115 * np.cos(a), 0, .2160 + .0115 * np.sin(a)) for a in np.arange(14) / 14 * tau], .0022, 'bright', 5, closed=True, up=(0, 1, 0))
    with k.node('dish'), k.at(T(1, 0, 0)): k.loft([bean(.034, .0012), bean(.044, .0022), bean(.051, .012), bean(.057, .034), bean(.0615, .0362), bean(.0615, .0352), bean(.0560, .0320), bean(.0500, .011), bean(.043, .0006), bean(.034, .0)][::-1], 'steel', (True, True), 40)
    k.bake('menu_needles', 512, dict(bright=steel((.66, .66, .64), .10), steel=steel((.60, .60, .59), .22), hub=plated(.3), milk=flat((.60, .57, .40), .10, 0, .15)), 40, .003, .10, loose=('needle', 'dish'))
if __name__ == '__main__': needles()
