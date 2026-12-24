#!/usr/bin/env python3
"""Rough sculpts for upcoming episodes. Nothing in the game loads these yet.
They still call the old write(); move them to bake() when their episode gets made."""
import sys
import numpy as np
from sculpt import *

# ---------------------------------------------------------------- the Lidless
# Faces +z, arms straight out, 2.27 m tall. It has no eyelids, which is why it uses its hands.
SH, EL, WR = (0.165, 1.785, -0.015), (0.62, 1.785, -0.02), (1.06, 1.785, -0.015)
FINGERS = [  # base, middle, tip, radius
    ((1.150, 1.787, 0.050), (1.262, 1.787, 0.066), (1.372, 1.780, 0.074), 0.0105),
    ((1.160, 1.789, 0.018), (1.288, 1.789, 0.024), (1.415, 1.781, 0.026), 0.0108),
    ((1.156, 1.788, -0.016), (1.276, 1.788, -0.022), (1.395, 1.780, -0.027), 0.0102),
    ((1.142, 1.785, -0.047), (1.238, 1.785, -0.062), (1.330, 1.778, -0.073), 0.0090),
    ((1.095, 1.776, 0.040), (1.165, 1.768, 0.098), (1.235, 1.762, 0.132), 0.0115),
]
def mx(a, s): return (a[0] * s, a[1], a[2])

def lidless_bones():
    b = []
    def add(n, p, a, c): b.append({'n': n, 'p': p, 'a': a, 'b': c}); return len(b) - 1
    hips = add('hips', -1, (0, 1.17, -0.01), (0, 1.28, -0.02))
    spine = add('spine', hips, (0, 1.28, -0.02), (0, 1.52, -0.035))
    chest = add('chest', spine, (0, 1.52, -0.035), (0, 1.80, -0.03))
    neck = add('neck', chest, (0, 1.80, -0.03), (0, 1.955, 0.0))
    head = add('head', neck, (0, 1.955, 0.0), (0, 2.18, 0.03))
    add('jaw', head, (0, 2.02, 0.03), (0, 1.965, 0.105))
    for s, k in ((1, 'L'), (-1, 'R')):
        th = add('thigh' + k, hips, (0.085 * s, 1.15, -0.01), (0.105 * s, 0.62, 0.015))
        sh = add('shin' + k, th, (0.105 * s, 0.62, 0.015), (0.108 * s, 0.09, -0.03))
        add('foot' + k, sh, (0.108 * s, 0.09, -0.03), (0.125 * s, 0.03, 0.19))
        ua = add('arm' + k, chest, mx(SH, s), mx(EL, s))
        fa = add('fore' + k, ua, mx(EL, s), mx(WR, s))
        ha = add('hand' + k, fa, mx(WR, s), mx((1.15, 1.787, 0.0), s))
        for i, (p0, p1, p2, _) in enumerate(FINGERS):
            f0 = add(f'f{i}a{k}', ha, mx(p0, s), mx(p1, s))
            add(f'f{i}b{k}', f0, mx(p1, s), mx(p2, s))
    return b

