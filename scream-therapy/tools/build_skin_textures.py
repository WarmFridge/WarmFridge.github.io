#!/usr/bin/env python3
"""Surfaces of the skin clinic ("Hole in One"). Everything repeats, and nearly everything has little round holes in it, or looks as if it had.

Usage: python3 tools/build_skin_textures.py [penny board plaster lino]
"""
import sys
import numpy as np
import build_morgue_textures as B
from build_morgue_textures import *

def dots(h, w, nx, ny, r, jit=0., per=1.):
    """A honeycomb of nx by ny (even) spots over the whole picture: how far it is to the middle of the nearest one in pixels, and a number of its own."""
    y, x = np.mgrid[0:h, 0:w].astype(float); px, py = w / nx, h / ny; best = np.full((h, w), 1e9); num = np.zeros((h, w)); J = r.rand(ny, nx, 3); own = np.floor(y / py).astype(int)
    for dj in (-1, 0, 1):
        j = own + dj; off = .5 * (j % 2)
        for di in (-1, 0, 1):
            i = np.floor(x / px - off).astype(int) + di; q = J[j % ny, i % nx]; d = np.hypot(x - (i + off + .5 + jit * (q[..., 0] - .5)) * px, y - (j + .5 + jit * (q[..., 1] - .5)) * py); m = d < best; best = np.where(m, d, best); num = np.where(m, q[..., 2], num)
    return best, num

def penny():
    """.50 m of wall: round tiles, twenty-two millimetres, bone, in grout that was white once."""
    B.R = r = np.random.RandomState(511); h = w = 1024; d, t = dots(h, w, 20, 24, r, .035); px = w / 20.; R_ = px * .462; a, f, m = fbm(h, w, 3, 3, 5), fbm(h, w, 150, 150, 2), fbm(h, w, 26, 26, 4)
    on = step(R_ + 1.0, R_ - 1.0, d); c = col(.60, .545, .455) * (.80 + .24 * t + .05 * f + .10 * (a - .5))[..., None]; c = mix(c, col(.50, .36, .27), step(.86, .90, t) * .55); c = mix(c, col(.44, .37, .25), step(.50, .85, a) * .35)
    gone = step(.012, .010, t); c = mix(c, col(.20, .165, .130) * (.7 + .5 * m)[..., None], gone); g = col(.060, .046, .036) * (.6 + .9 * m)[..., None]; ring = np.exp(-((d - R_) / 3.2) ** 2); c = mix(g, c * (1 - .28 * ring[..., None]), on)
    dome = np.sqrt(np.clip(1 - (d / R_) ** 2, 0, 1)); save('skin_penny', c, on * (3.5 + 7.5 * dome ** .5 * (1 - gone)) - 6 * gone * on + m * .8 * (1 - on), cl(.12 + .10 * a + .65 * (1 - on) + .55 * gone * on), 0, cl(.45 + .55 * step(R_ + 2, R_ - 7, d)), .60)

