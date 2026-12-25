#!/usr/bin/env python3
"""Makes packed textures easier to zip. The headset reads them exactly as before: same format, same size in memory. Only the choices are different: where a block of four by four dots
could just as well be the one that came a moment ago, or could have its shades or its colours from there, it does, because what has been there before costs next to nothing in a zip.
How far a block may stray depends on how busy it is, so smooth skin and flat walls stay as they were.
Knows ASTC 4x4 and ETC2 with two channels (normal maps). Used by tools/pack_app.py; needs numba."""
import numpy as np, numba as nb
from numba import njit

# ---------------------------------------------------------------- normal maps: every channel is eight bytes, a level, a spread, a table, and three bits for every dot
EAC = np.array([[-3, -6, -9, -15, 2, 5, 8, 14], [-3, -7, -10, -13, 2, 6, 9, 12], [-2, -5, -8, -13, 1, 4, 7, 12], [-2, -4, -6, -13, 1, 3, 5, 12], [-3, -6, -8, -12, 2, 5, 7, 11], [-3, -7, -9, -11, 2, 6, 8, 10], [-4, -7, -8, -11, 3, 6, 7, 10], [-3, -5, -8, -11, 2, 4, 7, 10],
                [-2, -6, -8, -10, 1, 5, 7, 9], [-2, -5, -8, -10, 1, 4, 7, 9], [-2, -4, -8, -10, 1, 3, 7, 9], [-2, -5, -7, -10, 1, 4, 6, 9], [-3, -4, -7, -10, 2, 3, 6, 9], [-1, -2, -3, -10, 0, 1, 2, 9], [-4, -6, -8, -9, 3, 5, 7, 8], [-3, -5, -7, -9, 2, 4, 6, 8]], np.float32)

@njit(cache=True)
def _eac_read(b, q):
    """The sixteen steps of a block before they are spread out."""
    v = np.uint64(0)
    for i in range(2, 8): v = (v << np.uint64(8)) | np.uint64(b[i])
    t = b[1] & 15
    for i in range(16): q[i] = EAC[t, int((v >> np.uint64(45 - 3 * i)) & np.uint64(7))]

@njit(cache=True, fastmath=True)
def eac(data, lam, window):
    n = data.size // 8; out = data.copy(); Q = np.zeros((window, 16), np.float32); V = np.zeros((window, 16), np.float32); M = np.zeros(window, np.float32); W = np.zeros(window, np.float32); B = np.zeros((window, 8), np.uint8)
    q = np.zeros(16, np.float32); o = np.zeros(16, np.float32); err = 0.; last = -1; changed = 0
    for k in range(n):
        b = data[k * 8:k * 8 + 8]; _eac_read(b, q); m = b[1] >> 4; step = np.float32(m * 8 if m else 1); base = np.float32(b[0] * 8 + 4)
        for i in range(16): o[i] = min(max(base + q[i] * step, 0.), 2047.) * .125
        mean = np.float32(0)
        for i in range(16): mean += o[i]
        mean /= 16; busy = np.float32(0)
        for i in range(16): o[i] -= mean; busy += o[i] * o[i]
        l = lam * (.12 + min(busy / 16. / 60., 1.0)); best = l * 7.; how = 0; who = -1; have = min(k, window)
        for c in range(have):
            d = np.float32(0); s = np.float32(0); Vc = V[c]; Qc = Q[c]
            for i in range(16): e = Vc[i] - o[i]; d += e * e; s += o[i] * Qc[i]
            d -= 2 * mean * 0; dm = M[c] - mean; j = d + 16 * dm * dm + l * (1.2 if c == (last + 1) % window and last >= 0 else 2.9)
            if j < best: best = j; how = 1; who = c
            if W[c] > .5:
                g = np.float32(np.round(s / W[c])); g = min(max(g, 1.), 15.); j2 = busy - 2 * g * s + g * g * W[c] + 16 * .08 + l * 4.9
                if j2 < best: best = j2; how = 2; who = c
        at = k * 8
        if how == 1: out[at:at + 8] = B[who]; last = who; changed += 1
        elif how == 2:
            t = B[who, 1] & 15; s = np.float32(0); mq = np.float32(0); v = np.uint64(0)
            for i in range(2, 8): v = (v << np.uint64(8)) | np.uint64(B[who, i])
            for i in range(16): q[i] = EAC[t, int((v >> np.uint64(45 - 3 * i)) & np.uint64(7))]; mq += q[i]
            mq /= 16
            for i in range(16): s += o[i] * (q[i] - mq)
            w = np.float32(0)
            for i in range(16): w += (q[i] - mq) ** 2
            g = int(min(max(np.round(s / w), 1), 15)); bs = int(min(max(np.round((mean * 8 - g * 8 * mq - 4) / 8), 0), 255)); out[at] = bs; out[at + 1] = (g << 4) | t; out[at + 2:at + 8] = B[who, 2:8]; last = -1; changed += 1
        else: last = -1
        w = k % window; B[w] = out[at:at + 8]; _eac_read(B[w], q); m = B[w, 1] >> 4; step = np.float32(m * 8 if m else 1); base = np.float32(B[w, 0] * 8 + 4); mq = np.float32(0); mv = np.float32(0)
        for i in range(16): V[w, i] = min(max(base + q[i] * step, 0.), 2047.) * .125; mv += V[w, i]; mq += q[i]
        mv /= 16; mq /= 16; M[w] = mv; W[w] = 0
        for i in range(16):
            err += (V[w, i] - mean - o[i]) ** 2; V[w, i] -= mv; Q[w, i] = q[i] - mq; W[w] += Q[w, i] ** 2
    return out, err / (n * 16), changed / n

