#!/usr/bin/env python3
"""The cartoon on the television in "It Never Rains...", its music, and the other pictures that television shows: python3 tools/build_storm_cartoon.py [film cards music]
All of it is our own: a small house, a sun, and a cloud with a temper. The tune is ours too, played by FluidSynth with the FluidR3 General MIDI set (MIT licence).
Needs numpy, pillow, mido, fluidsynth and ffmpeg."""
import os, subprocess, sys, tempfile
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__)); ART = os.path.join(HERE, '..', 'art'); AUD = os.path.join(HERE, '..', 'audio')
FPS, SEC = 8, 24; N = FPS * SEC; COLS, ROWS = 12, 17; W, H = 170, 120; K = 4                      # the last row holds the end card, twelve pictures of it
sin, cos, pi = np.sin, np.cos, np.pi
def ease(a, b, t): t = min(1, max(0, (t - a) / (b - a))); return t * t * (3 - 2 * t)
INK = (28, 22, 30)

class Pad:
    def __init__(s, sky): s.im = Image.new('RGB', (W * K, H * K), sky); s.d = ImageDraw.Draw(s.im); s.m = np.eye(3)
    def p(s, q): q = np.asarray(q, float).reshape(-1, 2); q = np.c_[q, np.ones(len(q))] @ s.m.T; return [(float(a) * K, float(b) * K) for a, b, _ in q]
    def poly(s, q, c, w=1.5): q = s.p(q); s.d.polygon(q, fill=c); (s.d.line(q + q[:2], fill=INK, width=int(w * K), joint='curve') if w else 0)
    def line(s, q, c=INK, w=2.): q = s.p(q); s.d.line(q, fill=c, width=int(w * K), joint='curve'); r = w * K / 2; [s.d.ellipse((x - r, y - r, x + r, y + r), fill=c) for x, y in (q[0], q[-1])]
    def oval(s, x, y, a, b, c, w=1.5, turn=0.): t = np.arange(40) / 40 * 2 * pi; u, v = a * cos(t), b * sin(t); s.poly(np.c_[x + u * cos(turn) - v * sin(turn), y + u * sin(turn) + v * cos(turn)], c, w)
def spline(P, n=6):
    P = np.asarray(P, float); Q = np.r_[[2 * P[0] - P[1]], P, [2 * P[-1] - P[-2]]]; o = []
    for i in range(1, len(Q) - 2):
        a, b, c, d = Q[i - 1:i + 3]; o += [.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for t in np.arange(n) / n]
    return np.array(o + [P[-1]])
def eyes(g, x, y, r, gap, look=(0, 0), lid=0., cross=0., shut=False):
    """Pie-cut eyes. cross draws the brows down in the middle."""
    for s in (-1, 1):
        if shut: g.line(spline([(x + s * gap - r * .8, y), (x + s * gap, y + r * .5), (x + s * gap + r * .8, y)]), w=1.4); continue
        g.oval(x + s * gap, y, r * .82, r * 1.15, (250, 248, 238), 1.2); g.oval(x + s * gap + look[0] * r * .35, y + look[1] * r * .5, r * .42, r * .62, INK, 0); a = pi * .25
        g.poly([(x + s * gap + look[0] * r * .35, y + look[1] * r * .5), (x + s * gap + look[0] * r * .35 + r * .5, y + look[1] * r * .5 - r * .45), (x + s * gap + look[0] * r * .35 + r * .5, y + look[1] * r * .5 - r * .02)], (250, 248, 238), 0)
        if cross: g.line([(x + s * (gap - r * .8), y - r * (1.05 - .5 * cross)), (x + s * (gap + r * .9), y - r * (1.35 + .35 * cross))], w=2.2)