def board():
    """1.22 m of ceiling: four square boards with rows of holes, to swallow sound. Somebody has counted them."""
    B.R = r = np.random.RandomState(512); h = w = 1536; y, x = np.mgrid[0:h, 0:w].astype(float); T = 768; a, b, m, f = fbm(h, w, 3, 3, 6), fbm(h, w, 12, 12, 5), fbm(h, w, 80, 80, 3), fbm(h, w, 260, 260, 2); u, v = x % T, y % T; N = 22; p = (T - 48) / N
    gx, gy = np.floor((u - 24) / p), np.floor((v - 24) / p); d = np.hypot(u - 24 - (gx + .5) * p, v - 24 - (gy + .5) * p); ins = (gx >= 0) & (gx < N) & (gy >= 0) & (gy < N); n = (gx + 31 * gy).astype(int) + 977 * (x // T + 2 * (y // T)).astype(int); s = np.random.RandomState(3).rand(8000)[n % 8000]; R_ = np.where(s > .72, 5.8, np.where(s > .25, 4.2, 2.9)); k = step(R_ + .9, R_ - .9, d) * ins
    c = col(.555, .530, .455) * (.86 + .12 * a + .08 * m + .05 * f)[..., None]; q = fbm(h, w, 4, 4, 6)
    for e, z in ((.60, .009), (.632, .007), (.668, .013)): c = mix(c, col(.30, .205, .10), np.exp(-((q - e) / z) ** 2) * .55)
    c = mix(c, col(.40, .32, .20), step(.58, .75, q) * .35); c = mix(c, c * .62, np.exp(-(np.maximum(d - R_, 0) / 3.4) ** 2) * ins * .55); c = mix(c, col(.012, .010, .008), k); e = np.minimum(np.minimum(u, T - u), np.minimum(v, T - v)); c = mix(c, col(.10, .085, .065), step(3.0, 1.0, e)); bev = step(1, 9, e)
    save('skin_board', c, bev * 6 + m * .9 + b * 2 - k * 9, cl(.86 + .1 * m), 0, cl(1 - .75 * k - .4 * (1 - bev)), .55)

def plaster():
    """2.0 m of wall above the tiles: a pink that was meant to calm people, over a grain of little pits."""
    B.R = r = np.random.RandomState(513); h = w = 1024; a, b, f, m = fbm(h, w, 3, 3, 6), fbm(h, w, 9, 9, 5), fbm(h, w, 200, 200, 2), fbm(h, w, 46, 46, 3); c = col(.520, .375, .315) * (.84 + .16 * a + .09 * m + .05 * f)[..., None]; c = mix(c, col(.555, .440, .365), step(.56, .60, b) * .30); c = mix(c, col(.36, .245, .155), step(.55, .9, a) * .42)
    run = drips(h, w, 14, 0, .15, .7, 5); c = mix(c, col(.27, .175, .115), cl(run * .26)); ck = gaussian_filter(cracks(h, w, 6, 60), .7); c = mix(c, col(.15, .095, .07), cl(ck * 1.3)); d, t = dots(h, w, 150, 172, r, .9); R_ = 1.0 + 1.9 * np.clip((t - .55) / .45, 0, 1); pit = step(R_ + .7, R_ - .4, d) * (t > .55) * step(.40, .58, b); c = mix(c, c * .42, pit * .75)
    fl = step(.735, .75, b * .75 + .25 * m); c = mix(c, col(.55, .505, .425), fl); lip = np.clip(gaussian_filter(fl, 1.5) - fl, 0, 1); c = mix(c, col(.17, .12, .09), lip * .8); save('skin_plaster', c, m * 1.5 + b * 4.5 - ck * 3 - fl * 3 + f * .5 - pit * 2.4, cl(.54 + .24 * a + .2 * fl), 0, None, .55)

def lino():
    """1.2 m of floor: brown and cream, with spots."""
    B.R = r = np.random.RandomState(514); h = w = 1024; m, a, f = fbm(h, w, 60, 60, 3), fbm(h, w, 4, 4, 5), fbm(h, w, 190, 190, 2); y, x = np.mgrid[0:h, 0:w].astype(float); T = 256; k = (x // T + y // T) % 2; c = np.where((k > 0)[..., None], col(.150, .085, .062), col(.400, .335, .260)) * (.80 + .3 * m)[..., None]
    d, t = dots(h, w, 40, 46, r, .85); R_ = 2.2 + 6.0 * t ** 2.2; sp = step(R_ + .8, R_ - .8, d); c = mix(c, np.where((k > 0)[..., None], col(.36, .29, .22), col(.125, .075, .055)), sp * .80); e = np.minimum(np.minimum(x % T, T - x % T), np.minimum(y % T, T - y % T)); c = mix(c, col(.035, .028, .022), step(2.2, .8, e) * .85); sc = scratches(h, w, 380, 8, 120); c = mix(c, col(.36, .31, .25), cl(sc * .5) * .4); c = mix(c, c * col(.70, .60, .45), step(.5, .85, a) * .6)
    save('skin_lino', c, -step(2.5, .8, e) * 3 + m * .8 - sc * .8, cl(.17 + .22 * a + .15 * m + .3 * cl(sc)), 0, None, .45)

if __name__ == '__main__':
    for q in sys.argv[1:] or ['penny', 'board', 'plaster', 'lino']: globals()[q]()