def head_sdf(p):
    q = p.copy(); q[..., 0] = np.abs(q[..., 0])
    # cranium: tall and narrow, swollen at the back
    d = ellipsoid(p, (0, 2.135, 0.012), (0.088, 0.128, 0.108))
    d = smin(d, ellipsoid(p, (0, 2.150, -0.045), (0.080, 0.100, 0.085)), 0.05)
    # face plate, muzzle and long chin
    d = smin(d, ellipsoid(p, (0, 2.045, 0.060), (0.058, 0.080, 0.062)), 0.045)
    d = smin(d, capsule(q, (0.047, 2.020, 0.035), (0.012, 1.962, 0.098), 0.017, 0.016), 0.03)
    # brow and cheekbones
    d = smin(d, capsule(q, (0.0, 2.158, 0.112), (0.070, 2.148, 0.080), 0.010, 0.012), 0.022)
    d = smin(d, capsule(q, (0.034, 2.050, 0.103), (0.080, 2.078, 0.050), 0.010, 0.009), 0.02)
    # sockets, wide and deep, no lids
    d = smax(d, -ellipsoid(q, (0.0425, 2.108, 0.118), (0.034, 0.036, 0.040)), 0.012)
    rim = np.abs(length((q - V(0.0425, 2.108, 0.100)) / V(1, 1.05, 1.6)) - 0.036) - 0.0035
    d = smin(d, rim, 0.010)
    # sunken cheeks and temples
    d = smax(d, -ellipsoid(q, (0.066, 2.022, 0.082), (0.017, 0.030, 0.024)), 0.022)
    d = smax(d, -ellipsoid(q, (0.100, 2.150, 0.055), (0.018, 0.034, 0.030)), 0.022)
    # two slits instead of a nose
    d = smin(d, capsule(p, (0, 2.110, 0.118), (0, 2.068, 0.127), 0.006, 0.009), 0.014)
    d = smax(d, -capsule(q, (0.0065, 2.068, 0.140), (0.011, 2.058, 0.136), 0.0035), 0.004)
    # mouth: torn too wide
    lip = np.abs(q[..., 1] - (2.012 + 7.0 * q[..., 0] ** 2)) - (0.0042 - 0.03 * q[..., 0])
    slit = smax(smax(lip, q[..., 0] - 0.058, 0.004), -(p[..., 2] - 0.045), 0.01)
    d = smax(d, -slit, 0.006)
    d = smax(d, -ellipsoid(p, (0, 2.004, 0.062), (0.040, 0.022, 0.050)), 0.006)
    # ears worn down to ridges
    d = smin(d, capsule(q, (0.088, 2.115, -0.005), (0.083, 2.065, 0.004), 0.007, 0.005), 0.012)
    wr = np.sin(p[..., 1] * 520 + 3 * noise(p * 30)) * 0.0007 * clamp((p[..., 1] - 2.15) / 0.02, 0, 1)
    return d + wr + (noise(p * 60) - 0.5) * 0.0016