def mouth(g, x, y, w, smile, open_=0., teeth=False):
    a = spline([(x - w, y - smile * w * .5), (x, y + smile * w * .35), (x + w, y - smile * w * .5)])
    if open_ > .05: b = spline([(x + w, y - smile * w * .5), (x, y + smile * w * .35 + open_ * w * 1.3), (x - w, y - smile * w * .5)]); g.poly(np.r_[a, b], (96, 26, 34), 1.4); (g.poly(np.r_[a, (a + (0, w * .22))[::-1]], (250, 248, 238), .8) if teeth else 0)
    else: g.line(a, w=1.8)
    if teeth and w > 16: [g.line([a[k], a[k] + (0, w * .22)], w=.7) for k in range(1, len(a) - 1)]

def sun(g, x, y, r, t, mood=1., look=(0, 0), wink=False):
    for i in range(12): a = i / 12 * 2 * pi + t * .6; k = 1 + .10 * sin(t * 8 + i * pi); g.poly([(x + cos(a - .16) * r * 1.12, y + sin(a - .16) * r * 1.12), (x + cos(a) * r * 1.55 * k, y + sin(a) * r * 1.55 * k), (x + cos(a + .16) * r * 1.12, y + sin(a + .16) * r * 1.12)], (252, 176, 48), 1.1)
    g.oval(x, y, r, r, (255, 212, 74)); [g.oval(x + s * r * .55, y + r * .25, r * .17, r * .12, (246, 150, 84), 0) for s in (-1, 1)]; eyes(g, x, y - r * .18, r * .25, r * .30, look, shut=wink); mouth(g, x, y + r * .36, r * .42, mood, .5 if mood > .5 else .2 * (mood < -.3))
def cloud(g, x, y, s, t, mood=-1., look=(0, 0), puff=0., open_=0., tone=(150, 158, 178), teeth=False, wide=.30):
    P = [(-1.25, .28, .42), (-.78, -.08, .52), (-.12, -.36, .66), (.55, -.16, .56), (1.12, .22, .44), (.35, .32, .52), (-.40, .34, .52)]; j = .03
    for ex, c in ((1.7 / s, INK), (0, tone)):
        for i, (a, b, r) in enumerate(P): r = r * (1 + puff * .16 + j * sin(t * 5 + i * 2)); g.oval(x + a * s, y + b * s, r * s + ex * s, r * s + ex * s, c, 0)
    [g.oval(x + a * s, y + b * s, r * s, r * s * .8, tuple(int(v * 1.12) for v in tone), 0) for a, b, r in ((-.2, -.52, .34), (.5, -.32, .26), (-.8, -.24, .22))]
    for k in ((-.52, 1), (.52, 1)): g.oval(x + k[0] * s * 1.1, y + .32 * s, s * (.17 + .22 * puff), s * (.13 + .20 * puff), (214, 134, 140), 1.0 if puff > .3 else 0)
    eyes(g, x, y - .10 * s, .21 * s, .25 * s, look, cross=max(0, -mood)); (g.oval(x, y + .36 * s, .13 * s, .15 * s, (70, 22, 34), 1.4) if puff > .5 else mouth(g, x, y + .36 * s, wide * s, mood, open_, teeth))
