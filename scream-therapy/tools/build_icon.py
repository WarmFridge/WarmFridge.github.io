#!/usr/bin/env python3
"""The app's icon: one window with something somebody cannot stand in every pane, and the title pasted across it. Usage: python3 tools/build_icon.py"""
import json, os, struct
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage
ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'art'); N = 1024

def model(name):
    b = open(os.path.join(ART, name + '.glb'), 'rb').read(); L = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + L]); d = b[28 + L:]
    def get(k): a = j['accessors'][k]; v = j['bufferViews'][a['bufferView']]; t = {5126: '<f4', 5125: '<u4', 5123: '<u2'}[a['componentType']]; n = {'SCALAR': 1, 'VEC3': 3}[a['type']]; return np.frombuffer(d, t, a['count'] * n, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, n)
    q = j['meshes'][0]['primitives'][0]; return get(q['attributes']['POSITION']).astype(float), get(q['indices']).reshape(-1, 3)
def shape(name, right, up, box, turn=0., keep=None):
    """Its outline, seen along right x up, fitted into a box."""
    v, t = model(name); 
    if keep is not None: t = t[keep(v)[t].all(1)]; 
    p = np.stack([v @ np.array(right, float), -v @ np.array(up, float)], 1); a = np.radians(turn); p = p @ np.array([[np.cos(a), np.sin(a)], [-np.sin(a), np.cos(a)]]); u = p[np.unique(t)]; lo, hi = u.min(0), u.max(0); k = min((box[2] - box[0]) / (hi[0] - lo[0]), (box[3] - box[1]) / (hi[1] - lo[1])); p = (p - (lo + hi) / 2) * k + [(box[0] + box[2]) / 2, (box[1] + box[3]) / 2]
    im = Image.new('L', (N, N)); d = ImageDraw.Draw(im); [d.polygon([tuple(p[i]) for i in q], fill=255) for q in t]; return im

y, x = np.mgrid[0:N, 0:N] / N; glow = np.exp(-(((x - .60) / .42) ** 2 + ((y - .36) / .40) ** 2)); haze = np.asarray(Image.open(os.path.join(ART, 'cloud.png')).convert('L').resize((N, N)), float) / 255
sky = np.array([10, 17, 26]) + glow[..., None] * np.array([118, 150, 150]) * (.75 + .45 * haze[..., None]); im = Image.fromarray(np.clip(sky, 0, 255).astype(np.uint8)); moon = np.clip(1.6 - np.hypot(x - .635, y - .295) / .052, 0, 1); im = Image.fromarray(np.clip(np.asarray(im, float) + moon[..., None] * np.array([190, 190, 160]), 0, 255).astype(np.uint8)); dark = (7, 9, 12)
F, B = 70, 20; M = N // 2; panes = [(F, F, M - B, M - B), (M + B, F, N - F, M - B), (F, M + B, M - B, N - F), (M + B, M + B, N - F, N - F)]
def put(m, c=dark, soft=1.2): im.paste(c, (0, 0), m.filter(ImageFilter.GaussianBlur(soft)))
a = panes[0]; put(shape('crow_hi', (0, 0, -1), (0, 1, 0), (a[0] + 40, a[1] + 34, a[2] - 24, a[3] - 128)))
# a mast, with its lamp
b = panes[1]; m = Image.new('L', (N, N)); d = ImageDraw.Draw(m); cx, top, bot = (b[0] + b[2]) // 2 + 20, b[1] + 60, b[3] + 10
for s in (-1, 1): d.line([(cx + s * 13, top), (cx + s * 34, bot)], fill=255, width=9); d.line([(cx, top + 26), (cx + s * 200, bot)], fill=235, width=4)
for i in range(7): t0, t1 = i / 7, (i + 1) / 7; w0, w1 = 13 + 21 * t0, 13 + 21 * t1; y0, y1 = top + (bot - top) * t0, top + (bot - top) * t1; d.line([(cx - w0, y0), (cx + w1, y1)], fill=255, width=5); d.line([(cx + w0, y0), (cx - w1, y1)], fill=255, width=5)
d.line([(cx, top - 26), (cx, top)], fill=255, width=8); put(m); r = np.hypot(x * N - cx, y * N - top + 32); im = Image.fromarray(np.clip(np.asarray(im, float) + (np.exp(-(r / 46) ** 2) * .9 + np.clip(15 - r, 0, 1))[..., None] * np.array([255, 42, 24]), 0, 255).astype(np.uint8))
# a syringe, all of it below the sign: plunger, barrel you can see through, needle, and one drop
c = panes[2]; K = 3; A0, A1 = np.array([130., 818.]), np.array([468., 906.]); ax = (A1 - A0) / np.hypot(*(A1 - A0)); up = np.array([ax[1], -ax[0]]); L = np.hypot(*(A1 - A0))
def bar(d, u0, u1, h0, h1=None, fill=255, off=0.):
    h1 = h0 if h1 is None else h1; d.polygon([tuple((A0 + ax * u * L + up * (h + off)) * K) for u, h in ((u0, -h0), (u0, h0), (u1, h1), (u1, -h1))], fill=fill)
