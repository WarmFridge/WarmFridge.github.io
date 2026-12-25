#!/usr/bin/env python3
"""The stand with the consent form: art/menu_desk.glb and menu_desk_a/_n/_r.png. All in metres.

Nodes, each round its own origin:
  desk   the stand. The origin is on the floor under the middle of the top. The top leans towards you (+z)
  board  the clipboard. The origin is the middle of its face, +y towards the clip, +z out of the paper
  pen    the origin is the tip, and the pen goes up from there along +z"""
import numpy as np
from hard import *

LEAN, HIGH = .50, 1.03                                                               # how far the top leans, and how high its middle is. menu/consent.gd has the same numbers
def up(k, prof, *a): k.lathe(prof[::-1], *a)                                            # turned things, written from the bottom up
def desk():
    k = Kit()
    with k.node('desk'):
        # three feet, a turned post, and a collar where they meet
        up(k, [(.0, .205), (.020, .205), (.030, .212), (.034, .226), (.029, .240), (.023, .250), (.0215, .262), (.026, .272), (.030, .290), (.031, .330), (.027, .400), (.0225, .480), (.0195, .560), (.0190, .620), (.0215, .650), (.0275, .664), (.0290, .674), (.0275, .684), (.0205, .694), (.0190, .706), (.0215, .722), (.0245, .760), (.0250, .800), (.0225, .850), (.0225, .905)], 'oak', 24, 45)
        up(k, [(.0, .120), (.012, .122), (.020, .130), (.022, .142), (.018, .152), (.027, .160), (.031, .172), (.031, .205), (.0, .205)], 'oak', 24, 45)
        for i in range(3):
            with k.at(R('y', i * 2.0944 + .5236)):
                P = curve([V(0, .186, .024), V(0, .176, .070), V(0, .138, .128), V(0, .078, .176), V(0, .032, .222), V(0, .0165, .262), V(0, .0165, .288)], 3); w = np.interp(np.linspace(0, 1, len(P)), [0, .5, .85, 1], [.0125, .0115, .0125, .0140])
                k.tube(P, list(w), 'oak', 10, flat=.82); k.rod((0, .0, .282), (0, .008, .282), .0125, 'rubber', 12, .002)
        # what carries the top
        up(k, [(.0225, .900), (.032, .906), (.034, .915), (.034, .926), (.030, .932), (.0, .932)], 'oak', 20, 40)
        k.box((0, .945, -.004), (.052, .056, .110), 'oak', .006, 2)
        for x in (-.0265, .0265):
            for z in (-.030, .024): k.bolt((x, .940, z), (np.sign(x), 0, 0), .0052, 'iron')
        with k.at(T(0, HIGH, 0) @ R('x', LEAN)):                                       # local: x right, y out of the top, z down towards you
            for i in range(3): k.box((0, -.0095, -.1375 + .1375 * i), (.420, .019, .1365), 'oak', .0028, 0)
            for x in (-.150, .150): k.box((x, -.027, .0), (.034, .016, .350), 'oak', .003, 2)
            k.box((0, .0085, .2140), (.420, .040, .0150), 'oak', .0040, 0); k.box((0, .0050, .1985), (.420, .0085, .0060), 'oak', .0022, 0)          # the lip the board stands on
            for x in (-.17, .17): k.bolt((x, .0085, .2215), (0, 0, 1), .0046, 'brass')
            for x in (-.1985, .1985): k.box((x, .0035, -.004), (.0100, .0080, .4000), 'oak', .0028, 2)
    with k.node('board'):
        k.box((0, 0, -.0022), (.262, .372, .0044), 'board', .0014, 1)
        for s in (-1, 1): k.bolt((s * .034, .166, .0008), (0, 0, 1), .0042, 'clip')
        # the clip: a folded steel jaw on a rolled spring, with the two wire ears you press
        k.box((0, .1655, .0009), (.104, .030, .0014), 'clip', .0005)
        n = 13; P = [[V(x, .1640 + a, b) for x in np.linspace(-.050, .050, n)] for a, b in ((.0120, .0040), (.0095, .0090), (.0020, .0108), (-.0070, .0092), (-.0160, .0052), (-.0215, .0026), (-.0230, .0030), (-.0228, .0042))]
        k.grid(P, 'clip', 40); k.grid([[q - V(0, .0006, .0010) for q in r_] for r_ in P], 'clip', 40, flip=True)
        k.rod((-.052, .1735, .0060), (.052, .1735, .0060), .0046, 'clip', 14, .0008)
        for s in (-1, 1): k.tube(curve([V(s * .052, .1735, .0060), V(s * .056, .1800, .0062), V(s * .046, .1925, .0066), V(s * .030, .1960, .0068), V(s * .016, .1900, .0072), V(s * .014, .1790, .0080)], 3), .0014, 'clip', 7)
    with k.node("pen"):
        with k.at(R('x', np.pi / 2)):                                                 # +y along the pen
            up(k, [(.0002, .0), (.0006, .0010), (.0008, .0030), (.0012, .0034), (.0021, .0100), (.0034, .0190), (.0037, .0200)], 'brass', 18, 30)
            up(k, [(.0037, .0200), (.0043, .0206), (.0046, .0260), (.0047, .0400), (.0050, .0560), (.0052, .0640), (.0052, .0652)], 'ebony', 22, 40)
            up(k, [(.0052, .0652), (.0056, .0655), (.0057, .0664), (.0056, .0673), (.0052, .0676)], 'brass', 22, 30)
            up(k, [(.0052, .0676), (.0056, .0690), (.0058, .0800), (.0058, .1080), (.0055, .1220), (.0051, .1300), (.0051, .1305)], 'ebony', 22, 40)
            up(k, [(.0051, .1305), (.0055, .1308), (.0056, .1318), (.0054, .1326), (.0030, .1330), (.0029, .1400), (.0026, .1408), (.0, .1410)], 'brass', 18, 30)
            k.tube(curve([V(0, .1290, .0052), V(0, .1300, .0082), V(0, .1270, .0092), V(0, .1100, .0080), V(0, .0960, .0066), V(0, .0930, .0070)], 3), [.0014] * 16, 'brass', 6, flat=.5)
    with_ = dict(board=wood((.205, .118, .062), (.120, .066, .034), wear=.55, gloss=.60, fine=.2, crack=.0), clip=chrome(.75), ebony=flat((.020, .016, .017), .22, 0., .35), oak=wood((.200, .125, .070), (.070, .042, .024), wear=.55, crack=.6))
    k.bake('menu_desk', 1024, with_, 48, .008, .30)

if __name__ == '__main__': desk()
