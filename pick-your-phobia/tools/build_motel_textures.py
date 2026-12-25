#!/usr/bin/env python3
"""Paints the surfaces in "No Vacancy": a kitchenette and a bathroom that nobody has cleaned in years.

Usage: python3 tools/build_motel_textures.py [paper under lino formica tiles mosaic stain curtain mdoor enamel sign clothes]
"""
import sys
import numpy as np
import build_morgue_textures as B
from build_morgue_textures import *
FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'

def dirt(c, h, w, grease=.6, seed_cells=(4, 4)):
    """Years of cooking: a brown film, thick in places, with runs in it."""
    a, f = fbm(h, w, *seed_cells, 6), fbm(h, w, 70, 70, 3); c = mix(c, c * col(.72, .58, .36), cl(.35 + .8 * a) * grease); c = mix(c, col(.13, .090, .045), step(.55, .85, a) * grease * .6); return c * (.90 + .2 * f)[..., None]

def petals(x, y, r, n=8):
    """A 1970s flower: distance to the edge of its petals, negative inside."""
    d, a = np.hypot(x, y), np.arctan2(y, x); return d - r * (.62 + .38 * np.abs(np.cos(a * n / 2)) ** .6)

def paper():
    """1.2 m of brown and orange wallpaper, tileable. Bubbled, stained, and coming away at the joins."""
    B.R = r = np.random.RandomState(101); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float); P = 256; c = np.ones((h, w, 3)) * col(.545, .455, .290)
    for ox, oy in ((0, 0), (P / 2, P / 2)):
        u, v = (x - ox) % P - P / 2, (y - oy) % P - P / 2; e = lambda s, n=8: step(1.2, -1.2, petals(u, v, s, n))
        c = mix(c, col(.330, .165, .070), e(104)); c = mix(c, col(.640, .300, .075), e(88)); c = mix(c, col(.330, .165, .070), e(58, 8)); c = mix(c, col(.585, .480, .240), e(48, 8)); c = mix(c, col(.270, .225, .085), step(1, -1, np.hypot(u, v) - 15))
    f, a, bub = fbm(h, w, 120, 120, 3), fbm(h, w, 5, 5, 6), fbm(h, w, 7, 9, 4); c = mix(c, c.mean(-1, keepdims=True) * col(1.05, .98, .80), np.full((h, w), .22)); c = c * (.86 + .22 * f)[..., None]
    c = dirt(c, h, w, .75, (3, 3)); run = drips(h, w, 34, 0, .25, 1., 7); c = mix(c, col(.17, .105, .045), cl(run * .75)); st = fbm(h, w, 3, 3, 6); ring = np.exp(-((st - .63) / .013) ** 2); c = mix(c, col(.20, .115, .045), ring * .8 + step(.62, .72, st) * .35)
    seam = np.minimum(x % 512, 512 - x % 512); lift = step(7, 0, seam) * step(.45, .6, fbm(h, w, 14, 3, 4)); c = mix(c, col(.11, .075, .04), step(2.2, .8, seam) * .8); c = mix(c, col(.70, .63, .48), lift * step(1.5, 3., seam) * .5)
    save('paper70', c, bub * 26 + f * .9 + lift * 4 + step(.5, .7, a) * 2, cl(.72 - .25 * step(.5, .85, a) + .12 * f), 0, None, .5)

