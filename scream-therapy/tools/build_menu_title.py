#!/usr/bin/env python3
"""The lettering in the room with the windows: the title on bare plaster where the wallpaper has come away, a name for every window, and the typed notice.
Usage: python3 tools/build_menu_title.py [title word names notice form consent]
Typefaces, all free: Old Standard TT Bold and Italic (SIL Open Font License), Special Elite (Apache License 2.0). They are read from the folder in FONTS."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter as G, zoom, distance_transform_edt as edt
from build_morgue_textures import ART, save, col, mix, step, cl

FONTS = os.environ.get('FONTS', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'fonts'))
BOLD, ITALIC, TYPED = (os.path.join(FONTS, f) for f in ('old-standard-tt-700.ttf', 'old-standard-tt-italic.ttf', 'special-elite.ttf'))

def noise(shape, cell, r):
    n = r.rand(int(shape[0] / cell) + 4, int(shape[1] / cell) + 4); z = zoom(n, cell, order=3)[:shape[0], :shape[1]]; return (z - z.mean()) / z.std()
def rough(shape, cell, r, o=4):
    s = np.zeros(shape); a = 1.
    for k in range(o):
        if cell / 2 ** k < 1.5: break
        s += a * noise(shape, cell / 2 ** k, r); a *= .55
    return s / s.std()
def line(font, text, h, squeeze=1., track=0., ss=3, ref='H'):
    """One line, with ref h pixels tall, squeezed sideways like old condensed type. Returns the ink and where the baseline is."""
    f = ImageFont.truetype(font, 600); b = f.getbbox(ref); f = ImageFont.truetype(font, int(600 * h * ss / (b[3] - b[1]))); x = 0.; pos = []
    for i, c in enumerate(text):
        pos.append(x); x += f.getlength(c) + track * h * ss
        if i + 1 < len(text): x += f.getlength(text[i:i + 2]) - f.getlength(c) - f.getlength(text[i + 1])
    pad = int(h * ss * .5); base = int(h * ss * 1.6); im = Image.new('L', (int(x) + 2 * pad, int(h * ss * 2.3)), 0); d = ImageDraw.Draw(im)
    for q, c in zip(pos, text): d.text((pad + q, base), c, font=f, fill=255, anchor='ls')
    im = im.resize((max(1, int(im.width * squeeze / ss)), int(im.height / ss)), Image.LANCZOS); a = np.asarray(im).astype(float) / 255; w = np.where(a.max(0) > .25)[0]; return a[:, max(w[0] - 4, 0):w[-1] + 5], int(base / ss)
def fit(font, text, h, wide, track=0.):
    a, _ = line(font, text, h, 1., track); return line(font, text, h, wide / a.shape[1], track)
def put(on, ink, x, y): h, w = ink.shape; on[y:y + h, x:x + w] = np.maximum(on[y:y + h, x:x + w], ink)
def worn(a, h, seed, eat=1., bold=.06):
    """Printed from old wooden type: corners gone soft, edges a little bitten, and thin places where the ink did not take."""
    r = np.random.RandomState(seed); s = h / 100.; b = G(a, 1.5 * s); n = .045 * noise(a.shape, max(7 * s, 2), r) + .035 * noise(a.shape, max(3 * s, 2), r) + .035 * noise(a.shape, max(22 * s, 2), r)
    return cl((b - .5 + bold + n * eat) * (5. / max(s, .35) ** .35) + .5)
def ink_gaps(shape, s, seed, much=1.):
    """Where the ink is thin: along the grain of the plaster, and in small bare spots."""
    r = np.random.RandomState(seed); a = rough(shape, 60 * s, r); b = rough(shape, 5 * s, r, 3); c = noise(shape, 1.6 * max(s, 1), r); return cl(step(1.15, 2.2, a + .55 * b) * .8 * much + step(1.75, 2.6, b + .5 * c) * .9 * much)

def title():
    """1.62 m by 1.30 m of wall. The paper has come off in one big piece, and somebody has printed on what was behind it."""
    W, H = 2048, 1664; px = W / 1.62; r = np.random.RandomState(5); y, x = np.mgrid[0:H, 0:W].astype(float)
    # the hole in the paper: wide, with long tears at the corners
    cx, cy = W * .5, H * .44; dx, dy = (x - cx) / (W * .435), (y - cy) / (H * .335); e = (np.abs(dx) ** 3.4 + np.abs(dy) ** 3.0) ** (1 / 3.2)
    tear = .050 * rough((H, W), 260, r) + .020 * rough((H, W), 60, r, 5); hole = step(.012, -.012, e - 1 + tear); d_in = edt(hole > .5); d_out = edt(hole <= .5)
    # the wallpaper is the same as on every other wall
    paper = np.asarray(Image.open(os.path.join(ART, 'paper_a.png')).convert('RGB')).astype(float) / 255; ph, pw = paper.shape[:2]; k = 1.2 * px / pw; big = np.asarray(Image.fromarray((paper * 255).astype(np.uint8)).resize((int(pw * k), int(ph * k)), Image.LANCZOS)).astype(float) / 255
    tile = np.tile(big, (H // big.shape[0] + 2, W // big.shape[1] + 2, 1))[:H, :W]
    plaster = rough((H, W), 420, r); fine = rough((H, W), 26, r, 4); c = mix(col(.565, .525, .455), col(.655, .615, .535), cl(.5 + .30 * plaster + .12 * fine)); stain = step(.3, 1.9, rough((H, W), 330, r) + .8 * (y / H - .2)); c = mix(c, col(.350, .285, .205), stain * .55)
    edge = step(70, 0, d_in); c = mix(c, col(.40, .345, .265), edge * .55 * cl(.6 + .4 * fine))
    glue = step(.55, 1.3, rough((H, W), 90, r) + .5 * step(260, 0, d_in)); c = mix(c, col(.70, .655, .56), glue * .30)          # scraps of backing paper that would not come away
    # cracks
    crack = np.zeros((H, W))
    for a0, b0, n in ((.30, .10, 26), (.74, .16, 22), (.62, .72, 20), (.18, .60, 16)):
        qx, qy, an = a0 * W, b0 * H, r.rand() * 6.28
        for _ in range(n * 6):
            an += r.randn() * .32; nx, ny = qx + np.cos(an) * 14, qy + np.sin(an) * 14; t = np.linspace(0, 1, 16)
            for u in t: i, j = int(qy + (ny - qy) * u), int(qx + (nx - qx) * u); 0 <= i < H and 0 <= j < W and crack.__setitem__((i, j), 1.)
            qx, qy = nx, ny
    crack = cl(G(crack, 1.1) * 3.2); c = c * (1 - .55 * crack[..., None])
    # the title, set to one width like a playbill
    ink = np.zeros((H, W)); wide = int(1.195 * px); h1, h2 = int(.262 * px), int(.187 * px); top = int(H * .228)
    a, b = fit(BOLD, 'SCREAM', h1, wide, .035); put(ink, worn(a, h1, 3, 1.), int(cx - a.shape[1] / 2), top + h1 - b); a, b = fit(BOLD, 'THERAPY', h2, wide, .045); put(ink, worn(a, h2, 8, 1.), int(cx - a.shape[1] / 2), top + h1 + int(.066 * px) + h2 - b)
    ink *= hole; thin = ink_gaps((H, W), px / 1000., 21); body = ink * (1 - .85 * thin); red = mix(col(.50, .022, .030), col(.36, .012, .020), cl(.5 + .5 * rough((H, W), 120, r)))
    soak = G(ink, 7) * hole * .20; c = mix(c, col(.42, .16, .12), soak); c = mix(c, red, body * .97)
    under = step(46, 0, d_in) * .45; c = c * (1 - under[..., None] * step(0, 46, 46 - d_in)[..., None] * .6)                      # shadow of the paper's edge
    torn = step(26 + 9 * rough((H, W), 40, r), 6, d_out) * (hole < .5); full = mix(tile, col(.735, .70, .615), torn * .85)
    out = mix(full, c, hole); lift = np.exp(-d_out / 38.) * (hole < .5)
    height = .9 * G((hole < .5) * 1., 2.2) + 1.2 * G(lift, 3) + .11 * plaster + .05 * fine - .7 * crack + .16 * glue * hole + .10 * G(body, 1.2)
    # the edge of the picture has to meet the plain wall
    save('title', out, G(height, .8), k=2.6); Image.fromarray((ink * 255).astype(np.uint8)).save('/tmp/title_ink.png') if '--ink' in sys.argv else None

def word():
    """Only the letters of the title, for the black while something loads. The same type, the same worn places, nothing behind them."""
    W, H, M = 1280, 640, 480; H += 2 * M; px = 1000.; r = np.random.RandomState(5); ink = np.zeros((H, W)); wide = int(1.195 * px); h1, h2 = int(.262 * px), int(.187 * px); top = int((H - h1 - h2 - .066 * px) / 2)
    a, b = fit(BOLD, 'SCREAM', h1, wide, .035); put(ink, worn(a, h1, 3, 1.), int(W / 2 - a.shape[1] / 2), top + h1 - b); a, b = fit(BOLD, 'THERAPY', h2, wide, .045); put(ink, worn(a, h2, 8, 1.), int(W / 2 - a.shape[1] / 2), top + h1 + int(.066 * px) + h2 - b)
    ink = ink[M:-M]; H -= 2 * M; body = ink * (1 - .80 * ink_gaps((H, W), px / 1000., 21)); red = mix(np.array([.68, .085, .075]), np.array([.50, .045, .045]), cl(.5 + .5 * rough((H, W), 120, r)))
    Image.fromarray((np.dstack([red, body]) * 255 + .5).astype(np.uint8), 'RGBA').save(os.path.join(ART, 'title_word_a.png'))

NAMES = [('Claustrophobia', 'Dead to the World', 'About 5 minutes, lying down'), ('Thalassophobia', 'Out of Your Depth', 'About 7 minutes, sitting down'), ('Acrophobia', 'The Bigger They Are...', 'About 7 minutes, standing up'),
         ('Entomophobia', 'No Vacancy', 'About 4 minutes, walking around'), ('Ornithophobia', 'Birds of a Feather...', 'About 9 minutes, standing up'), ('Trypanophobia', 'The Eye of the Needle', 'About 9 minutes, sitting down'),
         ('Trypophobia', 'Hole in One', 'About 6 minutes, sitting down'), ('Nyctophobia', 'Snuffed Out', 'About 6 minutes, sitting up in bed'), ('Astraphobia', 'It Never Rains...', 'About 7 minutes, sitting down'),
         ('Ophidiophobia', "Don't Let It Rattle You", 'About 8 minutes, sitting on the floor')] + [(n, '', 'Not open yet') for n in ('Coulrophobia', 'Arachnophobia')]
def names():
    """Twelve boards in two columns, 1.12 m by .28 m each. Red: the name. Green: the small print. Blue: how worn the paint is."""
    w, h = 1024, 256; out = np.zeros((h * 6, w * 2, 3)); px = w / 1.12
    for i, (n, t, s) in enumerate(NAMES):
        small = np.zeros((h, w)); n = n.upper(); H = int(.098 * px); a, b = line(BOLD, n, H, .60, .07)
        if a.shape[1] > w * .93: a, b = fit(BOLD, n, H, int(w * .93), .07)
        y0 = int(h * .13) + H - b; q = np.zeros((h, w)); m = np.zeros((max(h, y0 + a.shape[0]) - min(y0, 0) + 4, w)); m[y0 - min(y0, 0):y0 - min(y0, 0) + a.shape[0], (w - a.shape[1]) // 2:(w - a.shape[1]) // 2 + a.shape[1]] = worn(a, H, 40 + i, .8, .07); big = m[-min(y0, 0):-min(y0, 0) + h]
        g = np.random.RandomState(60 + i); wear = ink_gaps((h, w), .9, 70 + i, .45 if t else .9)
        for text, font, size, base, tr in ((t, ITALIC, .042, .715, .02), (s, TYPED, .0265, .905, .0)):
            if not text: continue
            if not t: size, base = .034, .80
            a, b = line(font, text, int(size * px), 1., tr); a = cl((G(a, .6) - .5) * 1.8 + .62); y1 = int(h * base) - b; m = np.zeros((h * 3, w)); m[h + y1:h + y1 + a.shape[0], (w - a.shape[1]) // 2:(w - a.shape[1]) // 2 + a.shape[1]] = a; small = np.maximum(small, m[h:2 * h])
        out[(i // 2) * h:(i // 2 + 1) * h, (i % 2) * w:(i % 2 + 1) * w] = np.stack([big, small, wear], -1)
    Image.fromarray(np.round(cl(out) * 255).astype(np.uint8)).save(os.path.join(ART, 'names.png'), optimize=True); print('names', out.shape[:2])

def notice():
    """A typed sheet, 46 cm by 34 cm, pinned up under the title."""
    W, H = 1024, 756; px = W / .46; r = np.random.RandomState(9); y, x = np.mgrid[0:H, 0:W].astype(float); c = mix(col(.80, .765, .66), col(.69, .635, .505), cl(.45 + .25 * rough((H, W), 300, r) + .07 * rough((H, W), 12, r)))
    edge = np.minimum(np.minimum(x, W - x), np.minimum(y, H - y)); c = mix(c, col(.52, .43, .30), step(90, 0, edge + 26 * rough((H, W), 70, r)) * .6); fold = np.exp(-((y - H * .505) / 3.) ** 2) + np.exp(-((x - W * .495) / 3.) ** 2) * .7; c = c * (1 - .16 * fold[..., None])
    ring = np.abs(np.hypot(x - W * .845, y - H * .79) - 118 + 3 * rough((H, W), 60, r)); c = mix(c, col(.40, .27, .15), step(9, 2, ring) * .28)
    ink = np.zeros((H, W))
    def say(text, size, base, left=None, font=TYPED, tr=0.):
        a, b = line(font, text, int(size * px), 1., tr); q = (W - a.shape[1]) // 2 if left is None else int(left * W); y0 = int(base * H) - b; m = np.zeros((H + 400, W)); m[200 + y0:200 + y0 + a.shape[0], q:q + a.shape[1]] = a; np.maximum(ink, m[200:200 + H], out=ink)
    say('HOW A SESSION WORKS', .0195, .165); say('_' * 24, .012, .190)
    for k, t in enumerate(('1. Look at a window.', '2. Hold the trigger and lift.', '3. To stop, cover your eyes', '   with both hands, or hold', '   B or Y.')): say(t.strip(), .0172, .335 + .128 * k, .085 + (.088 if t[0] == ' ' else 0))
    press = cl(.80 + .20 * rough((H, W), 9, r, 2)); c = mix(c, col(.075, .070, .085), cl((G(ink, .8) - .5) * 1.9 + .6) * press)
    save('notice', c, .3 * rough((H, W), 200, r) * .4 - .9 * G(fold, 2) * .4, k=2.)

def form():
    """A session sheet, 21 cm by 29 cm. There are a few of them lying about on the floor. Read one and you will see that nobody has finished yet."""
    W, H = 1024, 1414; px = W / .21; r = np.random.RandomState(14); c = mix(col(.80, .775, .69), col(.68, .635, .52), cl(.40 + .25 * rough((H, W), 340, r) + .06 * rough((H, W), 11, r))); y, x = np.mgrid[0:H, 0:W].astype(float)
    edge = np.minimum(np.minimum(x, W - x), np.minimum(y, H - y)); c = mix(c, col(.50, .42, .30), step(80, 0, edge + 24 * rough((H, W), 80, r)) * .55); fold = np.exp(-((y - H * .34) / 3.) ** 2) + np.exp(-((y - H * .67) / 3.) ** 2); c = c * (1 - .15 * fold[..., None])
    ink = np.zeros((H, W)); pen = np.zeros((H, W))
    def say(on, text, size, base, left=None, font=TYPED, tr=0.):
        a, b = line(font, text, int(size * px), 1., tr); q = (W - a.shape[1]) // 2 if left is None else int(left * W); y0 = int(base * H) - b; m = np.zeros((H + 400, W)); w = min(a.shape[1], W - q); m[200 + y0:200 + y0 + a.shape[0], q:q + w] = a[:, :w]; np.maximum(on, m[200:200 + H], out=on)
    say(ink, 'SCREAM THERAPY', .0080, .085, font=BOLD, tr=.08); say(ink, 'Session record', .0040, .125)
    hand = os.path.join(FONTS, 'reenie_beanie.ttf'); rule = lambda b, a, z: ink.__setitem__((slice(int(b * H), int(b * H) + 3), slice(int(a * W), int(z * W))), .75)
    for k, (q, a) in enumerate((('Name', 'you'), ('Afraid of', ''), ('Since', 'always'), ('Time started', '3.07'), ('Time stopped', ''), ('Covered eyes?', 'yes'), ('Finished?', 'no'), ('Came back?', 'they all do'))):
        b = .215 + .072 * k; say(ink, q, .0038, b, .09); rule(b + .006, .40, .91)
        if a: say(pen, a, .0068, b, .44 + .03 * (k % 3), hand)
    say(ink, 'Notes', .0038, .815, .09)
    for k, t in enumerate(('Says the window was open', 'before they touched it.')): say(pen, t, .0062, .862 + .047 * k, .11 + .02 * k, hand); rule(.868 + .047 * k, .09, .91)
    press = cl(.80 + .20 * rough((H, W), 9, r, 2)); c = mix(c, col(.075, .070, .085), cl((G(ink, .8) - .5) * 1.9 + .6) * press); c = mix(c, col(.06, .09, .22), cl(G(pen, .7) * 1.3) * .88)
    save('form', c, .12 * rough((H, W), 200, r) - .36 * G(fold, 2), k=2.)

def consent():
    """The form you sign before any of the windows will open: 23.5 cm by 32.5 cm, clipped to a board. Plain words, large enough to read at arm's length."""
    W, H = 1024, 1416; px = W / .235; r = np.random.RandomState(27); c = mix(col(.815, .785, .70), col(.72, .675, .565), cl(.32 + .22 * rough((H, W), 380, r) + .05 * rough((H, W), 11, r))); y, x = np.mgrid[0:H, 0:W].astype(float)
    edge = np.minimum(np.minimum(x, W - x), np.minimum(y, H - y)); c = mix(c, col(.55, .46, .33), np.exp(-np.maximum(edge + 14 * rough((H, W), 80, r), 0) / 26.) * .45); fold = np.exp(-((y - H * .5) / 3.) ** 2); c = c * (1 - .10 * fold[..., None])
    ink = np.zeros((H, W)); red = np.zeros((H, W))
    def say(on, text, size, base, left=None, font=TYPED, tr=0.):
        a, b = line(font, text, int(round(size * px)), 1., tr); q = (W - a.shape[1]) // 2 if left is None else int(left * W); y0 = int(base * H) - b; m = np.zeros((H + 400, W)); w = min(a.shape[1], W - q); m[200 + y0:200 + y0 + a.shape[0], q:q + w] = a[:, :w]; np.maximum(on, m[200:200 + H], out=on)
        if a.shape[1] + q > W * .955: print('too long:', text, a.shape[1] / W)
    rule = lambda b, a, z, d=3: ink.__setitem__((slice(int(b * H), int(b * H) + d), slice(int(a * W), int(z * W))), .8)
    say(ink, 'SCREAM THERAPY', .0098, .118, font=BOLD, tr=.07); say(ink, 'Consent form', .0050, .153); rule(.172, .065, .935)
    b = .206
    for part in (('This is meant to frighten you.',), ('You will be shut in, dropped, drowned,', 'crawled on, pecked at, injected and full', 'of holes. Expect needles, blood, death,', 'loud noises, the dark, flashing lights.'), ('Do not go in if you have epilepsy or a', 'weak heart, or if you are pregnant. This', 'is not for children.'),
                 ('Make room around you. If you feel sick or', 'faint, sit down and take a break.'), ('To stop at any time, cover your eyes with', 'both hands, or hold B or Y.')):
        for t in part: say(ink, t, .0060, b, .070); b += .0335
        b += .0135
    rule(.684, .065, .935); say(red, 'Pick up the pen and sign your name.', .0060, .727, .070)
    say(ink, 'X', .0080, .826, .070); rule(.832, .135, .935, 4); say(ink, 'Your name', .0034, .857, .137); rule(.938, .135, .935, 4); say(ink, 'Witness', .0034, .963, .137)
    press = cl(.92 + .10 * rough((H, W), 9, r, 2)); c = mix(c, col(.070, .065, .080), cl((G(ink, .7) - .5) * 1.9 + .6) * press); c = mix(c, col(.48, .040, .035), cl((G(red, .7) - .5) * 1.9 + .6) * press)
    save('consent', c, .10 * rough((H, W), 200, r) - .25 * G(fold, 2), k=1.6)

if __name__ == '__main__':
    for f in [a for a in sys.argv[1:] if not a.startswith('--')] or ('title', 'word', 'names', 'notice', 'form', 'consent'): globals()[f]()