def body_sdf(p):
    q = p.copy(); q[..., 0] = np.abs(q[..., 0])
    y = p[..., 1]
    # ribcage, pulled-in belly, pelvis
    d = ellipsoid(p, (0, 1.655, -0.020), (0.128, 0.185, 0.090))
    rib = np.sin((y + 0.35 * np.abs(p[..., 0]) - 0.25 * p[..., 2]) * 168)
    mask = clamp((y - 1.50) / 0.05, 0, 1) * clamp((1.76 - y) / 0.05, 0, 1) * clamp((q[..., 0] - 0.012) / 0.03, 0, 1)
    d = d - rib * 0.0042 * mask
    d = smin(d, capsule(p, (0, 1.24, -0.03), (0, 1.52, -0.045), 0.050, 0.058), 0.05)
    d = smin(d, ellipsoid(p, (0, 1.185, -0.018), (0.108, 0.075, 0.062)), 0.05)
    d = smin(d, capsule(q, (0.070, 1.235, 0.028), (0.108, 1.215, -0.012), 0.013), 0.025)
    # spine knobs, shoulder blades
    sp = np.abs(((y - 1.2) % 0.047) - 0.0235)
    zc = -0.104 + 0.35 * (y - 1.62) ** 2
    kn = length(np.stack([p[..., 0], sp * 1.1, p[..., 2] - zc], -1)) - 0.0125
    kn = np.where((y > 1.22) & (y < 1.86), kn, 1.0)
    d = smin(d, kn, 0.018)
    d = smin(d, capsule(q, (0.052, 1.60, -0.098), (0.118, 1.755, -0.075), 0.012, 0.016), 0.03)
    # shoulders, collarbones, neck with cords
    d = smin(d, capsule(q, (0.05, 1.795, -0.025), SH, 0.034, 0.040), 0.05)
    d = smin(d, capsule(q, (0.014, 1.792, 0.052), (0.150, 1.808, 0.006), 0.0085, 0.010), 0.014)
    d = smin(d, capsule(p, (0, 1.79, -0.03), (0, 1.99, -0.005), 0.040, 0.041), 0.035)
    d = smin(d, capsule(q, (0.014, 1.80, 0.040), (0.050, 2.02, 0.004), 0.008, 0.008), 0.014)
    # legs
    d = smin(d, capsule(q, (0.080, 1.16, -0.012), (0.105, 0.645, 0.012), 0.054, 0.031), 0.04)
    d = smin(d, ellipsoid(q, (0.106, 0.620, 0.024), (0.033, 0.042, 0.034)), 0.02)
    d = smin(d, capsule(q, (0.106, 0.600, 0.004), (0.108, 0.10, -0.030), 0.030, 0.017), 0.025)
    d = smin(d, ellipsoid(q, (0.106, 0.46, -0.024), (0.027, 0.10, 0.028)), 0.03)
    d = smin(d, capsule(q, (0.108, 0.075, -0.045), (0.116, 0.024, 0.120), 0.024, 0.016), 0.02)
    for i in range(5):
        x = 0.090 + 0.0135 * i
        d = smin(d, capsule(q, (x, 0.020, 0.115), (x + 0.004 * (i - 1), 0.012, 0.205 - 0.010 * i), 0.0085, 0.0065), 0.007)
    # arms: bone and cord
    d = smin(d, capsule(q, SH, EL, 0.034, 0.020), 0.03)
    d = smin(d, ellipsoid(q, (0.34, 1.777, -0.010), (0.11, 0.025, 0.026)), 0.02)
    d = smin(d, sphere(q, (0.622, 1.786, -0.030), 0.0245), 0.018)
    d = smin(d, capsule(q, EL, WR, 0.023, 0.0145), 0.02)
    d = smin(d, ellipsoid(q, (0.72, 1.783, -0.014), (0.09, 0.022, 0.025)), 0.02)
    d = smin(d, hand_sdf(q), 0.012)
    return d + (noise(p * 45) - 0.5) * 0.0025

def hand_sdf(q):
    d = ellipsoid(q, (1.115, 1.786, 0.0), (0.062, 0.0145, 0.052))
    d = smin(d, sphere(q, (1.056, 1.789, -0.022), 0.012), 0.012)
    for p0, p1, p2, r in FINGERS:
        d = smin(d, capsule(q, (1.075, 1.789, p0[2] * 0.55), p0, 0.0075, r * 1.08), 0.010)
        f = capsule(q, p0, p1, r, r * 0.86)
        f = smin(f, capsule(q, p1, p2, r * 0.86, r * 0.66), 0.003)
        for k in (p0, p1): f = smin(f, sphere(q, (k[0], k[1] + 0.002, k[2]), r * 1.22), 0.008)
        tip = V(*p2) + (V(*p2) - V(*p1)) * 0.14 + V(0, 0.001, 0)
        f = smin(f, capsule(q, p2, tip, r * 0.55, 0.0018), 0.004)     # nails
        d = smin(d, f, 0.006)
    return d + np.sin(q[..., 0] * 700) * 0.0004