def under():
    """What is under it, 0.6 m by 1.1 m: older paper, then plaster, then a hole. Alpha is the wall, clear is the hole."""
    B.R = r = np.random.RandomState(102); H, W = 1126, 614; y, x = np.mgrid[0:H, 0:W].astype(float); P = 102
    c = np.ones((H, W, 3)) * col(.44, .47, .36); u, v = (x + (y // P % 2) * P / 2) % P - P / 2, y % P - P / 2; c = mix(c, col(.42, .16, .15), step(1, -1, petals(u, v - 8, 21, 5))); c = mix(c, col(.17, .25, .12), step(1.5, 0, np.abs(u - 10 * np.sin(v / 16)) - 1.5) * (v > 2) + step(1, -1, np.hypot((u - 14) / 1.7, v - 24) - 7)); c = c * (.82 + .3 * fbm(H, W, 90, 50, 3))[..., None]
    d = np.hypot((x - W * .50) / (W * .50), (y - H * .50) / (H * .46)); n = fbm(H, W, 11, 6, 6); n2 = fbm(H, W, 40, 22, 4); e = d + (n - .5) * .62 + (n2 - .5) * .12
    c = mix(c, col(.215, .125, .050), step(1.25, .55, e) * .85); c = mix(c, col(.10, .060, .028), step(.98, .62, e) * .8)                      # soaked brown round it
    pl = step(.60, .575, e); c = mix(c, col(.52, .47, .38) * (.55 + .6 * n2)[..., None], pl); lip = np.exp(-((e - .588) / .010) ** 2); c = mix(c, col(.72, .67, .54), lip * .8); c = mix(c, col(.09, .055, .03), step(.50, .40, e) * .85); hole = step(.395, .385, e)
    dots = gaussian_filter((r.rand(H, W) < .0016 * (1 + 8 * step(1.2, .5, d))).astype(float), 1.0); c = mix(c, col(.045, .028, .015), cl(dots * 9)); glue = scratches(H, W, 200, 30, 200, 1.4, .1, 1.); c = mix(c, col(.62, .56, .42), cl(glue) * .20)
    a = 1 - hole; c = c * (.35 + .65 * cl((e - .38) / .10))[..., None]; hg = -pl * 5 - step(.50, .40, e) * 5 + n2 * 3 + lip * 3; gx = (np.roll(hg, -1, 1) - np.roll(hg, 1, 1)) * .5; gy = (np.roll(hg, -1, 0) - np.roll(hg, 1, 0)) * .5; nn = np.stack([-gx, gy, np.ones_like(gx)], -1); nn /= np.linalg.norm(nn, axis=-1, keepdims=True)
    q = lambda n, z: Image.fromarray(np.round(cl(z) * 255).astype(np.uint8)).resize((512, 1024), Image.LANCZOS).save(os.path.join(ART, n), optimize=True); q('under_a.png', np.dstack([c, a])); q('under_n.png', nn * .5 + .5); print('under')

def lino():
    """1.2 m of kitchen lino: squares, worn through by the sink, sticky everywhere."""
    B.R = r = np.random.RandomState(103); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float); T = 256; k = ((x // T + y // T) % 2); c = mix(col(.40, .345, .235) * np.ones((h, w, 1)), col(.215, .120, .070) * np.ones((h, w, 1)), k); m = fbm(h, w, 30, 30, 4); c = c * (.78 + .4 * m)[..., None]
    e = np.minimum(np.minimum(x % T, T - x % T), np.minimum(y % T, T - y % T)); c = mix(c, col(.04, .03, .02), step(3, 1, e) * .9); worn = step(.60, .66, fbm(h, w, 4, 4, 6)); c = mix(c, col(.20, .17, .13) * (.7 + .6 * m)[..., None], worn); lip = cl(np.abs(gaussian_filter(worn, 1) - gaussian_filter(worn, 3)) * 4); c = mix(c, col(.05, .035, .02), lip); c = dirt(c, h, w, .8, (5, 5))
    cr = (r.rand(h, w) < .0011).astype(float); cr = cl(gaussian_filter(cr, 1.3) * 8); c = mix(c, col(.42, .30, .15), cr * .7); sc = scratches(h, w, 300, 8, 90); save('lino', c, -worn * 4 + m + cr * 3 - sc, cl(.44 + .35 * worn + .3 * fbm(h, w, 6, 6, 4) - .1), 0, None, .5)

def formica():
    """Worktop and cupboard fronts, 1 m."""
    B.R = np.random.RandomState(104); h = w = 512; f, s = fbm(h, w, 200, 200, 2), fbm(h, w, 60, 60, 3); c = col(.52, .47, .36) * (.80 + .3 * f)[..., None]; c = mix(c, col(.30, .22, .13), step(.66, .72, f) * .7); c = mix(c, col(.66, .62, .52), step(.70, .76, s) * .4); c = dirt(c, h, w, .8, (3, 3)); burn = fbm(h, w, 4, 4, 4); c = mix(c, col(.08, .05, .03), step(.80, .95, burn) * .55); sc = scratches(h, w, 260, 10, 120); c = mix(c, col(.62, .57, .45), cl(sc) * .3); save('formica', c, f * .6 - sc * 2, cl(.36 + .3 * fbm(h, w, 5, 5, 5) + .2 * sc), 0, None, .5)

def grid(h, w, ty, tx, gap, r, stag=0.):
    y, x = np.mgrid[0:h, 0:w].astype(float); row = np.floor(y / ty); u = (x + (row % 2) * stag * tx) % w; cx = np.floor(u / tx); e = np.minimum(np.minimum(u % tx, tx - u % tx), np.minimum(y % ty, ty - y % ty)); rnd = r.rand(256, 256); return e, rnd[(row % 256).astype(int), (cx % 256).astype(int)]

def tiles():
    """1.2 m of bathroom wall: 15 cm tiles in a green that was fashionable once, black in the joints."""
    B.R = r = np.random.RandomState(105); h = w = 1024; e, t = grid(h, w, 128, 128, 3, r); a, f, m = fbm(h, w, 4, 4, 6), fbm(h, w, 90, 90, 3), fbm(h, w, 14, 14, 6); y = np.mgrid[0:h, 0:w][0] / h
    c = col(.395, .500, .425) * (.84 + .22 * t + .06 * f)[..., None]; ck = gaussian_filter(cracks(h, w, 16, 24), .6) * (t > .5); c = mix(c, col(.08, .08, .06), cl(ck * 1.7)); gone = t > .975; g = step(4.2, 2.2, e); c = mix(c, col(.32, .28, .21) * (.6 + .7 * f)[..., None], gone * (1 - g))
    c = mix(c, col(.17, .15, .11), g); mould = step(.50, .75, m * .6 + a * .5) ; c = mix(c, col(.030, .036, .026), cl(gaussian_filter(g, 2.4) * 1.3) * mould * .95 + step(.72, .84, m) * mould * .65); run = drips(h, w, 60, 0, .1, .9, 5); c = mix(c, col(.30, .17, .070), cl(run * .60)); c = dirt(c, h, w, .42, (4, 4))
    save('tiles', c, step(1.5, 6, e) * 4 * (1 - gone) - ck * 2, cl(.20 + .6 * g + .35 * step(.45, .8, a) + .5 * gone), 0, cl(.5 + .5 * step(0, 7, e)), .55)

def mosaic():
    """0.8 m of bathroom floor: 5 cm squares, wet, with hair in it."""
    B.R = r = np.random.RandomState(106); h = w = 1024; e, t = grid(h, w, 64, 64, 2, r); a, f, m = fbm(h, w, 4, 4, 6), fbm(h, w, 100, 100, 3), fbm(h, w, 16, 16, 5); c = np.where((t > .82)[..., None], col(.13, .20, .19), col(.42, .43, .38)) * (.8 + .3 * t + .1 * f)[..., None]; g = step(3.6, 1.8, e); c = mix(c, col(.075, .065, .045), g); c = mix(c, col(.035, .034, .022), step(.5, .85, m * .5 + a * .6) * .75); c = dirt(c, h, w, .65, (3, 3))
    im = Image.new('L', (w * 2, h * 2)); d = ImageDraw.Draw(im)
    for _ in range(46):
        p = r.rand(2) * w * 2; an = r.rand() * 6.3; pts = [tuple(p)]
        for _ in range(60): an += r.randn() * .16; p = p + 9 * np.array([np.cos(an), np.sin(an)]); pts.append(tuple(p))
        d.line(pts, fill=230, width=2)
    hair = np.asarray(im.resize((w, h), Image.LANCZOS), float) / 255; c = mix(c, col(.03, .02, .012), cl(hair) * .85); wet = step(.48, .60, fbm(h, w, 4, 4, 4)); save('mosaic', c * (1 - .35 * wet)[..., None], step(1, 5, e) * 3 * (1 - .7 * wet) + hair * 2, cl(.62 - .50 * wet + .2 * g * (1 - wet)), 0, None, .5)

def stain():
    """2.4 m of ceiling. Something has been leaking up there, right in the middle."""
    B.R = np.random.RandomState(107); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float); f, m, a = fbm(h, w, 170, 170, 2), fbm(h, w, 40, 40, 3), fbm(h, w, 5, 5, 6); c = col(.50, .465, .375) * (.76 + .2 * f + .14 * m)[..., None]; d = np.hypot(x - 512, y - 512) / 330 + (a - .5) * .95
    for q, s, g in ((1.0, .022, .75), (.80, .030, .5), (.58, .020, .6), (.34, .05, .5)): c = mix(c, col(.225, .125, .045), np.exp(-((d - q) / s) ** 2) * g)
    c = mix(c, col(.330, .215, .095), step(1.02, .30, d) * .72); c = mix(c, col(.060, .042, .024), step(.42, .05, d) * .75); ck = gaussian_filter(cracks(h, w, 14, 50), .7) * step(1.7, .4, d); c = mix(c, col(.07, .045, .025), cl(ck * 1.8)); c = dirt(c, h, w, .4, (3, 3)); save('stain', c, f * 3 + m * 3 - ck * 5 + step(.7, .2, d) * 14, .92, 0, None, .45)

def curtain():
    """Shower curtain, 1 m by 1.9 m. Once it had fish on it."""
    B.R = r = np.random.RandomState(108); H, W = 1024, 512; y, x = np.mgrid[0:H, 0:W].astype(float); c = np.ones((H, W, 3)) * col(.60, .61, .52); P = 128
    for oy, ox, s in ((0, 0, 1), (64, 64, -1)):
        u, v = ((x - ox) % P - 64) * s, (y - oy) % P - 64; body = (u / 27) ** 2 + (v / 12) ** 2 - 1; tail = np.maximum(np.abs(v) - (u - 20) * .75, u - 42); fish = np.minimum(body, np.maximum(tail / 6, (20 - u) / 10)); c = mix(c, col(.19, .36, .40), step(.12, -.12, fish) * .85); c = mix(c, col(.60, .61, .52), step(1, -.5, np.hypot(u + 15, v + 2) - 2.4))
    a, m = fbm(H, W, 8, 4, 6), fbm(H, W, 44, 22, 4); up = y / H; c = dirt(c, H, W, .6, (4, 2)); scum = step(.62, .98, up + (a - .5) * .45); c = mix(c, col(.44, .31, .15), scum * .6); c = mix(c, col(.030, .034, .022), step(.52, .70, m * .75 + scum * .42) * step(.45, .85, up + (a - .5) * .3) * .92); save('curtain', c, m * 1.5, cl(.42 + .4 * scum), 0, None, .5)

def mdoor():
    """The bathroom door, 0.72 m by 2.02 m: cream gloss paint, kicked at the bottom, black round the handle."""
    B.R = r = np.random.RandomState(109); H, W = 1024, 384; y, x = np.mgrid[0:H, 0:W].astype(float); u, v = x / W, y / H; a, f, s = fbm(H, W, 12, 5, 6), fbm(H, W, 120, 45, 3), scratches(H, W, 260, 6, 90); c = col(.60, .545, .41) * (.86 + .2 * f)[..., None]; hg = np.zeros((H, W))
    for y0, y1 in ((.07, .44), (.54, .92)): e = np.minimum(np.minimum(u - .16, .84 - u) * W, np.minimum(v - y0, y1 - v) * H); hg += step(-7, 5, e) * -9 + step(20, 44, e) * 6; c = c * (1 - .45 * np.exp(-((e + 1) / 5) ** 2) - .2 * np.exp(-((e - 30) / 9) ** 2))[..., None]
    edge = np.minimum(np.minimum(u, 1 - u) * W, np.minimum(v, 1 - v) * H); hn = np.exp(-(((u - .10) / .13) ** 2 + ((v - .485) / .06) ** 2)); chip = step(.70, .725, a * .55 + fbm(H, W, 30, 12, 4) * .42 + .17 * step(26, 2, edge) + .15 * step(.84, 1, v) + .14 * hn); c = mix(c, col(.17, .11, .065) * (.6 + .8 * f)[..., None], chip); c = dirt(c, H, W, .65, (5, 2)); hand = np.exp(-(((u - .13) / .16) ** 2 + ((v - .485) / .075) ** 2)); c = mix(c, col(.075, .055, .035), cl(hand * 1.1 * (.5 + a)) * .85); c = mix(c, col(.12, .09, .06), step(.86, 1.02, v + (a - .5) * .14) * .75); c = mix(c, col(.10, .08, .06), cl(s) * .35); save('mdoor', c, hg - chip * 2.5 + f - s, cl(.34 + .35 * chip + .25 * step(.4, .8, a)), 0, None, .5)

def enamel():
    """Dirt for white things: the fridge, the toilet, the phone. Tileable, multiplied over their own colour."""
    B.R = np.random.RandomState(110); h = w = 512; a, m, f = fbm(h, w, 4, 4, 6), fbm(h, w, 16, 16, 5), fbm(h, w, 100, 100, 3); c = np.ones((h, w, 3)) * (.86 + .16 * f)[..., None]; c = mix(c, col(.60, .43, .22), step(.35, .9, a) * .75); run = drips(h, w, 26, 0, .1, .8, 5); c = mix(c, col(.34, .18, .07), cl(run * .7)); c = mix(c, col(.40, .29, .16), step(.55, .90, m) * .55); s = scratches(h, w, 140, 6, 90); c = mix(c, col(.30, .25, .19), cl(s) * .5); q = fbm(h, w, 26, 26, 4) * .8 + m * .25; chip = step(.905, .92, q); c = mix(c, col(.30, .15, .07), step(.80, .92, q) * .5); c = mix(c, col(.10, .05, .03), chip); save('enamel', c, -chip * 4 + f * .5 - s, cl(.30 + .35 * step(.4, .8, a) + .5 * chip), 0, None, .5)

def sign():
    """Out of the window: the car park, and the sign. Red channel is what is there, green is the neon, blue is the NO on its own."""
    r = np.random.RandomState(111); W, H = 1024, 768; base = Image.new('L', (W, H), 10); d = ImageDraw.Draw(base); d.rectangle([0, 520, W, H], fill=20); d.rectangle([0, 430, 330, 540], fill=26)
    for k in range(4): d.rectangle([24 + k * 78, 462, 64 + k * 78, 540], fill=15); d.rectangle([68 + k * 78, 470, 90 + k * 78, 500], fill=(70 if k == 1 else 12))
    d.rounded_rectangle([90, 560, 420, 650], 34, fill=34); d.rounded_rectangle([160, 515, 350, 590], 30, fill=28); d.ellipse([130, 620, 200, 690], fill=8); d.ellipse([320, 620, 390, 690], fill=8); d.rectangle([690, 330, 712, 760], fill=30); d.rounded_rectangle([470, 90, 940, 360], 16, fill=24)
    n = Image.new('L', (W, H)); b = Image.new('L', (W, H)); dn, db = ImageDraw.Draw(n), ImageDraw.Draw(b); F = lambda s: ImageFont.truetype(FONT, s); dn.text((705, 160), 'MOTEL', font=F(104), fill=0, stroke_width=5, stroke_fill=255, anchor='mm'); dn.text((765, 290), 'VACANCY', font=F(50), fill=0, stroke_width=4, stroke_fill=255, anchor='mm'); db.text((560, 290), 'NO', font=F(50), fill=0, stroke_width=4, stroke_fill=255, anchor='mm'); dn.rounded_rectangle([484, 104, 926, 346], 12, outline=170, width=5)
    g = lambda im: cl(np.asarray(im, float) / 255 + 1.3 * gaussian_filter(np.asarray(im, float) / 255, 9) + 1.6 * gaussian_filter(np.asarray(im, float) / 255, 40)); a = gaussian_filter(np.asarray(base, float) / 255, 1.2); Image.fromarray(np.round(np.dstack([a, g(n), g(b)]) * 255).astype(np.uint8)).resize((512, 384), Image.LANCZOS).save(os.path.join(ART, 'sign.png'), optimize=True); print('sign')

def clothes():
    """An old grey T-shirt and tracksuit bottoms, out of the oilskins from the boat."""
    for n, o, t in (('torso', 'tee', (.50, .49, .46)), ('thigh', 'joggers', (.150, .160, .185)), ('shin', 'socks', (.150, .160, .185))):
        a = np.asarray(Image.open(os.path.join(ART, n + '_a.png')).convert('RGB'), float) / 255; l = a.max(-1); l = gaussian_filter(l, 1); g = l / (np.percentile(l, 90) + .01); g = .55 + .45 * cl(g); Image.fromarray(np.round(cl(col(*t) * g[..., None]) * 255).astype(np.uint8)).save(os.path.join(ART, o + '_a.png'), optimize=True)
        for k in 'n', 'r':
            p = os.path.join(ART, f'{n}_{k}.png')
            if os.path.exists(p): im = Image.open(p); im.resize((im.width // 2, im.height // 2), Image.LANCZOS).save(os.path.join(ART, f'{o}_{k}.png'), optimize=True)
        print(o)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['paper', 'under', 'lino', 'formica', 'tiles', 'mosaic', 'stain', 'curtain', 'mdoor', 'enamel', 'sign', 'clothes']: globals()[k]()