# ---------------------------------------------------------------- colours: ASTC. A block says how it is laid out, then its colours from the front, and its shades from the back
_KIND = [(256, 8, 0, 0), (192, 6, 1, 0), (160, 5, 0, 1), (128, 7, 0, 0), (96, 5, 1, 0), (80, 4, 0, 1), (64, 6, 0, 0), (48, 4, 1, 0), (40, 3, 0, 1), (32, 5, 0, 0), (24, 3, 1, 0), (20, 2, 0, 1), (16, 4, 0, 0), (12, 2, 1, 0), (10, 1, 0, 1), (8, 3, 0, 0), (6, 1, 1, 0)]
_WKIND = [(2, 1, 0, 0), (3, 0, 1, 0), (4, 2, 0, 0), (5, 0, 0, 1), (6, 1, 1, 0), (8, 3, 0, 0), (10, 1, 0, 1), (12, 2, 1, 0), (16, 4, 0, 0), (20, 2, 0, 1), (24, 3, 1, 0), (32, 5, 0, 0)]
def _colour_table():
    T = np.zeros((len(_KIND), 256), np.int32); C = {(1, 1): 204, (1, 5): 113, (2, 1): 93, (2, 5): 54, (3, 1): 44, (3, 5): 26, (4, 1): 22, (4, 5): 13, (5, 1): 11, (5, 5): 6, (6, 1): 5}
    P = {(1, 1): '000000000', (1, 5): '000000000', (2, 1): 'b000b0bb0', (2, 5): 'b0000bb00', (3, 1): 'cb000cbcb', (3, 5): 'cb0000cbc', (4, 1): 'dcb000dcb', (4, 5): 'dcb0000dc', (5, 1): 'edcb000ed', (5, 5): 'edcb0000e', (6, 1): 'fedcb000f'}
    for k, (lv, bits, tr, qu) in enumerate(_KIND):
        for v in range(lv):
            m = v & ((1 << bits) - 1)
            if not tr and not qu:
                x = 0; have = 0
                while have < 8: x = (x << bits) | m; have += bits
                T[k, v] = x >> (have - 8); continue
            key = (bits, 1 if tr else 5); D = v >> bits; bit = lambda c: 0 if c == '0' else (m >> (ord(c) - 97)) & 1; B = int(''.join(str(bit(c)) for c in P[key]), 2); A = 511 if m & 1 else 0; t = (D * C[key] + B) ^ A; T[k, v] = (A & 0x80) | (t >> 2)
    return T
