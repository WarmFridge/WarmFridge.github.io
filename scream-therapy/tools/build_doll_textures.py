#!/usr/bin/env python3
"""The surfaces of the doll shop in "No Strings Attached". Usage: python3 tools/build_doll_textures.py [paper floor ceiling street list]"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter as G
import build_morgue_textures as B
from build_morgue_textures import *
OUT_ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'art')
def wrapped(x, y, cx, cy, w, h): return (x - cx + w / 2) % w - w / 2, (y - cy + h / 2) % h - h / 2

def paper():
    """1.2 m of wallpaper from before the war: posies in ovals of ribbon on faded sage. Twenty years of lamp smoke are on it."""
    B.R = np.random.RandomState(401); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float); f, a = fbm(h, w, 110, 110, 3), fbm(h, w, 3, 3, 5); c = np.ones((h, w, 3)) * col(.400, .455, .365); s = 256.
    c = mix(c, col(.445, .500, .400), step(.2, -.2, np.sin(x * np.pi * 2 / 32)) * .55)
    for i in range(4):
        for j in range(4):
            u, v = wrapped(x, y, (i + .5) * s, (j + (.5 if i % 2 else 0)) * s, w, h); r = np.hypot(u / 78, v / 104); an = np.arctan2(v, u); rb = np.abs(r - 1 + .035 * np.sin(an * 14)); c = mix(c, col(.660, .610, .455), step(.050, .030, rb)); c = mix(c, col(.330, .385, .300), step(.012, .004, np.abs(rb - .050)) * .6)
            for lx, ly, la, L in ((-26, 30, .9, 24), (28, 26, -.8, 25), (-34, -4, .2, 22), (34, -8, -.3, 22), (4, 44, 1.5, 24), (-12, -36, -1.2, 18), (18, -38, 1.0, 18)): p, q = (u - lx) * np.cos(la) + (v - ly) * np.sin(la), -(u - lx) * np.sin(la) + (v - ly) * np.cos(la); m = step(1.08, .90, np.hypot(p / L, q / 7.5)); c = mix(c, mix(np.ones((h, w, 3)) * col(.225, .300, .200), col(.330, .395, .265), step(-1, 5, q)), m); c = mix(c, col(.190, .250, .170), m * step(1.4, .5, np.abs(q)) * .7)
            for fx, fy, fr, tone in ((-14, 6, 23, (.500, .285, .265)), (17, 9, 20, (.600, .430, .370)), (3, -17, 21, (.455, .235, .230))):
                p, q = u - fx, v - fy; R_ = np.hypot(p, q) / fr; sp = np.sin(np.arctan2(q, p) * 1 + R_ * 11 + fx); m = step(1.04, .92, R_ + .05 * np.sin(np.arctan2(q, p) * 5)); c = mix(c, col(*tone) * (.78 + .40 * R_ + .16 * sp)[..., None], m); c = mix(c, col(.290, .135, .130), m * step(.25, .10, R_) * .8)
    smoke = step(.45, .8, a); c = c * (.80 + .16 * f + .16 * a)[..., None]; c = mix(c, c * col(.80, .68, .46), smoke * .55); seam = np.abs((x % 512) - 511.5); c = c * (1 - .35 * step(1.6, .4, seam))[..., None]; bub = fbm(h, w, 6, 7, 4); save('shop_paper', c, bub * 9 + f * 1.0 - 3 * step(2.2, .6, seam), cl(.80 + .12 * f), 0, None, .5)

def floor():
    """1.6 m of narrow boards, polished by shoes in the middle and dark where nobody sweeps."""
    B.R = r = np.random.RandomState(402); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float); n = 16; b = w / n; i = np.floor(x / b).astype(int); u = x % b; e = np.minimum(u, b - u); off = r.randint(0, h, n); L = r.choice([512, 1024], n); yy = (y + off[i]) % h; cut = np.minimum(yy % L[i], L[i] - yy % L[i]); one = i * 7 + (yy // L[i]).astype(int); tone = r.uniform(.80, 1.18, 400)[one]; red = r.uniform(-.02, .02, 400)[one]
    gr = fbm(h, w, 130, 5, 4); gr2 = fbm(h, w, 300, 9, 3); gr = np.where(i % 2 == 0, gr, np.roll(gr, 371, 0)); a = fbm(h, w, 4, 4, 5); f = fbm(h, w, 200, 200, 2); ring = np.sin((u * .10 + gr * 12 + i * 3.1))
    c = np.ones((h, w, 3)) * col(.285, .170, .092); c = c * (tone * (.72 + .30 * gr + .16 * gr2 + .10 * ring))[..., None]; c[..., 0] += red; c = mix(c, c * .45, step(.60, .72, gr2) * .6); worn = step(.42, .68, a); c = mix(c, col(.42, .30, .19) * (.7 + .5 * gr)[..., None], worn * .42)
    gap = np.maximum(step(1.5, .4, e), step(1.4, .4, cut)); c = mix(c, col(.050, .032, .022), gap * .85); c = c * (1 - .35 * step(6, 1, e))[..., None]
    for k in range(n):
        for q in (9, L[k] - 9): d = np.hypot(u - b * .28, (yy % L[k]) - q) * (i == k) + 99 * (i != k); d2 = np.hypot(u - b * .72, (yy % L[k]) - q) * (i == k) + 99 * (i != k); m = step(3.6, 2.4, np.minimum(d, d2)); c = mix(c, col(.060, .050, .046), m)
    sc = scratches(h, w, 160, 14, 120); c = mix(c, col(.50, .38, .26), sc * .22 * worn); save('shop_floor', c, 3.5 * step(.5, 5, e) + 3 * step(.5, 5, cut) + gr * 1.6 - 1.5 * step(.60, .72, gr2) - sc, cl(.62 - .20 * worn + .18 * gr + .3 * gap), 0, None, .7)

def ceiling():
    """0.6 m of pressed tin, painted cream so often that the pattern has gone soft."""
    B.R = np.random.RandomState(403); h = w = 512; y, x = np.mgrid[0:h, 0:w].astype(float); u, v = x - 256, y - 256; e = 256 - np.maximum(np.abs(u), np.abs(v)); r = np.hypot(u, v); a = np.arctan2(v, u); H = 14 * step(0, 18, e) * step(44, 26, e) + 9 * step(52, 58, e) * step(72, 66, e)
    H += 16 * step(1.03, .90, r / (118 + 14 * np.cos(a * 8))) * (.65 + .35 * np.cos(a * 8)) + 12 * step(40, 28, r) - 10 * step(20, 12, r) + 8 * np.exp(-((r - 150) / 5.) ** 2)
    for sx in (-1, 1):
        for sy in (-1, 1): p, q = u - sx * 166, v - sy * 166; H += 13 * step(1.0, .8, np.hypot(p, q) / (34 + 9 * np.cos(np.arctan2(q, p) * 4)))
    H = G(H, 2.6); f = fbm(h, w, 90, 90, 3); g = fbm(h, w, 5, 5, 5); lo = np.clip(G(H, 9) - H, 0, 8) / 8; c = np.ones((h, w, 3)) * col(.590, .545, .430); c = c * (.86 + .10 * f + .14 * g)[..., None]; c = mix(c, col(.300, .235, .150), lo * .85); c = mix(c, col(.250, .140, .075), step(.72, .82, g + .10 * lo) * .45); save('shop_tin', c, H * 1.25 + f * .8, cl(.55 + .2 * f + .3 * lo), 0, None, 1.)

SERIF = '/usr/share/fonts/truetype/liberation/LiberationSerif-Bold.ttf'
def street():
    """The other side of the street in the last light, 8 m of it and more. What shines is in the alpha: windows and the lamp over the pub."""
    S = 2; W, H = 1024 * S, 512 * S; r = np.random.RandomState(404); im = Image.new('RGB', (W, H), (0, 0, 0)); gl = Image.new('L', (W, H), 0); d, g = ImageDraw.Draw(im), ImageDraw.Draw(gl); ft = lambda s: ImageFont.truetype(SERIF, int(s * S))
    for y in range(H): t = y / H; d.line([(0, y), (W, y)], fill=tuple(int(255 * v) for v in np.array([.33, .30, .40]) * (1 - t) + np.array([.86, .52, .30]) * t))
    x = -30 * S; shops = [('J. HARROW & SON', 'TAILOR', (54, 74, 62)), ('THE CROWN', '', (96, 34, 30)), ('BREAD', 'E. PELL', (112, 78, 38)), ('PAWNBROKER', '', (40, 42, 58)), ('CHEMIST', 'A. WREN', (46, 70, 78)), ('BOOTS MENDED', '', (74, 52, 40)), ('SWEETS', '', (108, 58, 66))]; ground = 470 * S
    for k, (name, sub, tone) in enumerate(shops * 2):
        w = int(r.uniform(140, 196)) * S; top = int(r.uniform(50, 130)) * S; br = np.array([96, 58, 44]) * r.uniform(.62, 1.05) * (np.array([.85, 1, 1.05]) if k % 3 == 1 else 1); d.rectangle([x, top, x + w, H], fill=tuple(int(v) for v in br))
        for q in range(top, 330 * S, 6 * S): d.line([(x, q), (x + w, q)], fill=tuple(int(v * .84) for v in br), width=S)
        d.rectangle([x - 4 * S, top - 8 * S, x + w + 4 * S, top + 4 * S], fill=tuple(int(v * .6) for v in br)); cx = x + int(w * r.uniform(.2, .8)); d.rectangle([cx - 13 * S, top - 40 * S, cx + 13 * S, top], fill=tuple(int(v * .7) for v in br)); [d.rectangle([cx + q * S - 4 * S, top - 52 * S, cx + q * S + 4 * S, top - 40 * S], fill=(92, 60, 44)) for q in (-7, 7)]
        n = 2 if w < 170 * S else 3
        for fl in range(2):
            for q in range(n):
                wx = x + int(w * (q + .5) / n); wy = top + (46 + fl * 92) * S
                if wy > 262 * S: continue
                lit = r.rand() < .30; d.rectangle([wx - 17 * S, wy - 28 * S, wx + 17 * S, wy + 30 * S], fill=(122, 112, 96)); d.rectangle([wx - 14 * S, wy - 25 * S, wx + 14 * S, wy + 27 * S], fill=(214, 158, 82) if lit else (34, 34, 42)); lit and g.rectangle([wx - 14 * S, wy - 25 * S, wx + 14 * S, wy + 27 * S], fill=190); d.line([(wx, wy - 25 * S), (wx, wy + 27 * S)], fill=(108, 98, 84), width=2 * S); d.line([(wx - 14 * S, wy), (wx + 14 * S, wy)], fill=(108, 98, 84), width=2 * S)
                if lit: d.polygon([(wx - 14 * S, wy - 25 * S), (wx - 3 * S, wy - 25 * S), (wx - 13 * S, wy + 27 * S), (wx - 14 * S, wy + 27 * S)], fill=(120, 60, 42))
        d.rectangle([x + 2 * S, 300 * S, x + w - 2 * S, ground], fill=tone); d.rectangle([x + 2 * S, 300 * S, x + w - 2 * S, 330 * S], fill=tuple(int(v * .7) for v in tone)); d.text((x + w // 2, 315 * S), name, font=ft(min(20, 1.55 * w / S / max(len(name), 1))), fill=(206, 176, 112), anchor='mm'); on = k % 7 in (1, 5); wn = (70, 52, 34) if on else (26, 26, 32)
        dr = x + int(w * (.76 if k % 2 else .24)); a, b = (x + 12 * S, dr - 20 * S) if k % 2 else (dr + 20 * S, x + w - 12 * S); d.rectangle([a, 342 * S, b, 430 * S], fill=(212, 150, 74) if on else wn); on and g.rectangle([a, 342 * S, b, 430 * S], fill=235); [d.line([(q, 342 * S), (q, 430 * S)], fill=tuple(int(v * .8) for v in tone), width=3 * S) for q in np.linspace(a, b, 4)]; d.rectangle([dr - 14 * S, 340 * S, dr + 14 * S, ground], fill=tuple(int(v * .5) for v in tone)); d.rectangle([dr - 10 * S, 346 * S, dr + 10 * S, 396 * S], fill=(150, 104, 54) if on else (24, 24, 30))
        for q in range(9): px = r.randint(a, max(b - 8 * S, a + 1)); hh = r.randint(8, 30) * S; d.rectangle([px, 430 * S - hh, px + r.randint(5, 13) * S, 430 * S], fill=(60, 40, 24) if on else (38, 36, 40))
        x += w
        if x > W: break
    d.rectangle([0, ground, W, H], fill=(70, 66, 68)); [d.line([(q, ground), (int(W / 2 + (q - W / 2) * 1.35), H)], fill=(52, 49, 52), width=S) for q in range(0, W, 26 * S)]; a = np.asarray(im.filter(ImageFilter.GaussianBlur(1.1 * S)).resize((1024, 512), Image.LANCZOS), float) / 255; m = np.asarray(gl.filter(ImageFilter.GaussianBlur(1.0 * S)).resize((1024, 512), Image.LANCZOS), float) / 255
    B.R = r; f = fbm(512, 1024, 60, 120, 4); a = np.clip(a * (.94 + .12 * f)[..., None], 0, 1); Image.fromarray(np.round(np.dstack([a, m]) * 255).astype(np.uint8), 'RGBA').save(os.path.join(OUT_, 'shop_street.png'), optimize=True)

def list_():
    """Three things to do, in her handwriting, on the back of a bill. By itself, because you read it."""
    from build_storm_note import HAND, line, noise, rough; W, H = 760, 1024; r = np.random.RandomState(405); y, x = np.mgrid[0:H, 0:W].astype(float); c = mix(np.ones((H, W, 3)) * col(.86, .80, .66), col(.72, .60, .40), cl(.30 + .30 * rough((H, W), 260, r)))
    c = c * (1 + .02 * noise((H, W), 2.2, r) + .015 * noise((H, W), 7, r))[..., None]; ink = np.zeros((H, W)); hand = os.path.join(OUT_, 'reenie_beanie.ttf'); hand = hand if os.path.exists(hand) else HAND
    for t, size, left, base, lean in (('Before you lock up:', 92, 70, 170, -.010), ('1. Turn the sign', 96, 80, 350, .004), ('2. Pull the blind down', 96, 80, 500, -.008), ('3. Wind up Penny.', 96, 80, 650, .002), ('She does the counting.', 82, 130, 760, -.004), ('There are nine.', 96, 220, 905, -.014)):
        g, b = line(hand, t, size, 1., .02); w = min(g.shape[1], W - left - 40); g, b = line(hand, t, size, w / g.shape[1], .02)
        for j in range(g.shape[1]):
            q = left + j; o = int(base - b + lean * j + 2 * np.sin(j * .012 + base)); s = max(0, -o); col_ = g[s:, j][:H - max(o, 0)]
            if q < W: ink[max(o, 0):max(o, 0) + len(col_), q] = np.maximum(ink[max(o, 0):max(o, 0) + len(col_), q], col_)
    for q in (0, 9): ink = np.maximum(ink, np.exp(-((y - 928 - q - 3 * np.sin(x * .02 + q)) / 3.) ** 4) * step(222, 236, x) * step(600, 580, x))
    ink = cl((G(ink, .8) - .5) * 2.6 + .6); soak = G(ink, 2.6); c = mix(c, col(.16, .16, .36), cl(soak * .30)); c = mix(c, col(.050, .052, .150), ink * cl(.88 + .12 * noise((H, W), 24, r)) * .95); ring = np.abs(np.hypot(x - 610, y - 215) - 92 + 3 * noise((H, W), 30, r)); c = mix(c, col(.42, .27, .14), step(7, 2, ring) * .38 * cl(.6 + .4 * noise((H, W), 50, r)))
    fold = np.exp(-((y - H * .5) / 2.4) ** 2) + np.exp(-((x - W * .5) / 2.4) ** 2); c = c * (1 - .15 * fold)[..., None]; edge = np.minimum(np.minimum(x, W - x), np.minimum(y, H - y)) + 4 * noise((H, W), 9, r); al = step(5, 8, edge); c = mix(c, col(.45, .34, .20), step(26, 6, edge) * .4); Image.fromarray(np.round(np.dstack([cl(c), al]) * 255).astype(np.uint8), 'RGBA').save(os.path.join(OUT_, 'shop_list.png'), optimize=True)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['paper', 'floor', 'ceiling', 'street', 'list']: globals()[k if k != 'list' else 'list_']()
