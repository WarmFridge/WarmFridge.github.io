#!/usr/bin/env python3
"""Marks the wrists on art/gown.glb, so that the same hands can also be bare (core/gown.gdshader, gloves = 0).

What is a glove pulled up over the sleeve has to become a wrist that goes into the sleeve. In the vertex colour: red is how much of a point is wrist
(no creases of rubber there), green how far it goes in along its normal, in units of 18 mm."""
import os, sys
import numpy as np
sys.dont_write_bytecode = True
from build_farmer_lap import read, write, get, step
GLB = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'art', 'gown.glb')

j, b = read(GLB); q = j['meshes'][0]['primitives'][0]; at = q['attributes']; V = get(j, b, at['POSITION']).astype(float); a = np.abs(V[:, 0]); arm = (a > .625) & (V[:, 1] > 1.36) & (V[:, 1] < 1.52)
C = np.zeros((len(V), 4), np.uint8); C[:, 3] = 255; mid = np.array([1.4447, -.0156]); r = V[:, 1:] - mid; l = np.linalg.norm(r, axis=1); u = r / np.maximum(l, 1e-6)[:, None]
hy = np.interp(a, [.63, .650, .668, .70, .74], [.0130, .0165, .0208, .0218, .0228]); hz = np.interp(a, [.63, .650, .668, .70, .74], [.0165, .0205, .0258, .0276, .0330]); want = 1 / np.sqrt((u[:, 0] / hy) ** 2 + (u[:, 1] / hz) ** 2)
into = np.clip(l - want, 0, .018) * step(.735, .700, a) * arm; C[:, 1] = np.round(into / .018 * 255); C[:, 0] = np.round(step(.745, .705, a) * arm * 255)
print('points', int((C[:, 0] > 0).sum()), 'in by mm: mean', (into[C[:, 0] > 200] * 1000).mean().round(2), 'most', (into.max() * 1000).round(2))
if 'COLOR_0' in at:
    acc = j['accessors'][at['COLOR_0']]; o = j['bufferViews'][acc['bufferView']]['byteOffset']; b[o:o + C.nbytes] = C.tobytes()
else:
    while len(b) % 4: b += b'\0'
    j['bufferViews'].append({'buffer': 0, 'byteOffset': len(b), 'byteLength': C.nbytes}); b += C.tobytes(); j['accessors'].append({'bufferView': len(j['bufferViews']) - 1, 'componentType': 5121, 'normalized': True, 'count': len(C), 'type': 'VEC4'}); at['COLOR_0'] = len(j['accessors']) - 1
write(GLB, j, b)