def lidless():
    full = lambda p: smin(body_sdf(p), np.where(p[..., 1] > 1.86, head_sdf(p), 1.0), 0.018)
    parts = []
    for lo, hi, st, tgt in [
        ((-0.13, 1.935, -0.16), (0.13, 2.30, 0.19), 0.0034, 9000),
        ((-0.20, -0.02, -0.18), (0.20, 1.945, 0.24), 0.0062, 8200),
        ((0.19, 1.70, -0.08), (1.045, 1.85, 0.08), 0.0062, 1700),
        ((-1.045, 1.70, -0.08), (-0.19, 1.85, 0.08), 0.0062, 1700),
        ((1.035, 1.735, -0.10), (1.45, 1.82, 0.16), 0.0028, 4200),
        ((-1.45, 1.735, -0.10), (-1.035, 1.82, 0.16), 0.0028, 4200),
    ]:
        v, t = mesh_region(full, lo, hi, st, tgt)
        t, n = orient(full, v, t)
        ao = ambient(full, v, n)
        c = np.zeros((len(v), 4)); c[:, 0] = ao
        q = v.copy(); q[:, 0] = np.abs(q[:, 0])
        eye = clamp(1 - (length(q - V(0.0425, 2.108, 0.110)) - 0.030) / 0.030, 0, 1)      # bruised sockets
        mouth = clamp(1 - np.abs(q[:, 1] - 2.012 - 7 * q[:, 0] ** 2) / 0.022, 0, 1) * (v[:, 2] > 0.05) * (q[:, 0] < 0.07)
        ends = clamp((q[:, 0] - 1.12) / 0.26, 0, 1) + clamp((0.25 - q[:, 1]) / 0.25, 0, 1)
        c[:, 1] = np.maximum(eye, mouth); c[:, 2] = clamp(ends, 0, 1)
        parts.append((v, t, n, c))
    v, t, n, c = join(parts)
    bones = lidless_bones()
    idx, w = skin(v, bones, 0.028)
    names = [b['n'] for b in bones]
    # lower face follows the jaw; everything above the lip line follows the head
    hd, jw = names.index('head'), names.index('jaw')
    r = (v[:, 1] > 1.945) & (np.abs(v[:, 0]) < 0.12)
    lipy = 2.012 + 7 * v[:, 0] ** 2
    j = clamp((lipy - v[:, 1]) / 0.006 + 0.5, 0, 1) * clamp((v[:, 2] - 0.012) / 0.035, 0, 1)
    j *= clamp((v[:, 1] - 1.945) / 0.012 , 0, 1)
    idx[r] = [hd, jw, names.index('neck'), 0]
    nk = clamp((1.985 - v[:, 1]) / 0.05, 0, 1) * clamp((0.05 - v[:, 2]) / 0.03, 0, 1)
    w[r] = np.stack([(1 - j) * (1 - nk), j * (1 - nk), nk, 0 * j], -1)[r]
    write('lidless', v, t, n, c, bones, idx, w)

# ---------------------------------------------------------------- the mother spider (body only, legs are built in code)
def mother_sdf(p):
    q = p.copy(); q[..., 0] = np.abs(q[..., 0])
    fz = (fbm(p * 26, 2) - 0.4) * 0.030
    d = ellipsoid(p, (0, 0.02, 0.10), (0.27, 0.17, 0.33))
    d = smin(d, ellipsoid(p, (0, 0.10, 0.30), (0.17, 0.13, 0.17)), 0.10)
    ab = ellipsoid(p, (0, 0.20, -0.72), (0.46, 0.42, 0.60)) + np.sin(p[..., 2] * 22) * 0.010
    d = smin(d, ab, 0.06)
    d = smin(d, capsule(p, (0, 0.05, -0.12), (0, 0.08, -0.30), 0.08), 0.05)
    # jaws
    d = smin(d, capsule(q, (0.075, 0.04, 0.42), (0.090, -0.17, 0.53), 0.078, 0.060), 0.03)
    # leg sockets
    for i, z in enumerate((0.27, 0.13, -0.01, -0.14)):
        d = smin(d, sphere(q, (0.235 - 0.012 * abs(i - 1.5), -0.02, z), 0.062), 0.04)
    d = smin(d, capsule(q, (0.10, -0.03, 0.42), (0.20, -0.06, 0.66), 0.034, 0.022), 0.03)
    d = smin(d, capsule(q, (0.20, -0.06, 0.66), (0.17, -0.22, 0.80), 0.024, 0.026), 0.02)
    for c, r in MOTHER_EYES: d = smax(d, -sphere(q, c, r * 1.02), 0.012)
    return d - fz * 0.7
