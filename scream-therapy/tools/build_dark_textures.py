#!/usr/bin/env python3
"""The surfaces in "Meet Your Match": an ordinary bedroom, lived in and looked after. Usage: python3 tools/build_dark_textures.py [bedpaper quilt drape walnut matchbox print carpet cellar_brick cellar_flags]"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import build_morgue_textures as B
from build_morgue_textures import *
SERIF = '/usr/share/fonts/truetype/liberation/LiberationSerif-Bold.ttf'; SANS = '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf'
def wrapped(x, y, cx, cy, w, h): return (x - cx + w / 2) % w - w / 2, (y - cy + h / 2) % h - h / 2

def bedpaper():
    """1.2 m of small sprigs between thin stripes, faded where the sun gets to it."""
    B.R = r = np.random.RandomState(201); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float); f, a = fbm(h, w, 110, 110, 3), fbm(h, w, 3, 3, 5); c = np.ones((h, w, 3)) * col(.640, .600, .500); s = 128
    e = np.minimum(x % s, s - x % s); c = mix(c, col(.470, .470, .400), step(4.5, 3., np.abs(e - 9)) * .8); c = mix(c, col(.560, .540, .450), step(8, 6.5, e))
    for i in range(8):
        for j in range(8):
            u, v = wrapped(x, y, (i + .5) * s, (j + (.5 if i % 2 else 0)) * s, w, h); st = np.abs(u - 5 * np.sin(v / 15.)) + np.maximum(np.abs(v) - 26, 0); c = mix(c, col(.285, .335, .235), step(2.4, 1.2, st))
            for lx, ly, an in ((9, 14, .7), (-10, 2, -.7), (8, -10, .6)): p, q = (u - lx) * np.cos(an) + (v - ly) * np.sin(an), -(u - lx) * np.sin(an) + (v - ly) * np.cos(an); c = mix(c, col(.315, .375, .260), step(1.1, .85, np.hypot(p / 9.5, q / 3.6)))
            for k in range(5): an = k * 1.2566; c = mix(c, col(.560, .245, .215), step(1.1, .8, np.hypot(u - 3 - 6 * np.cos(an), v + 27 - 6 * np.sin(an)) / 5.2))
            c = mix(c, col(.700, .560, .290), step(3.6, 2.4, np.hypot(u - 3, v + 27)))
    c = c * (.88 + .14 * f + .14 * a)[..., None]; bub = fbm(h, w, 6, 7, 4); save('bedpaper', c, bub * 10 + f * 1.1, cl(.80 + .12 * f), 0, None, .5)

def quilt():
    """1 m of duvet cover: faded blue ticking stripes in soft cotton."""
    B.R = np.random.RandomState(202); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float); wv = np.sin(x * np.pi / 2) * np.sin(y * np.pi / 2); f, a = fbm(h, w, 100, 100, 3), fbm(h, w, 9, 9, 5); c = np.ones((h, w, 3)) * col(.660, .640, .590); s = 128.; u = x % s
    for at, wd in ((20, 11), (40, 2.5), (49, 2.5), (78, 11), (98, 2.5), (107, 2.5)): c = mix(c, col(.255, .315, .405), step(wd + 1, wd - 1, np.abs(u - at)) * .85)
    c = c * (.90 + .16 * f + .10 * a + .02 * wv)[..., None]; save('quilt', c, a * 26 + fbm(h, w, 26, 20, 4) * 9 + wv * .35 + f, np.full((h, w), .93), 0, None, .6)

def drape():
    """Heavy lined curtain, 1 m. Moss green, with a woven leaf you only see when the light rakes across it."""
    B.R = np.random.RandomState(203); h = w = 512; y, x = np.mgrid[0:h, 0:w].astype(float); f, a = fbm(h, w, 90, 90, 3), fbm(h, w, 4, 4, 5); m = np.zeros((h, w))
    for i in range(4):
        for j in range(4): u, v = wrapped(x, y, (i + .5) * 128, (j + (.5 if i % 2 else 0)) * 128, w, h); m = np.maximum(m, step(1.05, .92, np.hypot(u / (22 * np.cos(np.clip(v / 48, -1, 1) * 1.45) + .1), v / 48)) * (1 - step(3, 1.5, np.abs(u)) * .8))
    rib = np.sin(y * np.pi * 2 / 4); c = mix(np.ones((h, w, 3)) * col(.150, .190, .120), col(.205, .245, .150), m); c = c * (.80 + .2 * f + .2 * a + .05 * rib)[..., None]; save('drape', c, m * 3 + rib * .5 + f, np.full((h, w), .94), 0, None, .5)

def walnut():
    """1 m of dark veneer, once polished every Saturday."""
    B.R = np.random.RandomState(204); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float); n = fbm(h, w, 3, 5, 5); q = (x / w * 7 + 1.7 * n + .25 * np.sin(y / h * 2 * np.pi)) ; g = np.abs((q * 2) % 2 - 1); pore = gaussian_filter1d_(B.R.rand(h, w), 9); f = fbm(h, w, 8, 180, 3)
    c = mix(np.ones((h, w, 3)) * col(.205, .110, .062), col(.110, .055, .032), g ** 1.4); c = c * (.80 + .35 * f)[..., None]; c = mix(c, col(.040, .020, .014), step(.565, .60, pore) * .6); sc = scratches(h, w, 60, 10, 90); wear = fbm(h, w, 5, 5, 5); c = c * (.90 + .2 * wear)[..., None]; save('walnut', c, f * .8 - step(.565, .60, pore) * .8 - sc * .8, cl(.36 + .20 * wear + .2 * sc), 0, None, .6)
def gaussian_filter1d_(x, s):
    from scipy.ndimage import gaussian_filter1d; y = gaussian_filter1d(x, s, axis=0, mode='wrap'); y = gaussian_filter1d(y, .7, axis=1, mode='wrap'); return (y - y.mean()) / (y.std() * 8) + .5

def carpet():
    """1 m of flat, worn carpet."""
    B.R = np.random.RandomState(205); h = w = 512; f, g, a = fbm(h, w, 200, 200, 2), fbm(h, w, 60, 60, 3), fbm(h, w, 3, 3, 5); c = mix(np.ones((h, w, 3)) * col(.245, .165, .130), col(.330, .245, .185), step(.35, .7, f)); c = c * (.70 + .3 * g + .3 * a)[..., None]; save('carpet', c, f * 5 + g * 3, np.full((h, w), .97), 0, None, .7)

def matchbox():
    """Front, back, sides and striking strip of the box, on one sheet. u 0-.75 front (top half) and back (bottom half), .75-.875 a side with the strip, .875-1 the tray ends."""
    S = 2; W, H = 1024 * S, 768 * S; im = Image.new('RGB', (W, H), (196, 172, 118)); d = ImageDraw.Draw(im); red, ink, cream = (150, 38, 26), (30, 26, 30), (228, 208, 158); ft = lambda n, s: ImageFont.truetype(n, s * S)
    fw, fh = 768 * S, 384 * S
    d.rectangle([0, 0, fw, fh], fill=red); d.rectangle([14 * S, 14 * S, fw - 14 * S, fh - 14 * S], outline=cream, width=4 * S); d.rectangle([24 * S, 24 * S, fw - 24 * S, fh - 24 * S], outline=cream, width=S)
    cx, cy = 186 * S, 196 * S; d.ellipse([cx - 128 * S, cy - 128 * S, cx + 128 * S, cy + 128 * S], fill=ink, outline=cream, width=4 * S)                          # a house at night, one window lit
    d.polygon([(cx - 74 * S, cy - 6 * S), (cx, cy - 72 * S), (cx + 74 * S, cy - 6 * S)], fill=(62, 54, 56)); d.rectangle([cx - 60 * S, cy - 6 * S, cx + 60 * S, cy + 74 * S], fill=(62, 54, 56)); d.rectangle([cx + 28 * S, cy - 84 * S, cx + 42 * S, cy - 40 * S], fill=(62, 54, 56)); d.rectangle([cx - 40 * S, cy + 12 * S, cx - 14 * S, cy + 40 * S], fill=(244, 190, 84)); d.line([(cx - 27 * S, cy + 12 * S), (cx - 27 * S, cy + 40 * S)], fill=(62, 54, 56), width=2 * S); d.line([(cx - 40 * S, cy + 26 * S), (cx - 14 * S, cy + 26 * S)], fill=(62, 54, 56), width=2 * S); d.rectangle([cx + 14 * S, cy + 26 * S, cx + 38 * S, cy + 74 * S], fill=ink); d.rectangle([cx - 104 * S, cy + 74 * S, cx + 104 * S, cy + 78 * S], fill=cream)
    for a, b in ((-80, -62), (-52, -96), (66, -78), (92, -20), (-98, -8), (10, -104)): d.ellipse([cx + (a - 2) * S, cy + (b - 2) * S, cx + (a + 2) * S, cy + (b + 2) * S], fill=cream)
    x0 = 340 * S; mid = (x0 + fw - 40 * S) // 2; d.text((mid, 78 * S), 'HOME', font=ft(SERIF, 96), fill=cream, anchor='mm'); d.text((mid, 166 * S), 'LIGHT', font=ft(SERIF, 96), fill=cream, anchor='mm'); d.line([(x0 + 20 * S, 226 * S), (fw - 60 * S, 226 * S)], fill=cream, width=3 * S); d.text((mid, 258 * S), 'SAFETY MATCHES', font=ft(SANS, 34), fill=cream, anchor='mm'); d.text((mid, 306 * S), 'AVERAGE CONTENTS 40', font=ft(SANS, 20), fill=cream, anchor='mm'); d.text((mid, 338 * S), 'Keep one by the bed.', font=ft(SERIF, 24), fill=cream, anchor='mm')
    d.rectangle([0, fh, fw, H], fill=(206, 184, 132)); [d.text((fw // 2, fh + (90 + 52 * i) * S), t, font=ft(SANS, 24), fill=red, anchor='mm') for i, t in enumerate(('STRIKE GENTLY, AWAY FROM THE BODY', 'CLOSE BOX BEFORE STRIKING', 'KEEP DRY AND AWAY FROM CHILDREN', 'MADE FROM ASPEN'))]
    a = np.asarray(im.resize((1024, 768), Image.LANCZOS), float) / 255; h, w = a.shape[:2]; y, x = np.mgrid[0:h, 0:w].astype(float); B.R = np.random.RandomState(206); f, g = fbm(h, w, 120, 160, 3), fbm(h, w, 6, 8, 5)
    strip = (x >= 768) & (x < 896); dots = .5 + .5 * np.sin(x * 1.05) * np.sin(y * 1.05); a = np.where(strip[..., None], np.where((np.abs(x - 832) < 50)[..., None], (np.array([.185, .095, .085]) * (.7 + .6 * dots)[..., None]), np.array([.59, .15, .10])), a); use = scratches(h, w, 90, 40, 260, 1.57, .10); a = np.where((strip & (np.abs(x - 832) < 50))[..., None], mix(a, col(.52, .42, .36), use * .7), a)
    a = a * (.86 + .18 * f)[..., None]; ed = np.minimum.reduce([np.where(x < 768, np.minimum(x, 767 - x), 99), np.where(x < 768, np.minimum(y % 384, 383 - y % 384), 99)]); a = mix(a, col(.70, .60, .46), step(7, 1, ed + 6 * f) * .7); a = mix(a, a * col(.8, .7, .55), step(.55, .8, g) * .5); save('matchbox', a, f * 1.2 - use * 1.5 + dots * strip, np.where(strip, .95, .72), 0, None, .6)

def cellar_brick():
    """1.35 m of basement wall: brick that was whitewashed once, and has been coming off in flakes since."""
    B.R = r = np.random.RandomState(208); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float); f, g, a, d = fbm(h, w, 90, 90, 4), fbm(h, w, 26, 26, 4), fbm(h, w, 4, 4, 6), fbm(h, w, 9, 11, 5); bh, bl = 1024 / 18., 1024 / 6.
    yy = y + 3 * (g - .5); j = np.floor(yy / bh).astype(int) % 18; xx = x + 5 * (d - .5) + (j % 2) * bl / 2; i = np.floor(xx / bl).astype(int) % 6; u, v = xx % bl, yy % bh; e = np.minimum(np.minimum(u, bl - u), np.minimum(v, bh - v)) + 5 * (f - .5) + 4 * (g - .5); q = r.rand(18, 6)[j, i]; k = r.rand(18, 6)[j, i]
    brick = step(4.5, 9., e); c = mix(np.ones((h, w, 3)) * col(.36, .33, .28) * (.7 + .6 * f)[..., None], (col(.330, .172, .128) * (.62 + .70 * q)[..., None]) * (.62 + .75 * f)[..., None], brick); hgt = brick * (9 + 5 * k) + f * 3 + g * 3
    on = a * 1.25 + .34 * (d - .5) + .22 * (f - .5) + .10 * (k - .5) - .10 * (1 - brick); lime = step(.545, .575, on); rim = step(.500, .545, on) * (1 - lime); c = mix(c, c * .62 + col(.10, .09, .07), rim * .55); wash = col(.640, .620, .560) * (.80 + .30 * g + .12 * f)[..., None]; c = mix(c, wash, lime); hgt = hgt * (1 - .45 * lime) + lime * 4.5
    damp = step(.52, .76, fbm(h, w, 2, 5, 5) + .10 * (d - .5)); c = c * (1 - .42 * damp)[..., None] * mix(np.ones((h, w, 3)), col(1.0, .97, .84), damp); black = step(.62, .80, fbm(h, w, 40, 40, 3) * .5 + damp * .32 + a * .1); c = mix(c, col(.050, .052, .042), black * .75); cr = scratches(h, w, 22, 60, 260); c = c * (1 - .35 * cr * lime)[..., None]
    save('cellar_brick', c, hgt, cl(.93 - .30 * damp + .05 * f), 0, None, .85)

def cellar_flags():
    """2 m of flagstones, worn hollow, with damp in the joints."""
    B.R = r = np.random.RandomState(209); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float); f, g, a, d = fbm(h, w, 80, 80, 4), fbm(h, w, 20, 20, 4), fbm(h, w, 5, 5, 6), fbm(h, w, 10, 10, 4); rows = [0, 210, 470, 640, 880, 1024]; e = np.full((h, w), 1e3); q = np.zeros((h, w)); xx = x + 12 * (d - .5); yy = (y + 10 * (g - .5)) % h
    for n, (t, b) in enumerate(zip(rows, rows[1:])):
        cuts = np.sort((np.arange(4 - n % 2) + r.uniform(-.18, .18, 4 - n % 2) + .5 * (n % 2)) / (4 - n % 2) * w) % w; cuts.sort(); m = (yy >= t) & (yy < b); dx = np.min([np.abs((xx - c + w / 2) % w - w / 2) for c in cuts], 0); idx = np.searchsorted(cuts, (xx % w).ravel()).reshape(h, w) % len(cuts); e = np.where(m, np.minimum(dx, np.minimum(yy - t, b - yy)), e); q = np.where(m, r.rand(len(cuts))[idx], q)
    e = e + 9 * (f - .5) + 6 * (g - .5); s = step(3., 11., e); c = mix(np.ones((h, w, 3)) * col(.060, .055, .045), col(.330, .315, .275) * (.66 + .55 * q)[..., None] * (.62 + .42 * f + .42 * a)[..., None], s); wet = step(.50, .72, fbm(h, w, 3, 3, 5) + .22 * (1 - step(0, 40, e))); c = c * (1 - .50 * wet)[..., None]; coal = step(.60, .74, f * .5 + fbm(h, w, 6, 6, 4) * .5); c = mix(c, col(.040, .038, .036), coal * .8)
    save('cellar_flags', c, s * 13 + step(8, 60, e) * 4 + f * 2.4 + a * 9 + q * 3, cl(.88 - .52 * wet + .08 * f), 0, None, 1.2)

def print_():
    """The picture over the chest of drawers: a lane in the evening, going away between hedges."""
    B.R = np.random.RandomState(207); h, w = 384, 512; y, x = np.mgrid[0:h, 0:w].astype(float); f, g = fbm(h, w, 8, 10, 6), fbm(h, w, 60, 40, 3); hz = 170 + 16 * np.sin(x / 90.) + 14 * (f - .5); sky = mix(np.ones((h, w, 3)) * col(.36, .40, .44), col(.74, .60, .42), cl(y / 190) ** 1.6); sky = mix(sky, col(.80, .72, .58), step(.55, .8, fbm(h, w, 4, 7, 5)) * .5)
    land = np.ones((h, w, 3)) * col(.20, .22, .13) * (.6 + .9 * f)[..., None]; c = np.where((y > hz)[..., None], land, sky); t = cl((y - 178) / 206); mid = 268 - 46 * np.sin(t * 2.4) * (1 - t); road = np.abs(x - mid) < 5 + 112 * t ** 1.3; c = np.where((road & (y > 178))[..., None], col(.52, .44, .32) * (.7 + .6 * g)[..., None], c)
    for tx, ty, s in ((110, 196, 74), (398, 190, 62), (330, 182, 30), (196, 184, 26)): dd = np.hypot((x - tx) / s, (y - ty + s * .95) / (s * .9)) + .35 * (g - .5) + .3 * (f - .5); c = mix(c, col(.105, .125, .075) * (.6 + .9 * g)[..., None], step(.82, .70, dd)); c = mix(c, col(.10, .07, .05), step(4, 2, np.abs(x - tx)) * (y > ty - s * .6) * (y < ty + 12))
    c = c * (.78 + .3 * g)[..., None] * col(1.0, .93, .78); save('print', c, g * 2, np.full((h, w), .5), 0, None, .4)

if __name__ == '__main__':
    for k in sys.argv[1:] or ('bedpaper', 'quilt', 'drape', 'walnut', 'carpet', 'matchbox', 'print', 'cellar_brick', 'cellar_flags'): globals()['print_' if k == 'print' else k]()