def house(g, x, y, t, lean=0., squash=0., spin=0., mood=1., look=(0, 0), brolly=0., arms=0., feet=True, high=0.):
    """x, y: where it stands. It has a face, two boots and a chimney."""
    was = g.m; c, s = cos(spin), sin(spin); M = np.array([[c, -s, x], [s, c, y - high], [0, 0, 1]]); g.m = was @ M; h = 34 * (1 - squash); w = 15 * (1 + squash * .7); f = lambda a, b: (a + lean * (b / 34) ** 2 * 16 * -1 if b < 0 else a, b)
    b = lambda pts: [f(a, q) for a, q in pts]
    if feet:
        for q in (-1, 1): k = max(0, sin(t * 2 * pi * 1.333 + (0 if q > 0 else pi))) * (3.5 if mood > 0 else 1.); g.line([(q * 7, -7), (q * 7.5, -2 - k)], w=2.2); g.oval(q * 8.6, -1.6 - k, 5.2, 2.9, (120, 44, 38))
    g.poly(b([(6.0, -h - 8), (6.4, -h - 20), (12, -h - 19.4), (11.4, -h - 4)]), (172, 78, 60)); g.poly(b(np.r_[[(-w, -6), (w, -6)], [(w, -6 - h * q) for q in (.25, .5, .75)], [(w, -h), (-w, -h)], [(-w, -6 - h * q) for q in (.75, .5, .25)]]), (242, 222, 176)); g.poly(b([(-w - 5.5, -h + 1), (0, -h - 19 * (1 - squash * .5)), (w + 5.5, -h + 1)]), (196, 66, 52), 1.6)
    e = f(0, -h + 8); eyes(g, e[0], e[1] + 1, 4.6, 5.6, look, cross=.6 if mood < -.6 else 0.); m = f(0, -12); mouth(g, m[0], m[1] - 2, 6.5, mood, .7 if mood < -.3 or mood > .8 else .0)
    for q in (-1, 1): a0 = f(q * w, -h * .55); a1 = (q * (w + 8), -h * .55 + 5 - 12 * arms + 2 * sin(t * 8 + q)); a2 = (q * (w + 11), -h * .55 + 7 - 24 * arms + 3 * sin(t * 8 + q)); g.line(spline([a0, a1, a2]), w=2.); g.oval(*a2, 2.6, 2.6, (250, 248, 238), 1.1)
    if brolly > 0: top = f(9, -h - 19); r = 26 * brolly; g.line([top, (top[0], top[1] + 4)], w=1.6); q = np.linspace(pi, 2 * pi, 17); cx, cy = top[0] - 6, top[1] + 7; g.poly(np.r_[np.c_[cx + r * cos(q), cy + r * .72 * sin(q)], [(cx + r * a, cy - 3 * (i % 2)) for i, a in enumerate(np.linspace(1, -1, 9))]], (64, 134, 150)); g.line([(cx, cy - r * .72), (cx, cy - r * .72 - 3)], w=1.6)
    if mood > 0 and high == 0 and brolly == 0:
        for i in range(3): u = (t * .5 + i / 3) % 1; g.oval(*(np.array(f(9, -h - 21)) + (3 * sin(u * 5) + u * 4, -u * 17)), 2 + 3 * u, 1.7 + 2.6 * u, (236, 232, 224), 1.0)
    g.m = was
def flower(g, x, y, t, c, bend=0.):
    s = .22 * sin(t * 2 * pi * .667 + x) + bend; tip = (x + 11 * sin(s), y - 11 * cos(s)); g.line(spline([(x, y), (x + 3 * sin(s), y - 6), tip]), (44, 104, 52), 1.8)
    for i in range(5): a = i / 5 * 2 * pi + t; g.oval(tip[0] + 2.9 * cos(a), tip[1] + 2.9 * sin(a), 2.0, 2.0, c, .8)
    g.oval(*tip, 1.7, 1.7, (252, 214, 84), .7)
def ground(g, t, dark=0.):
    c = lambda r, gr, b: tuple(int(v * (1 - .45 * dark)) for v in (r, gr, b)); g.poly(np.r_[spline([(-6, 92), (30, 80), (70, 88), (120, 78), (178, 90)]), [(178, 130), (-6, 130)]], c(122, 176, 98), 1.3); g.poly(np.r_[spline([(-6, 104), (50, 99), (110, 103), (178, 98)]), [(178, 130), (-6, 130)]], c(88, 150, 76), 1.4)
def tree(g, x, y, t, bend, dark=0.):
    a = (x + bend * 5, y - 16); b = (x + bend * 15, y - 27); g.line(spline([(x, y), a, b]), (104, 66, 44), 4.); [g.oval(b[0] + p, b[1] + q, r, r, (62, int(130 - 40 * dark), 66), 1.3) for p, q, r in ((-7 + bend * 5, 2, 8), (7 + bend * 5, 1, 8), (bend * 9, -7, 9.5))]

