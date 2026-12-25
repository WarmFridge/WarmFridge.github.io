#!/usr/bin/env python3
"""Paints the surfaces in "Slack Water".

Usage: python3 tools/build_water_textures.py [rock rust hull rope radio arm sea]
"""
import sys
import numpy as np
import build_morgue_textures as B
from build_morgue_textures import *

def rock():
    """8 m of wet basalt with silt in the cracks, tileable."""
    B.R = np.random.RandomState(61); h = w = 1024
    a, b, c_, f = fbm(h, w, 4, 4, 7), fbm(h, w, 9, 7, 6), fbm(h, w, 22, 18, 5), fbm(h, w, 120, 120, 3)
    warp = lambda s: map_coordinates(s, [(np.mgrid[0:h, 0:w][0] + 60 * (a - .5)) % h, (np.mgrid[0:h, 0:w][1] + 60 * (b - .5)) % w], order=1, mode='grid-wrap')
    crack = np.minimum.reduce([np.abs(warp(fbm(h, w, 5, 7, 4)) - .5) * 9, np.abs(warp(fbm(h, w, 11, 9, 4)) - .5) * 14, np.abs(warp(fbm(h, w, 24, 24, 3)) - .5) * 26]); crack = step(.0, .34, crack)
    hgt = 9 * a + 6 * b + 3.6 * c_ + 1.4 * f + 3.2 * crack
    c = mix(col(.175, .185, .180), col(.285, .275, .245), step(.3, .8, b)) * (.70 + .55 * c_)[..., None]; c = mix(c, col(.40, .385, .33), step(.55, .85, a) * step(.4, .7, f) * .5)
    c = mix(c, col(.30, .16, .11), step(.68, .78, fbm(h, w, 14, 14, 4)) * .5); c = mix(c, col(.42, .40, .34), step(.80, .90, fbm(h, w, 60, 60, 2)) * .5)         # encrusting life
    c = c * (.30 + .70 * crack)[..., None]
    save('rock', c, hgt, cl(.72 + .2 * f), 0, cl(.4 + .6 * crack), .55)

def rust():
    """4 m of ship's plate after eighty years on the bottom: welds, blisters, and rust hanging in icicles."""
    B.R = np.random.RandomState(62); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float)
    a, b, f, m = fbm(h, w, 5, 5, 6), fbm(h, w, 18, 18, 5), fbm(h, w, 100, 100, 3), fbm(h, w, 40, 40, 4)
    run = cl(drips(h, w, 170, 0, .1, .6, 7) + drips(h, w, 120, .45, .1, .5, 5)); blister = step(.62, .74, b)
    seam = np.minimum(np.abs(y - 256 + 3 * (m - .5)), np.abs(y - 768)); weld = np.exp(-(seam / 5) ** 2) ; seam2 = np.minimum(np.abs(x - 340), np.abs(x - 850)); weld = np.maximum(weld, np.exp(-(seam2 / 4) ** 2))
    riv = np.exp(-((((x % 32) - 16) ** 2 + (seam - 15) ** 2) / 14)); paint = step(.60, .68, a + .12 * (f - .5)) * (1 - blister)
    c = mix(col(.235, .110, .055), col(.360, .185, .080), b) * (.65 + .65 * f)[..., None]; c = mix(c, col(.115, .070, .050), step(.5, .8, m) * .6); c = mix(c, col(.150, .165, .160) * (.7 + .5 * f)[..., None], paint * .8)
    c = mix(c, col(.42, .22, .085), run * .6); c = mix(c, col(.42, .41, .36), step(.70, .84, fbm(h, w, 30, 30, 4)) * .55)
    save('rust', c, 4 * b + 2.4 * f + blister * 5 + run * 4 + weld * 5 + riv * 5 - paint * 1.2, cl(.86 - .2 * paint), 0, None, .5)

def hull():
    """Painted boards, eight side by side like planks.png. White once, blue under it, then wood."""
    B.R = np.random.RandomState(63); h = w = 1024; n = 8; pw = w // n; y, x = np.mgrid[0:h, 0:w].astype(float); u = (x % pw) / pw
    wood = np.asarray(Image.open(os.path.join(ART, 'planks_a.png')).convert('RGB'), float) / 255; f, g, b = fbm(h, w, 90, 90, 3), fbm(h, w, 6, 220, 3), fbm(h, w, 7, 11, 6)
    chip = step(.60, .635, b * .75 + g * .35 - .02 + .16 * step(.10, .0, np.minimum(u, 1 - u))); blue = step(.55, .60, b * .75 + g * .35 - .02 + .16 * step(.10, .0, np.minimum(u, 1 - u)))
    c = col(.660, .670, .640) * (.86 + .16 * f)[..., None]; c = mix(c, col(.52, .47, .36), step(.45, .85, fbm(h, w, 5, 5, 5)) * .35); c = mix(c, col(.150, .270, .330) * (.8 + .4 * f)[..., None], blue); c = mix(c, wood * 1.15, chip)
    ck = gaussian_filter(cracks(h, w, 60, 9), .5); c = mix(c, col(.22, .21, .19), cl(ck * .9) * (1 - chip)); gap = step(.030, .008, np.minimum(u, 1 - u)); c = mix(c, col(.05, .05, .045), gap)
    lip = np.abs(gaussian_filter(chip, 1) - gaussian_filter(chip, 3)); save('hull', c * (1 - cl(lip * 1.4) * .5)[..., None], step(0, .09, np.minimum(u, 1 - u)) * 5 + (1 - chip) * 2.2 + (1 - blue) * .9 + g * chip * 2 - ck * 1.5, cl(.52 + .32 * chip + .1 * f), 0, None, .55)

