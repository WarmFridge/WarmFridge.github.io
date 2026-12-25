#!/usr/bin/env python3
"""The two strips of plaster over the needle with wings: they lie on the back of the strapped hand (tools/strapped_hand.npy), over the swelling and over the wings, and bridge what is hollow.
Writes the points into episodes/eye_of_the_needle/tape.gd, in the frame of the hand."""
import numpy as np
from pathlib import Path
from scipy.ndimage import map_coordinates, gaussian_filter
HERE = Path(__file__).resolve().parent; H = np.load(HERE / 'strapped_hand.npy').astype(float)
skin = lambda x, z: float(map_coordinates(H, [[(z + .2) / .001], [(x + .09) / .001]], order=1)[0])
def egg(x, z): k = max(1 - (((x - .0042) / .0150) ** 2 + ((z + .0495) / .0185) ** 2) * .62, 0); return k * k * (.35 + .65 * k) * .0092      # the same as in core/hand.gdshaderinc
V = np.array([-.0142, .0138, -.0600]); PITCH = .03; Z = np.array([0, np.sin(PITCH), -np.cos(PITCH)]); TIP = V - Z * .016          # where the needle ends up
def wing(x, z):
    s = (z - TIP[2]) / Z[2]; l = abs(x - TIP[0]); y = TIP[1] + Z[1] * s
    if .0200 < s < .0400 and l < .0021: return y + .0021
    if .0385 < s < .110 and l < .0019: return y + .0019 * np.sqrt(max(1 - (l / .0019) ** 2, 0))
    if abs(s - .0310) < .0084 and l < .0160: return y + .0004 + .10 * l + .0011
    return -1
def hull(s, y):
    o = []
    for p in zip(s, y):
        while len(o) > 1 and (o[-1][1] - o[-2][1]) * (p[0] - o[-2][0]) <= (p[1] - o[-2][1]) * (o[-1][0] - o[-2][0]): o.pop()
        o.append(p)
    o = np.array(o); return np.interp(s, o[:, 0], o[:, 1])
out = []
for c, turn, a, b, w in (((-.0142, -.0758), .07, -.0235, .0285, .0066), ((-.0142, -.0905), -.16, -.0215, .0215, .0058)):
    s = np.linspace(a, b, 31); d = np.array([np.cos(turn), np.sin(turn)]); n = np.array([-d[1], d[0]]); strip = []
    for k in (-1, -.34, .34, 1):
        P = np.array(c) + s[:, None] * d + n * w * k; low = np.array([max(skin(*p) + egg(*p), wing(*p)) for p in P]); y = gaussian_filter(low + (hull(s, low) - low) * .80, .8); y = np.maximum(y, low) + .0005; strip.append(np.stack([P[:, 0], y, P[:, 1]], 1))
    out.append(np.stack(strip))
A = np.round(np.array(out).ravel() * 1e5).astype(int)
(HERE.parent / 'episodes/eye_of_the_needle/tape.gd').write_text('''## Two strips of plaster, 4 rows of 31 points each, in hundredths of a millimetre in the frame of the hand. Written by tools/build_tape.py.
const P: PackedInt32Array = [%s]
static func strips() -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in 2:
		for j in 4:
			for i in 31: var k := (s * 124 + j * 31 + i) * 3; st.set_uv(Vector2(i / 30.0, j / 3.0)); st.set_uv2(Vector2(s, 0)); st.add_vertex(Vector3(P[k], P[k + 1], P[k + 2]) * 1e-5)
		for j in 3:
			for i in 30: var a := s * 124 + j * 31 + i; for q in [a, a + 1, a + 31, a + 1, a + 32, a + 31]: st.add_index(q)
	st.generate_normals(); return st.commit()
''' % ', '.join(map(str, A))); print('tape.gd: %d points, over the wings at %.1f mm' % (len(A) // 3, out[0][1][:, 1].max() * 1000))