def layer(f): m = Image.new('L', (N * K, N * K)); f(ImageDraw.Draw(m)); return m.resize((N, N), Image.LANCZOS)
r = np.minimum(np.hypot((x * N - 300) / 330, (y * N - 880) / 150), np.hypot((x * N - 712) / 330, (y * N - 880) / 150) + .12); q = np.asarray(im, float); lit = np.exp(-(r * 1.25) ** 2)[..., None] * (y * N > c[1])[..., None]
im = Image.fromarray(np.clip(q + lit * np.array([74, 100, 104]) * (.75 + .45 * haze[..., None]), 0, 255).astype(np.uint8))
BL, BR, H = .27, .72, 31.                                                         # the barrel, and half its width
put(layer(lambda d: bar(d, BL, BR, H)), (92, 122, 126), 1.)                        # glass
put(layer(lambda d: bar(d, .455, BR, H - 7)), (112, 14, 12), 1.)                   # what is in it
put(layer(lambda d: bar(d, .455, BR, 4, off=13)), (196, 58, 46), 1.5)              # a shine along it
def dark_parts(d):
    bar(d, .000, .022, 30); bar(d, .02, .40, 7.5); bar(d, .40, .455, H - 6)          # thumb plate, rod, rubber
    bar(d, BL - .012, BL + .016, 47)                                                # finger grips
    bar(d, BL, BR, 3.5, off=H - 2); bar(d, BL, BR, 3.5, off=-H + 2); bar(d, BR - .012, BR + .008, H + 1)
    [bar(d, u, u + .0085, (9 if k % 2 else 15) * .5, off=H - 5 - (9 if k % 2 else 15) * .5) for k, u in enumerate(np.linspace(.48, .69, 8))]
    bar(d, BR, BR + .035, 19, 11); bar(d, BR + .035, BR + .085, 10, 7.5); bar(d, BR + .085, .985, 3.4); bar(d, .985, 1.0, 3.4, .6)
put(layer(dark_parts), dark, .8)
def drop(d): t = (A1 + np.array([3., 5.])) * K; w = 10 * K; d.ellipse((t[0] - w, t[1] + 9 * K, t[0] + w, t[1] + 29 * K), fill=255); d.polygon([tuple(t), (t[0] - w * .93, t[1] + 16 * K), (t[0] + w * .93, t[1] + 16 * K)], fill=255)
put(layer(drop), (196, 22, 16), .8)
e = panes[3]; put(shape('bug_roach_hi', (1, 0, 0), (0, 0, -1), (e[0] + 40, e[1] + 120, e[2] - 30, e[3] - 14), 40.))
# the frame
wood = Image.open(os.path.join(ART, 'planks_a.png')).convert('RGB'); q = np.asarray(wood.resize((N, N)), float); q = q / q.mean() * 58; q = q * np.array([1.02, .96, .84]); rail = np.clip(np.transpose(q, (1, 0, 2)), 0, 255); stile = np.clip(q, 0, 255); f = np.zeros((N, N, 3)); mask = np.ones((N, N)); H = np.zeros((N, N))
for k in panes: mask[k[1]:k[3], k[0]:k[2]] = 0
upright = (x * N < F) | (x * N > N - F) | ((np.abs(x * N - M) < B) & (y * N > F) & (y * N < N - F)); f = np.where(upright[..., None], stile, rail); inner = np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9)), float) / 255; f = f * (.35 + .9 * np.clip(inner * 1.7 - .75, 0, 1))[..., None]; light = np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3)), float); gy, gx = np.gradient(light); f = f + (np.clip(gy * 1.0 + gx * .5, -26, 60))[..., None] * np.array([1., .92, .75]) * 1.4
o = np.asarray(im, float); o = np.where(mask[..., None] > .5, f, o); edge = np.clip(np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)) * 22, 0, 1); o = o * (.45 + .55 * edge)[..., None]
# the title, pasted over the middle, with the shadow it throws
t = Image.open(os.path.join(ART, 'title_a.png')).convert('RGB'); q = np.asarray(t.filter(ImageFilter.GaussianBlur(3)), float); pale = (q.max(2) > 118)
hole, k = ndimage.label(ndimage.binary_closing(pale, iterations=12)); pale = ndimage.binary_fill_holes(hole == 1 + np.argmax(ndimage.sum(pale, hole, range(1, k + 1)))); pale = ndimage.binary_opening(pale, iterations=5)
t.putalpha(Image.fromarray((pale * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5))); t = t.crop(t.getchannel('A').getbbox()); print(t.size); w = N - 40; t = t.resize((w, round(w * t.height / t.width)), Image.LANCZOS).rotate(3.0, Image.BICUBIC, expand=True); at = ((N - t.width) // 2, (N - t.height) // 2)
im = Image.fromarray(np.clip(o, 0, 255).astype(np.uint8)); sh = Image.new('L', (N, N)); sh.paste(t.getchannel('A'), (at[0] + 6, at[1] + 20)); im.paste((0, 0, 0), (0, 0), sh.filter(ImageFilter.GaussianBlur(16)).point(lambda v: int(v * .85))); im.paste(t.convert('RGB'), at, t.getchannel('A'))
im.resize((512, 512), Image.LANCZOS).save(os.path.join(ART, '..', 'icon.png')); print('icon')