def _weight_table():
    T = np.zeros((len(_WKIND), 32), np.int32); C = {(1, 1): 50, (1, 5): 28, (2, 1): 23, (2, 5): 13, (3, 1): 11}; P = {(1, 1): '0000000', (1, 5): '0000000', (2, 1): 'b000b0b', (2, 5): 'b0000b0', (3, 1): 'cb000cb'}
    for k, (lv, bits, tr, qu) in enumerate(_WKIND):
        for v in range(lv):
            m = v & ((1 << bits) - 1)
            if bits == 0: x = [0, 32, 63][v] if tr else [0, 16, 32, 47, 63][v]
            elif not tr and not qu:
                x = 0; have = 0
                while have < 6: x = (x << bits) | m; have += bits
                x >>= have - 6
            else: key = (bits, 1 if tr else 5); D = v >> bits; B = int(''.join('0' if c == '0' else str((m >> (ord(c) - 97)) & 1) for c in P[key]), 2); A = 127 if m & 1 else 0; t = (D * C[key] + B) ^ A; x = (A & 0x20) | (t >> 2)
            T[k, v] = x + 1 if x > 32 else x
    return T
CK, WK = np.array(_KIND, np.int32), np.array(_WKIND, np.int32); CT, WT = _colour_table(), _weight_table()
RANGE = np.array([[-1, -1, 0, 1, 2, 3, 4, 5], [-1, -1, 6, 7, 8, 9, 10, 11]], np.int32)

@njit(cache=True)
def _bits(b, at, n):
    v = 0
    for i in range(n): p = at + i; v |= ((b[p >> 3] >> (p & 7)) & 1) << i
    return v
