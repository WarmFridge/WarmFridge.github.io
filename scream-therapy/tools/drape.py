#!/usr/bin/env python3
"""Cloth that falls the way cloth falls: a skirt, drawn as a grid of threads, is let down over a pair of legs and whatever they are sitting on.
Used by tools/build_doll_sit.py. Lengths in the sculptor's units; +y is up."""
import numpy as np, numba as nb

@nb.njit(cache=True)
def _solve(p, q, w, ia, ib, L, k):
    """Every thread back to its length, one after the other."""
    for c in range(len(ia)):
        a, b = ia[c], ib[c]; s = w[a] + w[b]
        if s == 0.: continue
        x, y, z = p[a, 0] - p[b, 0], p[a, 1] - p[b, 1], p[a, 2] - p[b, 2]; d = np.sqrt(x * x + y * y + z * z) + 1e-12; e = d - L[c]
        f = k[c] * e / (d * s); p[a, 0] -= w[a] * f * x; p[a, 1] -= w[a] * f * y; p[a, 2] -= w[a] * f * z; p[b, 0] += w[b] * f * x; p[b, 1] += w[b] * f * y; p[b, 2] += w[b] * f * z

@nb.njit(cache=True)
def _hit(p, q, w, ca, cb, ra, rb, va, vb, board, edge, back, thick, mu, up):
    """Out of the legs, off the board, off the wall; and what touches something is held by it."""
    for i in range(len(p)):
        if w[i] == 0.: continue
        for c in range(len(ca)):
            ux, uy, uz = cb[c, 0] - ca[c, 0], cb[c, 1] - ca[c, 1], cb[c, 2] - ca[c, 2]; ex, ey, ez = p[i, 0] - ca[c, 0], p[i, 1] - ca[c, 1], p[i, 2] - ca[c, 2]; h = (ex * ux + ey * uy + ez * uz) / (ux * ux + uy * uy + uz * uz + 1e-12); h = min(1., max(0., h)); r = ra[c] + (rb[c] - ra[c]) * h + thick
            dx, dy, dz = ex - h * ux, ey - h * uy, ez - h * uz; d = np.sqrt(dx * dx + dy * dy + dz * dz) + 1e-12
            if d < r:
                g = r - d; nx, ny, nz = dx / d, dy / d, dz / d; p[i, 0] += g * nx; p[i, 1] += g * ny; p[i, 2] += g * nz
                mx, my, mz = p[i, 0] - q[i, 0] - (va[c, 0] + (vb[c, 0] - va[c, 0]) * h), p[i, 1] - q[i, 1] - (va[c, 1] + (vb[c, 1] - va[c, 1]) * h), p[i, 2] - q[i, 2] - (va[c, 2] + (vb[c, 2] - va[c, 2]) * h); n = mx * nx + my * ny + mz * nz; mx -= n * nx; my -= n * ny; mz -= n * nz; m = np.sqrt(mx * mx + my * my + mz * mz) + 1e-12; f = min(1., mu * g / m); p[i, 0] -= f * mx; p[i, 1] -= f * my; p[i, 2] -= f * mz
        # the board: a box with a rounded front edge
        ro = .012; y = p[i, 1] - (board - ro); z = p[i, 2] - (edge - ro); r = ro + thick; nx = ny = nz = 0.; g = 0.
        if z <= 0. and y > -.05 and y < r: g = r - y; ny = 1.
        elif y <= 0. and y > -.075 and z < r and z > 0. - .03: g = r - z; nz = 1.
        elif y > 0. and z > 0. and y * y + z * z < r * r: d = np.sqrt(y * y + z * z) + 1e-9; g = r - d; ny = y / d; nz = z / d
        if g > 0.:
            p[i, 1] += g * ny; p[i, 2] += g * nz; mx, my, mz = p[i, 0] - q[i, 0], p[i, 1] - q[i, 1] - up, p[i, 2] - q[i, 2]; n = my * ny + mz * nz; my -= n * ny; mz -= n * nz; m = np.sqrt(mx * mx + my * my + mz * mz) + 1e-12; f = min(1., mu * g / m); p[i, 0] -= f * mx; p[i, 1] -= f * my; p[i, 2] -= f * mz
        if p[i, 2] < back + thick: p[i, 2] = back + thick

@nb.njit(cache=True)
def _near(p, x0, d, cap):
    """Which two bits of the cloth might run into each other: a grid of small boxes."""
    n = len(p); lo = np.array([p[:, 0].min(), p[:, 1].min(), p[:, 2].min()]); s = 1. / d; dim = np.empty(3, np.int64)
    for k in range(3): dim[k] = int((p[:, k].max() - lo[k]) * s) + 1
    head = np.full(dim[0] * dim[1] * dim[2], -1, np.int64); nxt = np.empty(n, np.int64); cell = np.empty((n, 3), np.int64); out = np.empty((cap, 2), np.int64); m = 0
    for i in range(n):
        for k in range(3): cell[i, k] = int((p[i, k] - lo[k]) * s)
    for i in range(n):
        for a in range(max(0, cell[i, 0] - 1), min(dim[0], cell[i, 0] + 2)):
            for b in range(max(0, cell[i, 1] - 1), min(dim[1], cell[i, 1] + 2)):
                for c in range(max(0, cell[i, 2] - 1), min(dim[2], cell[i, 2] + 2)):
                    j = head[(a * dim[1] + b) * dim[2] + c]
                    while j >= 0:
                        e = (p[i, 0] - p[j, 0]) ** 2 + (p[i, 1] - p[j, 1]) ** 2 + (p[i, 2] - p[j, 2]) ** 2
                        if e < d * d and m < cap:
                            r = (x0[i, 0] - x0[j, 0]) ** 2 + (x0[i, 1] - x0[j, 1]) ** 2 + (x0[i, 2] - x0[j, 2]) ** 2
                            if r > (2.2 * d) ** 2: out[m, 0] = i; out[m, 1] = j; m += 1
                        j = nxt[j]
        h = (cell[i, 0] * dim[1] + cell[i, 1]) * dim[2] + cell[i, 2]; nxt[i] = head[h]; head[h] = i
    return out[:m]