def frame(i):
    t = i / FPS; dim = ease(6.2, 9, t) * (1 - ease(20.2, 21.6, t)); sky = tuple(int(a * (1 - dim) + b * dim) for a, b in zip((134, 202, 226), (88, 96, 124))); g = Pad(sky); wind = ease(9.6, 10.6, t) * (1 - ease(15, 15.8, t)); beat = t * 2 * pi * 1.3333
    [g.oval(24 + 130 * ((q + t * .008) % 1), 14 + 9 * q, 9, 3, tuple(min(255, int(v * 1.12)) for v in sky), 0) for q in (.1, .55, .9)]
    hide = ease(8.6, 10, t) * (1 - ease(19.6, 20.6, t)); sun(g, 32 - 3 * hide, 26 - 34 * hide + 1.5 * sin(beat), 13, t, 1. if t < 6.6 or t > 19.5 else -.7, (.9, .2) if 6 < t < 9 else (0, .4), wink=22.4 < t < 23.1)
    ground(g, t, dim); lean = wind * (.9 + .25 * sin(t * 21)); tree(g, 146, 96, t, .15 * sin(beat / 2) * (1 - wind) - lean, dim); tree(g, 16, 100, t, .12 * sin(beat / 2 + 1) * (1 - wind) - .8 * lean, dim)
    for x, c in ((42, (232, 92, 88)), (58, (240, 236, 226)), (118, (226, 126, 176)), (132, (232, 92, 88))): flower(g, x, 106 + (x % 7), t, c, -1.1 * wind)
    # the house dances, is blown up into the air, turns over twice, and comes down again on its boots
    up = ease(12.0, 13.2, t) * (1 - ease(14.4, 15.5, t)); spin = -4 * pi * ease(12.1, 15.4, t); land = np.exp(-max(0, t - 15.5) * 4) * (t > 15.5); hop = abs(sin(beat / 2)) * 3 * (t < 6.8 or t > 20.5); wet = ease(16.6, 17.1, t) * (1 - ease(19.8, 20.3, t))
    house(g, 88 - 22 * up * sin(t * 3), 104, t, lean=.10 * sin(beat / 2) * (1 - wind) - lean * (1 - up), squash=.10 * abs(sin(beat / 2)) * (hop > 0) + .42 * land + .10 * ease(8, 9, t) * (t < 12), spin=spin, high=hop + 46 * up, mood=1. if t < 6.8 or t > 20.3 else -.4 if t < 12 or t > 15.5 else -1., look=(.7, -.9) if 6.6 < t < 20 else (0, 0), brolly=wet, arms=1. if up > .1 or t > 20.5 else .3 + .2 * sin(beat / 2))
    # the cloud comes in, breathes in, blows, laughs, rains, and gets a boot where it hurts
    if t > 6:
        go = ease(20.0, 20.9, t); x = 196 - 62 * ease(6, 8.4, t) - 30 * ease(8.8, 9.6, t) * (1 - ease(15, 16, t)) - 38 * ease(15.6, 16.6, t) + 190 * go; y = 36 - 12 * ease(15.6, 16.6, t) - 50 * go + 1.5 * sin(t * 6); puff = ease(8.6, 9.6, t) * (1 - ease(14.6, 15., t)) * (.8 + .2 * sin(t * 25)); laugh = 15.2 < t < 16.6
        if wet > .1:
            for j in range(26): u = (j * .618 + t * 2.1) % 1; xx = x - 27 + 54 * ((j * j * .2237 + .13 * j) % 1); g.line([(xx - 2 * u, y + 12 + 66 * u), (xx - 2 * u - 1, y + 18 + 66 * u)], (150, 196, 232), 1.3)
            if int(t * 8) % 8 in (0, 1): g.poly([(x + 14, y + 12), (x + 5, y + 34), (x + 12, y + 33), (x + 3, y + 56), (x + 22, y + 27), (x + 14, y + 28), (x + 22, y + 12)], (255, 232, 96))
        cloud(g, x, y, 19 + 2 * puff, t, mood=.9 if laugh else -1., look=(-.7, .7), puff=puff, open_=(.5 + .4 * abs(sin(t * 14))) if laugh or go > 0 else 0., teeth=laugh)
        if 9.6 < t < 15:
            for j in range(7): u = (t * 2.2 + j / 7) % 1; yy = y + 8 + (j - 3) * 7 * (.4 + u); g.line(spline([(x - 24 - 70 * u, yy + 6 * u), (x - 34 - 70 * u, yy + 6 * u - 3), (x - 48 - 70 * u, yy + 6 * u + 2)]), (236, 240, 246), 1.7)
        if 20 < t < 20.5: [g.line([(x - 26 * go + 12 * cos(a), 34 + 12 * sin(a)), (x - 26 * go + 21 * cos(a), 34 + 21 * sin(a))], (255, 240, 150), 2.) for a in np.arange(8) / 8 * 2 * pi]
    return g.im