@njit(cache=True)
def _long(n, bits, tr, qu): return n * bits + ((8 * n + 4) // 5 if tr else 0) + ((7 * n + 2) // 3 if qu else 0)
@njit(cache=True)
def _series(b, at, n, bits, tr, qu, out):
    """n whole numbers, packed as bits, or as threes or fives with bits."""
    i = 0; m = np.zeros(5, np.int64)
    if tr:
        end = at + _long(n, bits, 1, 0); W = (2, 2, 1, 2, 1)
        while i < n:
            T = 0; sh = 0
            for k in range(5):
                m[k] = 0
                if at < end: m[k] = _bits(b, at, bits) if i + k < n else 0
                if i + k < n: at += bits
                w = min(W[k], max(end - at, 0)); T |= _bits(b, at, w) << sh; at += w; sh += W[k]
            if ((T >> 2) & 7) == 7: C = ((T >> 5) << 2) | (T & 3); t4 = 2; t3 = 2
            else:
                C = T & 31
                if ((T >> 5) & 3) == 3: t4 = 2; t3 = T >> 7
                else: t4 = T >> 7; t3 = (T >> 5) & 3
            if (C & 3) == 3: t2 = 2; t1 = (C >> 4) & 1; c3 = (C >> 3) & 1; t0 = (c3 << 1) | (((C >> 2) & 1) & (1 - c3))
            elif ((C >> 2) & 3) == 3: t2 = 2; t1 = 2; t0 = C & 3
            else: t2 = (C >> 4) & 1; t1 = (C >> 2) & 3; c1 = (C >> 1) & 1; t0 = (c1 << 1) | ((C & 1) & (1 - c1))
            for k, t in enumerate((t0, t1, t2, t3, t4)):
                if i + k < n: out[i + k] = (t << bits) | m[k]
            i += 5
    elif qu:
        end = at + _long(n, bits, 0, 1); W3 = (3, 2, 2)
        while i < n:
            Q = 0; sh = 0
            for k in range(3):
                m[k] = 0
                if at < end: m[k] = _bits(b, at, bits) if i + k < n else 0
                if i + k < n: at += bits
                w = min(W3[k], max(end - at, 0)); Q |= _bits(b, at, w) << sh; at += w; sh += W3[k]
            if ((Q >> 1) & 3) == 3 and ((Q >> 5) & 3) == 0: q0 = Q & 1; n0 = 1 - q0; q2 = (q0 << 2) | ((((Q >> 4) & 1) & n0) << 1) | (((Q >> 3) & 1) & n0); a0 = 4; a1 = 4
            else:
                if ((Q >> 1) & 3) == 3: q2 = 4; C = (((Q >> 3) & 3) << 3) | ((3 - ((Q >> 5) & 3)) << 1) | (Q & 1)
                else: q2 = (Q >> 5) & 3; C = Q & 31
                if (C & 7) == 5: a1 = 4; a0 = (C >> 3) & 3
                else: a1 = (C >> 3) & 3; a0 = C & 7
            for k, t in enumerate((a0, a1, q2)):
                if i + k < n: out[i + k] = (t << bits) | m[k]
            i += 3
    else:
        for k in range(n): out[k] = _bits(b, at, bits); at += bits

@njit(cache=True)
def _part(seed, x, y, count):
    x <<= 1; y <<= 1; seed += (count - 1) * 1024; M = 0xFFFFFFFF; p = seed; p ^= p >> 15; p = (p - (p << 17)) & M; p = (p + (p << 7)) & M; p = (p + (p << 4)) & M; p ^= p >> 5; p = (p + (p << 16)) & M; p ^= p >> 7; p ^= p >> 3; p = (p ^ (p << 6)) & M; p ^= p >> 17; r = p
    s = (r & 15, (r >> 4) & 15, (r >> 8) & 15, (r >> 12) & 15, (r >> 16) & 15, (r >> 20) & 15, (r >> 24) & 15, (r >> 28) & 15)
    if seed & 1: a1 = 4 if seed & 2 else 5; a2 = 6 if count == 3 else 5
    else: a1 = 6 if count == 3 else 5; a2 = 4 if seed & 2 else 5
    a = ((s[0] * s[0] >> a1) * x + (s[1] * s[1] >> a2) * y + (r >> 14)) & 63; b = ((s[2] * s[2] >> a1) * x + (s[3] * s[3] >> a2) * y + (r >> 10)) & 63
    c = ((s[4] * s[4] >> a1) * x + (s[5] * s[5] >> a2) * y + (r >> 6)) & 63 if count > 2 else 0; d = ((s[6] * s[6] >> a1) * x + (s[7] * s[7] >> a2) * y + (r >> 2)) & 63 if count > 3 else 0
    return 0 if a >= b and a >= c and a >= d else 1 if b >= c and b >= d else 2 if c >= d else 3

@njit(cache=True)
def _ends(cem, v, k, lo, hi):
    """The two colours at the ends of a line."""
    lo[3] = 255; hi[3] = 255
    if cem == 0: lo[:3] = v[k]; hi[:3] = v[k + 1]
    elif cem == 1: l0 = (v[k] >> 2) | (v[k + 1] & 0xC0); lo[:3] = l0; hi[:3] = min(l0 + (v[k + 1] & 63), 255)
    elif cem == 4: lo[:3] = v[k]; hi[:3] = v[k + 1]; lo[3] = v[k + 2]; hi[3] = v[k + 3]
    elif cem == 6 or cem == 10:
        for i in range(3): lo[i] = v[k + i] * v[k + 3] >> 8; hi[i] = v[k + i]
        if cem == 10: lo[3] = v[k + 4]; hi[3] = v[k + 5]
    elif cem == 8 or cem == 12:
        s0 = v[k] + v[k + 2] + v[k + 4]; s1 = v[k + 1] + v[k + 3] + v[k + 5]
        if s1 >= s0:
            for i in range(3): lo[i] = v[k + 2 * i]; hi[i] = v[k + 2 * i + 1]
            if cem == 12: lo[3] = v[k + 6]; hi[3] = v[k + 7]
        else:
            lo[0] = (v[k + 1] + v[k + 5]) >> 1; lo[1] = (v[k + 3] + v[k + 5]) >> 1; lo[2] = v[k + 5]; hi[0] = (v[k] + v[k + 4]) >> 1; hi[1] = (v[k + 2] + v[k + 4]) >> 1; hi[2] = v[k + 4]
            if cem == 12: lo[3] = v[k + 7]; hi[3] = v[k + 6]
    elif cem == 9 or cem == 13 or cem == 5:
        w = np.zeros(8, np.int64); n = 8 if cem == 13 else 6 if cem == 9 else 4
        for i in range(0, n, 2):
            a = v[k + i + 1]; b = v[k + i]; b = (b >> 1) | (a & 0x80); a = (a >> 1) & 63
            if a & 32: a -= 64
            w[i] = b; w[i + 1] = a
        cl = lambda x: min(max(x, 0), 255)
        if cem == 5: lo[:3] = w[0]; hi[:3] = cl(w[0] + w[1]); lo[3] = w[2]; hi[3] = cl(w[2] + w[3])
        elif w[1] + w[3] + w[5] >= 0:
            for i in range(3): lo[i] = w[2 * i]; hi[i] = cl(w[2 * i] + w[2 * i + 1])
            if cem == 13: lo[3] = w[6]; hi[3] = cl(w[6] + w[7])
        else:
            r, g, b = w[0] + w[1], w[2] + w[3], w[4] + w[5]; lo[0] = cl((r + b) >> 1); lo[1] = cl((g + b) >> 1); lo[2] = cl(b); hi[0] = (w[0] + w[4]) >> 1; hi[1] = (w[2] + w[4]) >> 1; hi[2] = w[4]
            if cem == 13: lo[3] = cl(w[6] + w[7]); hi[3] = w[6]
    else: return False
    return True

@njit(cache=True)
def _parse(b, lo, hi, part, wt):
    """What is in a block. lo and hi four colours by four numbers, part and wt one for each dot. Gives how many bits the shades take, or 0 for one that is left alone."""
    mode = _bits(b, 0, 11)
    if (mode & 0x1FF) == 0x1FC: return 0
    H = (mode >> 9) & 1; D = (mode >> 10) & 1; a = (mode >> 5) & 3
    if mode & 3:
        r = ((mode >> 4) & 1) | ((mode & 3) << 1); bb = (mode >> 7) & 3; k = (mode >> 2) & 3
        if k == 0: w = bb + 4; h = a + 2
        elif k == 1: w = bb + 8; h = a + 2
        elif k == 2: w = a + 2; h = bb + 8
        elif mode & 0x100: w = (bb & 1) + 2; h = a + 2
        else: w = a + 2; h = (bb & 1) + 6
    else: return 0                                            # wider than four, which a block of four by four never is
    ri = RANGE[H, r]
    if ri < 0 or w > 4 or h > 4 or D: return 0
    lv, bits, tr, qu = WK[ri]; nw = w * h; wb = _long(nw, bits, tr, qu)
    rb = np.zeros(16, np.uint8)
    for i in range(128):
        if (b[(127 - i) >> 3] >> ((127 - i) & 7)) & 1: rb[i >> 3] |= 1 << (i & 7)
    raw = np.zeros(20, np.int64); _series(rb, 0, nw, bits, tr, qu, raw); g = np.zeros((5, 5), np.int64)
    for i in range(nw): g[i // w, i % w] = WT[ri, raw[i]]
    Dx = (1024 + 2) // 3
    for t in range(4):
        for s in range(4):
            gs = (Dx * s * (w - 1) + 32) >> 6; gt = (Dx * t * (h - 1) + 32) >> 6; js = gs >> 4; fs = gs & 15; jt = gt >> 4; ft = gt & 15; w11 = (fs * ft + 8) >> 4; w10 = ft - w11; w01 = fs - w11; w00 = 16 - fs - ft + w11
            wt[t * 4 + s] = (g[jt, js] * w00 + g[jt, js + 1] * w01 + g[jt + 1, js] * w10 + g[jt + 1, js + 1] * w11 + 8) >> 4
    parts = _bits(b, 11, 2) + 1; cems = np.zeros(4, np.int64)
    if parts == 1: cems[0] = _bits(b, 13, 4); start = 17; part[:] = 0; room = 128 - wb - 17
    else:
        seed = _bits(b, 13, 10); c = _bits(b, 23, 6)
        if c & 3: return 0
        cems[:] = c >> 2; start = 29; room = 128 - wb - 29
        for i in range(16): part[i] = _part(seed, i & 3, i >> 2, parts)
    n = 0
    for i in range(parts): n += 2 * ((cems[i] >> 2) + 1)
    if n > 18: return 0
    for k in range(CK.shape[0]):
        if _long(n, CK[k, 1], CK[k, 2], CK[k, 3]) <= room: break
    else: return 0
    raw = np.zeros(24, np.int64); _series(b, start, n, CK[k, 1], CK[k, 2], CK[k, 3], raw)
    for i in range(n): raw[i] = CT[k, raw[i]]
    at = 0
    for i in range(parts):
        if not _ends(cems[i], raw, at, lo[i], hi[i]): return 0
        at += 2 * ((cems[i] >> 2) + 1)
    return wb

@njit(cache=True)
def _dots(lo, hi, part, wt, out):
    for i in range(16):
        p = part[i]
        for c in range(4): out[i * 4 + c] = (lo[p, c] * (64 - wt[i]) + hi[p, c] * wt[i]) / 64.

@njit(cache=True, fastmath=True)
def astc(data, lam, window):
    n = data.size // 16; out = data.copy(); see = np.array([.95, 1.55, .55, .9], np.float32); root = np.sqrt(see)
    P = np.full((window, 64), 1e9, np.float32); WTS = np.zeros((window, 16), np.float32); LH = np.zeros((window, 8), np.float32); MODE = np.full(window, -1, np.int32); ONE = np.zeros(window, np.bool_)
    lo = np.zeros((4, 4), np.int64); hi = np.zeros((4, 4), np.int64); part = np.zeros(16, np.int64); wt = np.zeros(16, np.int64); px = np.zeros(64); o = np.zeros(64, np.float32); wk = np.zeros(16, np.float32); lh = np.zeros(8, np.float32); u2 = np.zeros(16, np.float32)
    err = 0.; last = -1; changed = 0; trial = np.zeros(16, np.uint8)
    for k in range(n):
        b = data[k * 16:k * 16 + 16]; at = k * 16; lo[:] = 0; hi[:] = 0; wb = _parse(b, lo, hi, part, wt); w = k % window
        if wb == 0:
            MODE[w] = -1; P[w] = 1e9; ONE[w] = False; last = -1
            if (b[0] | (b[1] & 1) << 8) == 0x1FC:
                for i in range(16):
                    for c in range(4): P[w, i * 4 + c] = b[9 + 2 * c] * root[c]
            continue
        _dots(lo, hi, part, wt, px); one = (((b[1] >> 3) & 3) == 0); mode = b[0] | (b[1] & 7) << 8; m = wb >> 3; mean = np.zeros(4, np.float32); busy = np.float32(0)
        for i in range(64): o[i] = px[i] * root[i & 3]; mean[i & 3] += o[i]
        mean /= 16
        for i in range(64): busy += (o[i] - mean[i & 3]) ** 2
        s0 = np.float32(0); s1 = np.float32(0); s2 = np.float32(0)
        for i in range(16):
            wk[i] = wt[i]; t = wt[i] / np.float32(64.); s0 += (1 - t) ** 2; s1 += 2 * t * (1 - t); s2 += t * t; q = part[i]; u = np.float32(0)
            for c in range(4): u += ((hi[q, c] - lo[q, c]) * root[c] / 64.) ** 2
            u2[i] = u
        for c in range(4): lh[c] = lo[0, c] * root[c]; lh[4 + c] = hi[0, c] * root[c]
        l = lam * (.10 + min(busy / 16. / 90., 1.0)); front = (16 - m) * .62; best = l * (m + front); how = 0; whoW = -1; whoE = -1; jw = np.float32(1e18); je = np.float32(1e18); have = min(k, window)
        for c in range(have):
            if P[c, 0] < 1e8:
                d = np.float32(0); Pc = P[c]
                for i in range(64): e = Pc[i] - o[i]; d += e * e
                j = d + l * (1.2 if last >= 0 and c == (last + 1) % window else 2.9)
                if j < best: best = j; how = 1; whoW = c
            if MODE[c] == mode:
                d = np.float32(0); Wc = WTS[c]
                for i in range(16): e = Wc[i] - wk[i]; d += e * e * u2[i]
                if d < jw: jw = d; cw = c
                if one and ONE[c]:
                    a = np.float32(0); bb = np.float32(0); cc = np.float32(0); Lc = LH[c]
                    for i in range(4): x = Lc[i] - lh[i]; y = Lc[4 + i] - lh[4 + i]; a += x * x; bb += x * y; cc += y * y
                    d = a * s0 + bb * s1 + cc * s2
                    if d < je: je = d; ce = c
        if jw + l * (2.9 + front) < best and m > 3: best = jw + l * (2.9 + front); how = 2
        if je + l * (2.9 + m) < best: best = je + l * (2.9 + m); how = 3
        if jw + je + l * 5.8 < best * .97: best = jw + je + l * 5.8; how = 4
        if how == 1: out[at:at + 16] = out[((k - 1 - ((k - 1 - whoW) % window)) * 16):((k - 1 - ((k - 1 - whoW) % window)) * 16 + 16)]; last = whoW; changed += 1
        elif how:
            last = -1; changed += 1; trial[:] = b
            if how != 2:
                f = (k - 1 - ((k - 1 - ce) % window)) * 16
                for i in range(128 - wb):
                    y = i >> 3; z = i & 7; trial[y] = (trial[y] & ~(1 << z)) | (out[f + y] & (1 << z))
            if how != 3:
                f = (k - 1 - ((k - 1 - cw) % window)) * 16
                for i in range(128 - wb, 128):
                    y = i >> 3; z = i & 7; trial[y] = (trial[y] & ~(1 << z)) | (out[f + y] & (1 << z))
            out[at:at + 16] = trial
        else: last = -1
        # what it has become is what the next ones can be made from
        lo[:] = 0; hi[:] = 0; wb = _parse(out[at:at + 16], lo, hi, part, wt)
        if wb == 0:                                                      # a copy of one that is all one colour
            MODE[w] = -1; ONE[w] = False; P[w] = P[whoW]
        else:
            _dots(lo, hi, part, wt, px); MODE[w] = out[at] | (out[at + 1] & 7) << 8; ONE[w] = ((out[at + 1] >> 3) & 3) == 0
            for i in range(64): P[w, i] = px[i] * root[i & 3]
            for i in range(16): WTS[w, i] = wt[i]
            for c in range(4): LH[w, c] = lo[0, c] * root[c]; LH[w, 4 + c] = hi[0, c] * root[c]
        for i in range(64): err += (P[w, i] - o[i]) ** 2
    return out, err / (n * 48), changed / n

if __name__ == '__main__':
    import os, sys, struct, time, deflate
    lam = float(sys.argv[1]); a0 = b0 = 0
    for f in sys.argv[2:]:
        d = open(f, 'rb').read(); form = struct.unpack('<I', d[48:52])[0]; x = np.frombuffer(d[52:], np.uint8); t = time.time()
        if form == 28: y, mse, ch = eac(x, lam, 4096)
        elif form == 35: y, mse, ch = astc(x, lam, 2048)
        else: continue
        a = len(deflate.deflate_compress(bytes(x), 12)); b = len(deflate.deflate_compress(bytes(y), 12)); a0 += a; b0 += b
        if os.environ.get('OUT'): open(os.path.join(os.environ['OUT'], os.path.basename(f)), 'wb').write(d[:52] + bytes(y))
        print('%-28s %.2f to %.2f MB, %.0f%%, rms %.2f, changed %.0f%%, %.1f s' % (f.split('/')[-1][:28], a / 1e6, b / 1e6, 100 * b / a, mse ** .5, ch * 100, time.time() - t), flush=True)
    print('all %.1f to %.1f MB' % (a0 / 1e6, b0 / 1e6))