MOTHER_EYES = [((0.052, 0.155, 0.448), 0.046), ((0.128, 0.170, 0.398), 0.030), ((0.060, 0.232, 0.385), 0.026), ((0.140, 0.215, 0.320), 0.022)]

def mother():
    v, t = mesh_region(mother_sdf, (-0.56, -0.36, -1.42), (0.56, 0.72, 0.92), 0.0135, 15000)
    t, n = orient(mother_sdf, v, t)
    c = np.zeros((len(v), 4)); c[:, 0] = ambient(mother_sdf, v, n, 4)
    c[:, 1] = clamp((fbm(v * V(9, 9, 5), 3) - 0.42) * 4, 0, 1) * (v[:, 2] < -0.2)
    c[:, 2] = clamp((v[:, 2] - 0.42) / 0.12, 0, 1)
    write('mother', v, t, n, c, extra={'eyes': [[list(a), r] for a, r in MOTHER_EYES]})

# ---------------------------------------------------------------- the angler (upper and lower jaw are separate meshes)
def angler_top_sdf(p):
    q = p.copy(); q[..., 0] = np.abs(q[..., 0])
    d = ellipsoid(p, (0, 0.55, -0.55), (1.05, 1.02, 1.75))
    d = smin(d, ellipsoid(p, (0, 0.62, 0.35), (0.92, 0.55, 0.95)), 0.35)
    d = smin(d, capsule(q, (0.30, 1.10, 0.62), (0.62, 0.86, 0.72), 0.12, 0.15), 0.16)
    d = smin(d, capsule(p, (0, 1.35, 0.30), (0, 1.62, -0.6), 0.10, 0.16), 0.18)
    cav = ellipsoid(p, (0, 0.02, 0.45), (0.80, 0.48, 1.45))
    d = smax(d, -cav, 0.07)
    d = smax(d, -(p[..., 1] - 0.16 + 0.10 * p[..., 2]) * 0.9, 0.05)
    d = smax(d, -sphere(q, (0.60, 0.80, 0.86), 0.150), 0.05)
    lump = (fbm(p * 3.1, 3) - 0.45) * 0.20 + (fbm(p * 11, 2) - 0.4) * 0.05
    return d - lump
def angler_low_sdf(p):
    d = ellipsoid(p, (0, -0.22, 0.10), (0.96, 0.46, 1.36))
    cav = ellipsoid(p, (0, 0.10, 0.22), (0.82, 0.50, 1.30))
    d = smax(d, -cav, 0.06)
    d = smax(d, (p[..., 1] - 0.05 - 0.10 * p[..., 2]) * 0.9, 0.04)
    tongue = ellipsoid(p, (0, -0.40, 0.10), (0.36, 0.13, 0.85)) + np.abs(p[..., 0]) * 0.03
    d = smin(d, tongue, 0.08)
    lump = (fbm(p * 3.3 + 5, 3) - 0.45) * 0.14 + (fbm(p * 11, 2) - 0.4) * 0.04
    return d - lump
def angler():
    for name, f, lo, hi, tgt in (('angler_top', angler_top_sdf, (-1.35, -0.35, -2.7), (1.35, 2.1, 1.75), 11000),
                                 ('angler_low', angler_low_sdf, (-1.25, -0.95, -1.6), (1.25, 0.6, 1.8), 6500)):
        v, t = mesh_region(f, lo, hi, 0.032, tgt)
        t, n = orient(f, v, t)
        c = np.zeros((len(v), 4)); c[:, 0] = ambient(f, v, n, 9)
        inside = ellipsoid(v, (0, 0.05, 0.35), (0.86, 0.58, 1.45))
        c[:, 1] = clamp(-inside * 14 + 0.6, 0, 1)
        c[:, 2] = clamp((fbm(v * 5, 2) - 0.35) * 3, 0, 1)
        write(name, v, t, n, c)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['lidless', 'mother', 'angler']: globals()[k]()