def last(i):
    """The end card: no house, no sun. Only the cloud, and it is looking at you."""
    t = i / FPS; g = Pad((60, 62, 82)); g.oval(85, 58, 64, 52, (112, 116, 142), 0); ground(g, 0, 1.); cloud(g, 85, 52, 30 + .6 * sin(t * 2 * pi / 1.5), t, mood=1.05, look=(0, .15), open_=.20 + .05 * sin(t * 2 * pi / .75), teeth=True, wide=.78, tone=(118, 124, 146)); return g.im
def film():
    A = Image.new('RGB', (W * COLS, H * ROWS)); mean = []
    for i in range(N + COLS): im = (frame(i) if i < N else last(i - N)).resize((W, H), Image.LANCZOS); A.paste(im, (W * (i % COLS), H * (i // COLS))); mean.append(np.asarray(im, float).mean((0, 1)) / 255)
    A.resize((2048, 2048), Image.LANCZOS).save(os.path.join(ART, 'storm_film.png'), optimize=True); m = np.round(np.array(mean) * 255).astype(np.uint8); Image.fromarray(m[None]).save(os.path.join(ART, 'storm_film_light.png')); print('film', N, 'pictures')
def font(z, bold=True, kind='Sans'): return ImageFont.truetype(f"/usr/share/fonts/truetype/liberation/Liberation{kind}-{'Bold' if bold else 'Regular'}.ttf", z)
def cards():
    """Four pictures of 512 x 384: the forecast, the warning, the warning's second page, and 'please stand by'."""
    A = Image.new('RGB', (1024, 768)); w, h = 512, 384
    im = Image.new('RGB', (w, h), (40, 98, 170)); d = ImageDraw.Draw(im); P = spline([(60, 90), (170, 70), (260, 84), (350, 62), (452, 96), (440, 170), (460, 250), (380, 300), (290, 286), (210, 306), (110, 280), (70, 200), (60, 90)], 10); d.polygon([tuple(q) for q in P + (5, 6)], fill=(20, 52, 96)); d.polygon([tuple(q) for q in P], fill=(116, 170, 92), outline=(236, 240, 226))
    for x, y, n in ((130, 140, 81), (240, 128, 84), (350, 140, 79), (180, 226, 83), (300, 222, 86), (400, 214, 82)):
        for a in np.arange(12) / 12 * 2 * pi: d.line((x + 19 * cos(a), y + 19 * sin(a), x + 27 * cos(a), y + 27 * sin(a)), fill=(255, 206, 60), width=4)
        d.ellipse((x - 16, y - 16, x + 16, y + 16), fill=(255, 214, 72), outline=(240, 150, 40), width=2); d.text((x, y + 38), str(n), font=font(20), fill=(255, 255, 255), anchor='mm', stroke_width=2, stroke_fill=(24, 40, 70))
    d.rectangle((0, 0, w, 44), fill=(18, 44, 92)); d.text((w / 2, 22), 'YOUR WEEKEND', font=font(28), fill=(255, 255, 255), anchor='mm'); d.rectangle((0, h - 50, w, h), fill=(224, 178, 40)); d.text((w / 2, h - 25), 'NOTHING BUT SUNSHINE', font=font(27), fill=(20, 34, 64), anchor='mm'); A.paste(im, (0, 0))
    def warn(lines, top='WEATHER ALERT'):
        im = Image.new('RGB', (w, h), (10, 10, 12)); d = ImageDraw.Draw(im); d.rectangle((0, 0, w, 62), fill=(176, 20, 18)); d.text((w / 2, 32), top, font=font(38), fill=(255, 255, 255), anchor='mm'); y = 104
        for tx in lines: d.text((w / 2, y), tx, font=font(31, True, 'Mono'), fill=(240, 240, 236), anchor='mm'); y += 45
        d.rectangle((0, h - 14, w, h), fill=(176, 20, 18)); return im
    A.paste(warn(['THIS IS NOT A TEST', '', 'EXTREME WEATHER IS', 'APPROACHING YOUR', 'LOCATION', 'TAKE SHELTER NOW']), (w, 0)); A.paste(warn(['IF YOU HAVE A', 'BASEMENT, PLEASE GO', 'TO YOUR BASEMENT', '', 'STAY AWAY FROM', 'WINDOWS']), (0, h)); A.paste(warn(['EVERY WARNING', 'HAS BEEN', 'REPLACED', '', '', '']), (w, h))
    A = A.filter(ImageFilter.GaussianBlur(.7)); A.save(os.path.join(ART, 'storm_cards.png'), optimize=True); print('cards')
    # the last warning: four across, four down. No shelter, how long, ten to one, and then nothing any more
    B = Image.new('RGB', (4 * w, 4 * h), (10, 10, 12))
    def digit(n): im = warn(['THE STORM WILL', 'REACH YOU IN']); ImageDraw.Draw(im).text((w / 2, 268), str(n), font=font(196, True, 'Mono'), fill=(240, 240, 236), anchor='mm'); return im
    for i, im in enumerate([warn(['SHELTER IS', 'NO LONGER', 'AVAILABLE AT', 'YOUR LOCATION']), warn(['THE STORM WILL', 'REACH YOU IN'])] + [digit(n) for n in range(10, 0, -1)] + [warn(['', 'THE WARNING FOR', 'YOUR LOCATION', 'HAS ENDED'])]): B.paste(im, (i % 4 * w, i // 4 * h))
    B = B.filter(ImageFilter.GaussianBlur(.7)).resize((3 * w, 3 * h), Image.LANCZOS); B.save(os.path.join(ART, 'storm_count.png'), optimize=True)

# ---------------------------------------------------------------- the tune: 16 bars of four, 160 to the minute, the same 24 seconds as the film
def music():
    import mido; S2 = os.environ.get('SF2', '/usr/share/sounds/sf2/FluidR3_GM.sf2'); T = 480; bpm = 160
    def render(tracks, id, tail=0., loop=None):
        m = mido.MidiFile(ticks_per_beat=T); c = mido.MidiTrack(); c.append(mido.MetaMessage('set_tempo', tempo=mido.bpm2tempo(bpm))); m.tracks.append(c)
        for ch, prog, vol, pan, notes in tracks:
            tr = mido.MidiTrack(); m.tracks.append(tr); tr.append(mido.Message('program_change', channel=ch, program=prog)); tr.append(mido.Message('control_change', channel=ch, control=7, value=vol)); tr.append(mido.Message('control_change', channel=ch, control=10, value=pan)); ev = []
            for at, n, ln, v in notes: ev += [(int(at * T), 1, n, v), (int((at + ln) * T), 0, n, 0)]
            now = 0
            for at, on, n, v in sorted(ev, key=lambda e: (e[0], e[1])): tr.append(mido.Message('note_on' if on else 'note_off', channel=ch, note=n, velocity=v, time=at - now)); now = at
        a, b = tempfile.mktemp('.mid'), tempfile.mktemp('.wav'); m.save(a); subprocess.run(['fluidsynth', '-ni', '-g', '.6', '-r', '44100', '-R', '1', '-C', '0', '-F', b, S2, a], check=True, capture_output=True); from scipy.io import wavfile; r, x = wavfile.read(b); x = x.astype(float).mean(1) / 32768; os.remove(a); os.remove(b)
        if loop: n = int(loop * r); x = np.pad(x, (0, max(0, 2 * n - len(x)))); y = x[:n].copy(); k = x[n:2 * n]; y[:len(k)] += k; x = y
        else: x = x[:int((np.nonzero(np.abs(x) > 2e-4)[0][-1]))]
        from scipy.signal import butter, sosfilt; x = sosfilt(butter(2, [190, 5200], 'band', fs=r, output='sos'), np.tanh(x / np.abs(x).max() * 1.7)); x = x / np.abs(x).max() * .72      # out of a small speaker, off an old print
        wavfile.write(b, r, (x * 32767).astype(np.int16)); subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', b, '-c:a', 'libvorbis', '-q:a', '4', os.path.join(AUD, id + '.ogg')], check=True); os.remove(b); print(id, round(len(x) / r, 2), 's')
    R = np.random.RandomState(2); lead, xyl, tuba, chops, drums, fx = [], [], [], [], [], []
    def tune(to, bar, s, up=0, v=96):
        """Notes as name-and-length: 'c5:1 r:.5' and so on."""
        at = bar * 4.
        for w in s.split():
            n, ln = w.split(':'); ln = float(ln)
            if n != 'r': o = int(n[-1]); pc = {'c': 0, 'd': 2, 'e': 4, 'f': 5, 'g': 7, 'a': 9, 'b': 11}[n[0]] + (n[1:-1].count('#') - n[1:-1].count('b')); to.append((at + R.uniform(-.01, .01), 12 * (o + 1) + pc + up, ln * .82, int(v + R.randint(-8, 8))))
            at += ln
    A = ['g4:.5 a4:.5 c5:.5 e5:1 c5:.5 a4:.5 g4:.5', 'e5:.5 d5:.5 c5:.5 d5:1 r:1.5', 'g4:.5 a4:.5 c5:.5 e5:1 g5:.5 e5:.5 c5:.5', 'd5:1 b4:.5 g4:1.5 r:1']
    B = ['f5:.5 e5:.5 d5:.5 c5:1 a4:.5 c5:1', 'e5:.5 d5:.5 c5:.5 g4:1.5 r:1', 'a4:.5 b4:.5 c5:.5 d5:.5 e5:.5 f#5:.5 a5:.5 f#5:.5', 'g5:1 g4:.5 b4:.5 g5:1 r:1']
    for i, q in enumerate(A): tune(lead, i, q); tune(xyl, i, q, 12, 74)
    # bars 4 to 9: the cloud. Creeping, then blowing. 10 and 11: the bump and the laugh. 12, 13: rain. 14, 15: the boot, and home.
    tune(lead, 4, 'c4:.5 r:.5 eb4:.5 r:.5 f#4:.5 r:.5 a4:.5 r:.5', 0, 78); tune(lead, 5, 'c4:.5 r:.5 eb4:.5 r:.5 f#4:.5 r:.5 a4:.5 r:.5', 1, 86)
    for k in range(32): u = k / 32; n = 60 + [0, 3, 6, 9][k % 4] + int(u * 12); lead.append((24 + k * .5, n, .42, int(70 + 40 * u))); xyl.append((24 + k * .5 + .25, n + 12, .2, 70))
    for k in range(12): xyl.append((40 + k / 6., 96 - k * 3, .16, 92))
    tune(lead, 10, 'r:1.5 g5:.25 e5:.25 g5:.25 e5:.25 g5:.25 e5:.25 c5:1', 0, 92); tune(lead, 11, 'a4:.5 g4:.5 f4:.5 e4:.5 d4:1 r:1', 0, 84)
    for i, q in enumerate(B[2:3]): tune(lead, 13, q)
    for k in range(16): xyl.append((48 + k * .5 + .02 * (k % 3), [84, 79, 88, 76, 91, 83, 86, 79][k % 8], .15, 66))
    tune(lead, 12, 'e4:.5 g4:.5 b4:.5 e4:.5 g4:.5 b4:.5 c5:1', 0, 74); tune(lead, 14, 'g5:.5 r:.5 e5:.5 c5:.5 a4:.5 c5:.5 g4:.5 b4:.5'); tune(lead, 15, 'c5:.5 e5:.5 g5:.5 c5:.5 c6:1 r:1'); tune(xyl, 15, 'c5:.5 e5:.5 g5:.5 c5:.5 c6:1 r:1', 12, 84)
    roots = ['c', 'g', 'c', 'g', 'c', 'c#', 'd', 'eb', 'e', 'f', 'c', 'g', 'e', 'd', 'c', 'c']; ch = {'c': (60, 64, 67), 'g': (59, 62, 67), 'c#': (61, 64, 67), 'd': (60, 62, 66), 'eb': (60, 63, 66), 'e': (59, 64, 67), 'f': (60, 65, 69)}; base = {'c': 36, 'g': 31, 'c#': 37, 'd': 38, 'eb': 39, 'e': 40, 'f': 41}
    for b, r in enumerate(roots):
        if b == 15: tuba.append((60, 36, .8, 100)); tuba.append((62, 43, .5, 96)); tuba.append((62.9, 36, .8, 108)); chops += [(62.9, n, .6, 90) for n in (60, 64, 67, 72)]; drums += [(60 + q, 38, .1, 70) for q in (0, .5, 1, 1.5)] + [(62.9, 49, .5, 80), (62.9, 36, .2, 110)]; continue
        for q in (0, 2): tuba.append((b * 4 + q, base[r] + (0 if q == 0 else -5 if base[r] > 35 else 7), .7, 100))
        for q in (1, 3): chops += [(b * 4 + q, n, .35, 72) for n in ch[r]]
        drums += [(b * 4 + q, 36, .1, 84) for q in (0, 2)] + [(b * 4 + q, 38, .1, 62) for q in (1, 3)] + [(b * 4 + q + .5, 42, .1, 44) for q in range(4)]
    drums += [(41.3, 49, .5, 118), (41.3, 36, .2, 120), (53.3, 57, .5, 100), (53.35, 56, .1, 90)]; [drums.append((24 + k * .25, 38, .1, 34 + k)) for k in range(64)]
    render([(0, 71, 104, 64, lead), (1, 13, 92, 64, xyl), (2, 58, 108, 64, tuba), (3, 3, 74, 64, chops), (9, 0, 88, 64, drums)], 'st_cartoon_loop', loop=24.)
    x = subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', os.path.join(AUD, 'st_cartoon_loop.ogg'), '-af', 'lowpass=f=520:p=2,lowpass=f=900,aecho=.8:.6:41|67:.3|.2,volume=2.4', '-c:a', 'libvorbis', '-q:a', '3', os.path.join(AUD, 'st_upstairs_loop.ogg')], check=True); print('st_upstairs_loop')
if __name__ == '__main__':
    for f in sys.argv[1:] or ('film', 'cards', 'music'): globals()[f]()