def rope():
    """Three-strand rope: u goes round it, v along it."""
    B.R = np.random.RandomState(64); h = w = 256; y, x = np.mgrid[0:h, 0:w].astype(float); p = (x / w * 3 + y / h * 3) % 1; r = np.sqrt(cl(1 - ((p - .5) * 2) ** 2)); f = fbm(h, w, 40, 40, 3); th = .5 + .5 * np.sin((x / w * 3 - y / h * 14) * 2 * np.pi * 2)
    c = col(.52, .44, .30) * (.45 + .50 * r + .22 * f)[..., None]; save('rope', mix(c, col(.20, .22, .16), step(.55, .8, fbm(h, w, 5, 5, 4)) * .4), r * 14 + th * 2.0 + f, cl(.9 - .1 * r), 0, cl(.3 + .7 * r), .5)

def radio():
    """Front of a handheld VHF set. 512 x 1024."""
    B.R = np.random.RandomState(65); W, H = 512, 1024; im = Image.new('RGB', (W, H), (30, 32, 33)); d = ImageDraw.Draw(im)
    fnt = lambda s: ImageFont.truetype([p for p in ('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf', '/usr/share/fonts/truetype/crosextra/Carlito-Bold.ttf') if os.path.exists(p)][0], s)
    d.rounded_rectangle([56, 60, W - 56, 300], 22, fill=(12, 13, 13)); d.rounded_rectangle([84, 88, W - 84, 272], 8, fill=(176, 116, 38)); d.text((112, 86), '16', font=fnt(150), fill=(40, 22, 6)); d.text((318, 104), 'CH', font=fnt(38), fill=(60, 34, 10)); d.text((318, 160), '25W', font=fnt(34), fill=(60, 34, 10)); d.text((318, 214), 'USA', font=fnt(30), fill=(60, 34, 10))
    for i in range(3): d.rounded_rectangle([64 + i * 136, 336, 176 + i * 136, 392], 14, fill=(52, 55, 56)); d.text((92 + i * 136, 346), ('SQ', 'WX', '16')[i], font=fnt(32), fill=(190, 190, 184) if i < 2 else (214, 70, 50))
    for r in range(13):
        for q in range(12): d.rounded_rectangle([72 + q * 31, 460 + r * 34, 72 + q * 31 + 21, 460 + r * 34 + 17], 6, fill=(6, 6, 7))
    d.text((150, 922), 'SEABRITE', font=fnt(42), fill=(150, 152, 148)); a = np.asarray(im, float) / 255; f, s = fbm(H, W, 90, 60, 3), scratches(H, W, 90, 10, 120, None, 1, .5)
    c = a * (.85 + .25 * f)[..., None]; c = mix(c, col(.40, .40, .38), cl(s) * .35); c = mix(c, col(.55, .54, .50), step(.62, .85, fbm(H, W, 9, 6, 5)) * .14); hgt = gaussian_filter(a.mean(-1), 1.2) * 9 + f * .5
    c[88:272, 84:W - 84] = a[88:272, 84:W - 84]; save('radio', c, hgt, cl(.55 + .2 * f), 0, None, .4)

def arm():
    """Left half: skin. Right half: the suckers, rim on the right."""
    B.R = np.random.RandomState(66); h = w = 512; y, x = np.mgrid[0:h, 0:w].astype(float); u = x / w; a, f, s = fbm(h, w, 5, 5, 5), fbm(h, w, 70, 70, 3), fbm(h, w, 26, 26, 3)
    c = col(.40, .125, .095) * (.6 + .8 * a)[..., None]; c = mix(c, col(.20, .035, .03), step(.58, .72, s) * .75); under = np.exp(-(((u * 2) - .5) / .17) ** 2); c = mix(c, col(.66, .46, .40) * (.8 + .4 * f)[..., None], under * .85)
    v = cl((u - .5) * 2); k = mix(col(.60, .40, .34), col(.80, .70, .62), v) * (.8 + .35 * f)[..., None]; k = mix(k, col(.24, .06, .05), step(.16, .02, v)); teeth = (np.sin(y / h * 2 * np.pi * 26) > .2) * step(.60, .70, v) * step(.86, .80, v); k = mix(k, col(.46, .33, .18), teeth * .9)
    save('arm', np.where((u < .5)[..., None], c, k), f * 2 + s * 2 + teeth * 4, cl(.34 + .2 * f), 0, None, .5)

def sea():
    """Tileable: r and g are the slope of small waves, b is their height, a is a softer cloud noise."""
    B.R = np.random.RandomState(67); h = w = 512; f = np.fft.fftfreq(h) * h; X, Y = np.meshgrid(f, f); k = np.maximum(np.hypot(X, Y), 1); an = np.arctan2(Y, X)
    amp = np.exp(-(3.2 / k) ** 2) * k ** -1.9 * (.35 + .65 * np.abs(np.cos(an - 1.1)) ** 1.5) * np.exp(-(k / 150) ** 2); z = np.real(np.fft.ifft2(np.fft.fft2(B.R.randn(h, w)) * amp)); z = (z - z.mean()) / z.std()
    gx = (np.roll(z, -1, 1) - np.roll(z, 1, 1)); gy = (np.roll(z, -1, 0) - np.roll(z, 1, 0)); s = max(np.abs(gx).max(), np.abs(gy).max()) * .75
    c = fbm(h, w, 4, 4, 7); c = (c - c.min()) / (c.max() - c.min()); im = np.stack([cl(.5 + .5 * gx / s), cl(.5 + .5 * gy / s), cl(.5 + z * .17), c], -1); Image.fromarray(np.round(im * 255).astype(np.uint8), 'RGBA').save(os.path.join(ART, 'sea.png'), optimize=True); print('sea', im.shape)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['rock', 'rust', 'hull', 'rope', 'radio', 'arm', 'sea']: globals()[k]()