@nb.njit(cache=True)
def _apart(p, w, pairs, d):
    for c in range(len(pairs)):
        a, b = pairs[c, 0], pairs[c, 1]; s = w[a] + w[b]
        if s == 0.: continue
        x, y, z = p[a, 0] - p[b, 0], p[a, 1] - p[b, 1], p[a, 2] - p[b, 2]; e = np.sqrt(x * x + y * y + z * z) + 1e-12
        if e < d: f = .5 * (d - e) / (e * s); p[a, 0] += w[a] * f * x; p[a, 1] += w[a] * f * y; p[a, 2] += w[a] * f * z; p[b, 0] -= w[b] * f * x; p[b, 1] -= w[b] * f * y; p[b, 2] -= w[b] * f * z

def drape(X0, pinned, solids, board, edge=9., back=-9., sit=1.1, rest=1.6, step=1 / 1500, thick=.006, layer=.0085, stiff=(1., .55, .10), mu=.35, g=6., flare=26., mid=(0., .10), pleat=0, say=False):
    """X0: rows x columns x 3, closed round. solids(t): what is in the way at 0..1 of sitting down (a, b, ra, rb per capsule). board(t): how high the seat is by then. flare: how hard it is swept out while she sits down, so that it comes to lie round her. -> where the cloth ends up."""
    R, C = X0.shape[:2]; x0 = X0.reshape(-1, 3).astype(float); p = x0.copy(); v = np.zeros_like(p); w = np.where(pinned.ravel(), 0., 1.); ix = np.arange(R * C).reshape(R, C); A, B, K = [], [], []
    def tie(a, b, k): A.append(a.ravel()); B.append(b.ravel()); K.append(np.full(a.size, k))
    r = lambda a, n=1: np.roll(a, -n, 1)
    for s in (0, 1): tie(ix[s:-1:2], ix[s + 1::2][:len(ix[s:-1:2])], stiff[0])
    tie(ix, r(ix), stiff[0]); tie(ix[:-1], r(ix)[1:], stiff[1]); tie(r(ix)[:-1], ix[1:], stiff[1]); tie(ix[:-2], ix[2:], stiff[2]); tie(ix, r(ix, 2), stiff[2]); tie(ix[:-4], ix[4:], stiff[2] * .5); tie(ix, r(ix, 4), stiff[2] * .5)
    if pleat: h = max(3, round(C / pleat / 2)); tie(ix, r(ix, h), .012); tie(ix, r(ix, 2 * h), .003)                    # pressed pleats want to stay pleats
    A, B, K = map(np.concatenate, (A, B, K)); L = np.linalg.norm(x0[A] - x0[B], axis=1); n = int((sit + rest) / step); old = None; pairs = np.empty((0, 2), np.int64); yb = board(0.); far = (np.arange(R)[:, None] / (R - 1) * np.ones(C)).ravel()
    for i in range(n):
        t = min(1., i * step / sit); t = t * t * (3 - 2 * t); a, b, ra, rb = solids(t); now = board(t); va, vb = (a - old[0], b - old[1]) if old is not None else (0 * a, 0 * b); old = (a, b)
        calm = 1.2 if i * step < sit + rest * .5 else 6.; v *= 1 - calm * step; q = p.copy(); v[:, 1] -= g * step; T = i * step / sit
        if T < 1.6: o = p[:, [0, 2]] - np.array(mid) * min(1., T); o /= np.linalg.norm(o, axis=1, keepdims=True) + 1e-9; k = flare * step * far * min(1., (1.6 - T) / .6); v[:, 0] += k * o[:, 0]; v[:, 2] += k * o[:, 1]; v[:, 1] += .10 * k
        p = p + v * step * w[:, None]
        if i % 6 == 0: pairs = _near(p, x0, layer * 1.7, 400000)
        _solve(p, q, w, A, B, L, K); _solve(p, q, w, A, B, L, K); _apart(p, w, pairs, layer); _hit(p, q, w, a, b, ra, rb, va, vb, now, edge, back, thick, mu, now - yb); yb = now; v = (p - q) / step; m = np.linalg.norm(v, axis=1); f = np.minimum(1., 2.5 / np.maximum(m, 1e-9)); v *= f[:, None]
        if say and i % (n // 6) == 0: print(f'  {i / n:.0%} fastest {m.max():.2f} pairs {len(pairs)} longest thread {np.max(np.linalg.norm(p[A] - p[B], axis=1) / L):.2f}', flush=True)
    return p.reshape(R, C, 3)
